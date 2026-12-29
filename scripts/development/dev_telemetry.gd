extends RefCounted
class_name JurassicDevTelemetry

const HISTORY_LIMIT := 100
const SAMPLE_LIMIT := 120
var history: Array[String] = []
var tracks: Dictionary = {}
var samples: Array[Vector2] = []
var elapsed := 0.0
const COUNTED_STATES := {
	Dinosaur.State.ATTACK: "attacks", Dinosaur.State.THREATEN: "warnings",
	Dinosaur.State.SEARCH: "searches", Dinosaur.State.FLEE: "flights",
}

func observe(actors: Array[Node], delta: float, running: bool) -> void:
	if running:
		elapsed += delta
	var present := {}
	for node in actors:
		var actor := node as Dinosaur
		if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion() or actor.data == null:
			continue
		var id := actor.get_instance_id()
		present[id] = true
		if not tracks.has(id):
			var callback := _transition.bind(id, String(actor.name))
			tracks[id] = {"position": actor.global_position, "goal": actor._destination, "stalled": 0.0, "state": actor.state, "blocked": false, "actor_name": String(actor.name), "counts": _new_counts(), "reasons": {}, "reason": actor.ai_reason, "target_id": _target_id(actor)}
			if not actor.state_changed.is_connected(callback):
				actor.state_changed.connect(callback)
		if running:
			_sample_actor(actor, delta)
	for id: int in tracks.keys():
		if not present.has(id):
			# El actor puede seguir vivo fuera de la muestra y regresar más tarde.
			if is_instance_id_valid(id):
				var actor := instance_from_id(id) as Dinosaur
				var callback := _transition.bind(id, String(tracks[id]["actor_name"]))
				if is_instance_valid(actor) and actor.state_changed.is_connected(callback):
					actor.state_changed.disconnect(callback)
			tracks.erase(id)
	if running:
		samples.append(Vector2(Performance.get_monitor(Performance.TIME_PROCESS), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0)
		if samples.size() > SAMPLE_LIMIT:
			samples.pop_front()

func _transition(previous: Dinosaur.State, current: Dinosaur.State, id: int, actor_name: String) -> void:
	if not tracks.has(id):
		return
	var counts: Dictionary = tracks[id]["counts"]
	counts["transitions"] += 1
	if COUNTED_STATES.has(current):
		counts[COUNTED_STATES[current]] += 1
	var actor := instance_from_id(id) as Dinosaur
	var reason := actor.ai_reason if is_instance_valid(actor) else "—"
	_record("%s: %s → %s (%s)" % [actor_name, Dinosaur.State.keys()[previous], Dinosaur.State.keys()[current], reason])

func clear_history() -> void:
	history.clear()
	for track: Dictionary in tracks.values():
		track["counts"] = _new_counts()
		track["reasons"].clear()

func _new_counts() -> Dictionary:
	return {"transitions": 0, "attacks": 0, "warnings": 0, "searches": 0, "flights": 0, "targets": 0, "blocks": 0}

func _target_id(actor: Dinosaur) -> int:
	return actor._target.get_instance_id() if is_instance_valid(actor._target) else 0

func _record(message: String) -> void:
	history.append("%6.1fs  %s" % [elapsed, message])
	if history.size() > HISTORY_LIMIT:
		history.pop_front()

func _sample_actor(actor: Dinosaur, delta: float) -> void:
	var track: Dictionary = tracks[actor.get_instance_id()]
	var moving_state := actor.state in [Dinosaur.State.WANDER, Dinosaur.State.INVESTIGATE, Dinosaur.State.ATTACK, Dinosaur.State.FLEE, Dinosaur.State.SEARCH, Dinosaur.State.STALK]
	var trying := moving_state and actor._has_destination and actor._windup < 0.0 and actor.balance == Dinosaur.Balance.STABLE and actor.walk_speed > 0.0 and actor.global_position.distance_to(actor._destination) > 1.5
	var same_goal: bool = actor._destination.distance_to(track["goal"]) < 1.0 and actor.state == track["state"]
	var moved := actor.global_position.distance_to(track["position"]) > 0.12
	if trying and same_goal and not moved:
		track["stalled"] = float(track["stalled"]) + delta
	else:
		track["stalled"] = 0.0
		track["position"] = actor.global_position
		track["goal"] = actor._destination
	var blocked := trying and (float(track["stalled"]) >= 3.0 or actor.nav_failures >= 3)
	if blocked and not track["blocked"]:
		_record("%s: posible bloqueo de navegación" % actor.name)
		track["counts"]["blocks"] += 1
	track["blocked"] = blocked
	track["state"] = actor.state
	if actor.ai_reason != track["reason"]:
		track["reason"] = actor.ai_reason
		track["reasons"][actor.ai_reason] = int(track["reasons"].get(actor.ai_reason, 0)) + 1
	var target_id := _target_id(actor)
	if target_id != track["target_id"]:
		track["target_id"] = target_id
		if target_id != 0:
			track["counts"]["targets"] += 1

func _diagnosis(actor: Dinosaur, target: Node3D, track: Dictionary) -> String:
	var risk := DinosaurRiskAssessment.assess(actor, target)
	var text := "\n\nRiesgo de caza (umbral alto): %.0f/100\nHeridas +%.0f | Rival +%.0f | Enemigos visibles: %d | Aliados visibles: %d | Comiendo: %s" % [
		risk["score"], risk["wounds"], risk["rival"], risk["enemies"], risk["allies"], "Sí" if risk["eating"] else "No"]
	if track.is_empty():
		return text
	var counts: Dictionary = track["counts"]
	text += "\n\nTransiciones: %d | Ataques: %d | Advertencias: %d\nBúsquedas: %d | Huidas: %d | Objetivos nuevos: %d | Bloqueos: %d" % [
		counts["transitions"], counts["attacks"], counts["warnings"], counts["searches"], counts["flights"], counts["targets"], counts["blocks"]]
	var reasons: Dictionary = track["reasons"]
	var names: Array = reasons.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return reasons[a] > reasons[b])
	for reason: String in names.slice(0, 3):
		text += "\n  %d× %s" % [reasons[reason], reason]
	return text

func inspector(actor: Dinosaur) -> String:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
		return "Selecciona un dinosaurio activo."
	var target := actor._food if actor.state == Dinosaur.State.EAT else actor._target
	var target_label := String(target.name) if is_instance_valid(target) and target.is_inside_tree() and not target.is_queued_for_deletion() else "—"
	var track: Dictionary = tracks.get(actor.get_instance_id(), {})
	return ("Especie: %s | Estado: %s (%.1f s)\nIntención: %s | Prioridad: %.1f\nMotivo: %s\nObjetivo: %s | %s\nVisión: %s | Sin ver: %.1f s\nHambre: %.1f | Salud: %.1f/%.1f | Resistencia: %.1f\nManada: %s | Rol: %s | Equilibrio: %s\nBúsqueda: %.1f s | Persecución: %.1f s\nRuta: %s | Fallos: %d | Sin avance: %.1f s\n%s" % [
		actor.data.species, Dinosaur.State.keys()[actor.state], actor._state_time,
		DinosaurTargetUtility.Intent.keys()[actor.ai_intent], actor.ai_score, actor.ai_reason, target_label, DinosaurRelations.describe(actor, target),
		"Sí" if actor.perception.sees_target else "No", actor.perception.time_unseen, actor.hunger, actor.health, actor.max_health, actor.stamina,
		actor.data.pack, actor.ai_role, Dinosaur.Balance.keys()[actor.balance], actor.ai_search_elapsed, actor.ai_pursuit_time,
		"Activa" if actor._has_destination else "Sin destino", actor.nav_failures, float(track.get("stalled", 0.0)),
		"POSIBLE BLOQUEO (diagnóstico, no corrección)" if track.get("blocked", false) else "Sin alerta de bloqueo"]) + _diagnosis(actor, target if actor._valid(target) else null, track)

func performance() -> String:
	var total := Vector2.ZERO
	var peak := Vector2.ZERO
	for point in samples:
		total += point
		peak = Vector2(maxf(peak.x, point.x), maxf(peak.y, point.y))
	var mean := total / maxf(samples.size(), 1)
	return ("FPS: %.0f\nProceso: %.2f ms | Física: %.2f ms (media)\nPico: %.2f ms proceso / %.2f ms física\nMemoria estática: %.1f MiB (no memoria total)\nNodos: %.0f | Draw calls: %.0f\nDinosaurios observados: %d | Muestras: %d de %d\n\nMuestras durante simulación; en headless no representan rendimiento gráfico." % [
		Performance.get_monitor(Performance.TIME_FPS), mean.x, mean.y, peak.x, peak.y,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		tracks.size(), samples.size(), SAMPLE_LIMIT])
