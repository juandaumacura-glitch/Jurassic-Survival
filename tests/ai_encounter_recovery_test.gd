extends SceneTree

## Regresiones del informe experimental 10.2.5: reloj defensivo, avisos
## y memoria de rutas. Los actores usan física, percepción y daño reales.
const S := Dinosaur.State
const I := DinosaurTargetUtility.Intent
const Defense := preload("res://scripts/creatures/ai/defensive_policy.gd")
const Memory := preload("res://scripts/creatures/ai/encounter_memory.gd")
var failures := 0
var checks := 0
var lab: DynamicAILab

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for _i in count:
		await physics_frame

func until(condition: Callable, limit: int) -> bool:
	for _i in limit:
		if condition.call():
			return true
		await physics_frame
	return condition.call()

func place_player(actor: Dinosaur, distance: float) -> void:
	lab.player.global_position = actor.global_position - actor.global_basis.z * distance
	lab.player.global_position.y = 0.08
	lab.player.velocity = Vector3.ZERO

func setup(number: int, distance: float) -> Dinosaur:
	lab._set_scenario(number)
	var actor := lab.defender if number == 5 else lab.hunter
	for animal in lab.test_dinosaurs:
		animal.set_physics_process(false)
		if animal != actor:
			animal.global_position = Vector3(-25, 0.08, 20 - 6 * lab.test_dinosaurs.find(animal))
	actor.global_position = Vector3(8, 0.08, 9)
	actor.rotation.y = 0.0
	actor.home = actor.global_position
	actor.territory_center = actor.global_position
	actor.rng.seed = 83017
	actor.data.pack = &""
	actor.data.hunger_rate = 0.0
	actor.hunger = 0.0
	actor.stamina = 100.0
	actor.balance_enabled = false
	actor._rest_time = 999.0
	lab.player.set_physics_process(false)
	lab.player.respawn_protection = 0.0
	place_player(actor, distance)
	await frames(8)
	return actor

func hit(actor: Dinosaur) -> void:
	actor.apply_damage(1.0, actor.global_position + Vector3.UP, Vector3.BACK, lab.player, false)

func _run() -> void:
	lab = (load("res://scenes/fase10_ai_lab.tscn") as PackedScene).instantiate() as DynamicAILab
	root.add_child(lab)
	await frames(20)
	for species_number in [4, 5]:
		var distance := 4.8 if species_number == 4 else 6.0
		var actor := await setup(species_number, distance)
		var label := str(actor.data.species)
		# El presupuesto reducido reproduce el mismo final de conflicto
		# sin desactivar la nueva salida anticipada de advertencia.
		actor.data.defense_budget = 2.5
		actor.set_physics_process(true)
		check(await until(func(): return actor.state == S.THREATEN, 120), label + ": advertencia inicial")
		check(await until(func(): return actor.ai_pursuit_time >= 2.2, 180), label + ": cerca del límite real")
		var original_origin := actor.ai_hunt_origin
		hit(actor)
		var hp := lab.player.health
		check(await until(func(): return actor.state == S.ATTACK and actor.ai_response_deadline > actor.data.defense_budget, 90), label + ": agresión tardía abre ventana acotada")
		var deadline := actor.ai_response_deadline
		check(actor.ai_hunt_origin == original_origin and actor.ai_pursuit_time >= 2.2 and deadline <= actor.data.defense_budget + Defense.response_window(actor), label + ": conserva origen y límite total")
		hit(actor)
		await frames(4)
		check(is_equal_approx(actor.ai_response_deadline, deadline), label + ": impactos no renuevan la ventana")
		check(await until(func(): return lab.player.health < hp, 240), label + ": represalia tardía llega a contacto real")
		place_player(actor, 25.0)
		check(await until(func(): return actor.ai_intent == I.NONE and actor._target == null, 120), label + ": se retira sin cazar")

	var r := await setup(4, 4.8)
	r.set_physics_process(true)
	var player_hp := lab.player.health
	check(await until(func(): return r.state == S.THREATEN, 120), "Presencia pasiva provoca aviso")
	check(await until(func(): return r.ai_reason == "Defensa: advertencia cumplida" and r.state == S.WANDER, 240), "Aviso pasivo tiene salida anticipada")
	# Mantener al actor en el mismo sitio para aislar la decisión de la
	# variación de distancias que causaría su recorrido aleatorio.
	r.set_physics_process(false)
	var eye := r.get_eye_position()
	check(r._ai_score_candidate(lab.player, eye) == -INF, "El mismo intruso pasivo no reinicia la advertencia")
	var original_position := r.global_position
	r.global_position -= r.global_basis.z * 2.0
	await frames(3)
	check(r._ai_score_candidate(lab.player, r.get_eye_position()) == -INF, "El propio movimiento no convierte a un intruso inmóvil en agresor")
	r.global_position = original_position
	place_player(r, 2.0)
	await frames(3)
	check(r._ai_score_candidate(lab.player, r.get_eye_position()) > -INF, "Acercamiento real no queda suprimido por la memoria")
	place_player(r, 4.8)
	await frames(3)
	hit(r)
	check(r._ai_score_candidate(lab.player, r.get_eye_position()) > -INF, "Daño confirmado no queda suprimido por memoria de aviso")
	r.set_physics_process(true)
	check(await until(func(): return lab.player.health < player_hp, 300), "Nueva agresión después del aviso causa respuesta física")

	r = await setup(4, 4.8)
	r.data.defense_budget = 2.5
	r.run_speed = 0.0
	r.walk_speed = 0.0
	r.set_physics_process(true)
	check(await until(func(): return r.state == S.THREATEN, 120), "Preparación para daño reiterado")
	check(await until(func(): return r.ai_pursuit_time >= 2.2, 180), "Daño reiterado comienza en el límite")
	hit(r)
	check(await until(func(): return r.ai_response_deadline > 0.0, 45), "Ventana de reacción registrada")
	var hard_deadline := r.ai_response_deadline
	var unchanged := true
	for frame in 360:
		if frame % 10 == 0:
			hit(r)
		await physics_frame
		if not r._ai_engaged():
			break
		unchanged = unchanged and is_equal_approx(r.ai_response_deadline, hard_deadline)
	check(unchanged and not r._ai_engaged() and r.ai_intent == I.NONE, "Golpes continuos no prolongan un mismo conflicto")
	check(r.ai_response_recover_until > r.ai_clock, "Pausa de recuperación tras agotar respuesta")
	for frame in 100:
		if frame % 10 == 0:
			hit(r)
		await physics_frame
	check(not r._ai_engaged(), "Daño repetido durante la pausa no reinicia ATTACK")

	r = await setup(4, 10.0)
	r.hunger = 90.0
	r._ai_track(lab.player, 90.0, "Ruta de prueba")
	r.perception.last_seen = lab.player.global_position
	r._change(S.ATTACK)
	r.nav_failures = 3
	check(r._ai_guard() and r.state == S.WANDER and r._target == null, "Fallo de ruta termina acción y limpia objetivo")
	check(r._ai_route_blocked(lab.player, lab.player.global_position), "Recuerda destino de la ruta bloqueada")
	check(r._ai_score_candidate(lab.player, r.get_eye_position()) == -INF, "No reintenta el mismo objetivo visible")
	place_player(r, 6.0)
	await frames(3)
	check(not r._ai_route_blocked(lab.player, lab.player.global_position) and r._ai_score_candidate(lab.player, r.get_eye_position()) > -INF, "Movimiento relevante permite reevaluar la ruta")
	var memory := Memory.new()
	var id := lab.player.get_instance_id()
	memory.remember_blocked(id, Vector3.ZERO, 0.0, 2)
	check(memory.route_blocked(id, Vector3.ZERO, 1.0, 2), "Memoria de ruta vigente")
	check(not memory.route_blocked(id, Vector3.ZERO, 1.0, 3), "Cambio de mapa invalida impedimento")
	memory.remember_blocked(id, Vector3.ZERO, 0.0, 3)
	check(not memory.route_blocked(id, Vector3.ZERO, Memory.BLOCKED_PAUSE + 1.0, 3), "Obstáculo puede reevaluarse tras vencer memoria")
	for key in 40:
		memory.remember_warning(key + 1, Vector3.ZERO, 0.0)
	check(memory.warnings.size() == Memory.MAX_ENTRIES, "Memoria local acotada")
	memory.prune(Memory.WARNING_PAUSE + 1.0)
	check(memory.warnings.is_empty(), "Memoria expirada se libera")
	lab.queue_free()
	await frames(8)
	check(get_nodes_in_group("dinosaurs").is_empty(), "Sin actores residuales")
	print("Encuentros y rutas: ", checks, " comprobaciones; fallos: ", failures)
	quit(1 if failures else 0)
