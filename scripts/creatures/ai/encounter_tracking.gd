extends "res://scripts/creatures/dinosaur_ecology.gd"

## Relojes, transiciones y memoria de encuentros; independiente de la selección.
const Utility := preload("res://scripts/creatures/ai/target_utility.gd")
const Defense := preload("res://scripts/creatures/ai/defensive_policy.gd")
const EncounterMemory := preload("res://scripts/creatures/ai/encounter_memory.gd")
var ai_encounters := EncounterMemory.new()
## -1 indica que aún no se concedió una ventana de respuesta en este conflicto.
var ai_response_deadline := -1.0
## Pausa absoluta tras agotar una represalia; no se reinicia por más daño.
var ai_response_recover_until := 0.0
var ai_decision_left := 0.0
var ai_commit_time := 0.0
var ai_pursuit_time := 0.0
var ai_hunt_origin := Vector3.ZERO
var ai_seen := false
var ai_ignore_id := 0
var ai_ignore_time := 0.0
var ai_clock := 0.0
var ai_memory_prune_at := 0.0
var ai_recent_conflicts: Dictionary = {}
var ai_recover_time := 0.0
var ai_route_retry_time := 0.0
var ai_search_elapsed := 0.0
var ai_search_active := false
var ai_intent: Utility.Intent = Utility.Intent.NONE
var ai_clue := Vector3.ZERO
var _search_points: Array[Vector3] = []
var _last_dir := Vector3.ZERO

func _tick_dynamic(delta: float) -> void:
	ai_decision_left -= delta
	ai_clock += delta
	# Mantener pausas independientes: abandonar a B no borra la pausa de A.
	if ai_clock >= ai_memory_prune_at:
		ai_memory_prune_at = ai_clock + 1.0
		if not ai_recent_conflicts.is_empty():
			for id in ai_recent_conflicts.keys():
				if float(ai_recent_conflicts[id]) <= ai_clock:
					ai_recent_conflicts.erase(id)
		if not ai_encounters.warnings.is_empty() or not ai_encounters.blocked.is_empty():
			ai_encounters.prune(ai_clock)
	ai_commit_time = maxf(0.0, ai_commit_time - delta)
	ai_ignore_time = maxf(0.0, ai_ignore_time - delta)
	ai_defense_time = maxf(0.0, ai_defense_time - delta)
	if ai_defense_time <= 0.0 or not _valid(ai_attacker) or DinosaurRelations.same_pack(self, ai_attacker):
		ai_attacker = null
		ai_defense_time = 0.0
		ai_retaliation_radius = 0.0
	ai_recover_time = maxf(0.0, ai_recover_time - delta)
	ai_route_retry_time = maxf(0.0, ai_route_retry_time - delta)
	if ai_search_active:
		ai_search_elapsed += delta
	# Un encuentro de caza incluye la atención inicial y la búsqueda.
	# Cambiar de presa no concede un presupuesto nuevo.
	if _ai_engaged() or ai_intent == Utility.Intent.HUNT:
		ai_pursuit_time += delta
	if ai_search_active and state not in [State.SEARCH, State.INVESTIGATE]:
		ai_search_active = false

func _change(next: State) -> void:
	if dynamic_ai and next != state and state != State.DEAD:
		# La transición no arrastra ni la comida, ni los caminos, ni las
		# pistas o animaciones pendientes de la acción que termina.
		if state == State.EAT and next != State.EAT:
			_clear_food_tracking()
		if state in [State.SEARCH, State.INVESTIGATE] and next not in [State.SEARCH, State.INVESTIGATE]:
			_search_points.clear()
			ai_search_active = false
			ai_search_elapsed = 0.0
		_clear_cover()
		_reset_navigation()
	super._change(next)

func _ai_engaged() -> bool:
	return state in [State.ATTACK, State.STALK, State.THREATEN]

func _ai_is_defensive() -> bool:
	return ai_intent in [Utility.Intent.DEFEND, Utility.Intent.COMPETE]

func _ai_clear_tracking() -> void:
	_target = null
	perception.reset()
	ai_seen = false
	ai_score = 0.0
	ai_intent = Utility.Intent.NONE
	ai_role = "Individual"
	ai_commit_time = 0.0
	ai_search_active = false
	ai_search_elapsed = 0.0
	ai_pursuit_time = 0.0
	ai_response_deadline = -1.0
	ai_attacker = null
	ai_defense_time = 0.0
	ai_retaliation_radius = 0.0
	ai_clue = Vector3.ZERO
	_search_points.clear()
	_last_dir = Vector3.ZERO
	_clear_cover()
	_clear_food_tracking()
	_windup = -1.0
	_reset_navigation()

func _ai_pause_target(candidate: Node3D, duration: float) -> void:
	if is_instance_valid(candidate):
		ai_ignore_id = candidate.get_instance_id()
		ai_ignore_time = duration
		ai_recent_conflicts[ai_ignore_id] = maxf(float(ai_recent_conflicts.get(ai_ignore_id, 0.0)), ai_clock + duration)

func _ai_abandon(reason: String, recover: bool = false, pause_target: bool = true) -> void:
	if pause_target and is_instance_valid(_target):
		_ai_pause_target(_target, 5.0 if _ai_is_defensive() else 12.0)
	_ai_clear_tracking()
	ai_reason = reason
	if recover:
		ai_recover_time = 5.0
		_change(State.REST)
	else:
		_change(State.WANDER)
		# No reiniciar inmediatamente el mismo estímulo sin una nueva pista.
		_calm_time = maxf(_calm_time, 2.0)
	_rest_time = maxf(_rest_time, 1.0)

## Transición desde la capa de vida, sin que ésta dependa de campos de IA.
func _ai_prepare_flee() -> void:
	if _valid(_target):
		_ai_abandon("Retirada por peligro", true)
	else:
		# Incluso una presa retirada o muerta puede dejar memoria de caza.
		_ai_clear_tracking()
		# Conserva una causa específica si la decisión acaba de retirarse.
		if state != State.REST or ai_recover_time <= 0.0:
			ai_reason = "Retirada por peligro"

func _ai_track(candidate: Node3D, score: float, reason: String) -> void:
	var next_intent := _ai_kind(candidate)
	var continuing_hunt := ai_intent == Utility.Intent.HUNT and next_intent == Utility.Intent.HUNT
	var continuing_defense := _ai_is_defensive() and next_intent in [Utility.Intent.DEFEND, Utility.Intent.COMPETE]
	var preserve_budget := continuing_hunt or continuing_defense
	var previous_response := ai_response_deadline
	var previous_elapsed := ai_pursuit_time
	var previous_origin := ai_hunt_origin
	# No heredar visión, rumbo ni comida de otro individuo. La caza
	# conserva su límite total y la memoria del daño es independiente.
	var previous_attacker := ai_attacker
	var retaliation := ai_defense_time
	var retaliation_radius := ai_retaliation_radius
	_ai_clear_tracking()
	if _valid(previous_attacker) and not DinosaurRelations.same_pack(self, previous_attacker) and retaliation > 0.0:
		ai_attacker = previous_attacker
		ai_defense_time = retaliation
		ai_retaliation_radius = retaliation_radius
	_target = candidate
	ai_score = score
	ai_intent = next_intent
	ai_reason = reason
	ai_commit_time = 2.0
	ai_hunt_origin = previous_origin if preserve_budget else global_position
	ai_pursuit_time = previous_elapsed if preserve_budget else 0.0
	ai_response_deadline = previous_response if continuing_defense else -1.0
	ai_seen = true
	perception.last_seen = candidate.global_position
	perception.time_unseen = 0.0
	if _ai_is_defensive():
		ai_recover_time = 0.0
		if state != State.THREATEN:
			_change(State.THREATEN)
		else:
			_state_time = 0.0
	else:
		_change(State.WANDER)

func _ai_kind(candidate: Node3D) -> Utility.Intent:
	if not _valid(candidate) or candidate == self or DinosaurRelations.same_pack(self, candidate):
		return Utility.Intent.NONE
	if Defense.confirmed_aggressor(self, candidate) \
			and global_position.distance_to(candidate.global_position) <= Defense.conflict_range(self, candidate):
		return Utility.Intent.DEFEND
	if candidate == _target:
		if ai_intent == Utility.Intent.COMPETE and _ai_engaged() and _distance_to(ai_hunt_origin) <= data.defense_leash:
			return Utility.Intent.COMPETE
		if ai_intent == Utility.Intent.DEFEND and Defense.can_defend(self, candidate) and global_position.distance_to(candidate.global_position) <= Defense.conflict_range(self, candidate):
			return Utility.Intent.DEFEND
		if ai_intent == Utility.Intent.HUNT and hunger >= data.hungry_at * 0.65 and Utility.hunt_eligible(self, candidate):
			return Utility.Intent.HUNT
	return Utility.intent(self, candidate)

func _ai_ignores(candidate: Node3D) -> bool:
	if not _valid(candidate):
		return false
	if ai_defense_time > 0.0 and candidate == ai_attacker:
		return false
	var id := candidate.get_instance_id()
	return (ai_ignore_time > 0.0 and id == ai_ignore_id) or float(ai_recent_conflicts.get(id, 0.0)) > ai_clock

## Solo se llama con una posición observada. Cambiar el mapa o desplazar
## realmente al objetivo permite reintentar; otro golpe no borra una barrera.
func _ai_route_blocked(candidate: Node3D, observed: Vector3) -> bool:
	if ai_encounters.blocked.is_empty():
		return false
	var iteration := NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map)
	return ai_encounters.route_blocked(candidate.get_instance_id(), observed, ai_clock, iteration)

func _ai_remember_blocked() -> bool:
	if not _valid(_target) or not ai_seen:
		return false
	var iteration := NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map)
	ai_encounters.remember_blocked(_target.get_instance_id(), perception.last_seen, ai_clock, iteration)
	return true

func _ai_score_candidate(candidate: Node3D, eye: Vector3) -> float:
	if not _valid(candidate) or candidate == self:
		return -INF
	if _ai_ignores(candidate):
		return -INF
	if _distance_to(candidate.global_position) > data.sight_range * perception.visibility_factor:
		return -INF
	if not perception.can_see(self, eye, candidate) or not _can_approach_elevation(candidate):
		return -INF
	var kind := _ai_kind(candidate)
	if kind == Utility.Intent.NONE:
		return -INF
	var observed := candidate.global_position
	# Dentro del alcance de contacto no necesita resolver una ruta.
	var close_contact := global_position.distance_to(observed) <= bite_range and absf(observed.y - global_position.y) < 1.5
	if not close_contact and _ai_route_blocked(candidate, observed):
		return -INF
	# Una advertencia ya emitida se recuerda, pero no protege a un
	# agresor real, a una intrusión más cercana ni bloquea una caza válida.
	if kind in [Utility.Intent.DEFEND, Utility.Intent.COMPETE] and not Defense.confirmed_aggressor(self, candidate) \
			and ai_encounters.warning_repeated(candidate.get_instance_id(), observed, ai_clock, global_position,
				global_position.distance_to(observed) <= Defense.strike(self)):
		return -INF
	if kind == Utility.Intent.HUNT and (state == State.EAT or ai_recover_time > 0.0 or health <= flee_health):
		return -INF
	# Una represalia confirmada y visible prevalece sobre presas o intrusos pasivos.
	if kind == Utility.Intent.DEFEND and Defense.confirmed_aggressor(self, candidate):
		return 150.0 if ai_clock >= ai_response_recover_until else -INF
	var score := Utility.score(self, candidate, kind)
	return score if score >= 22.0 else -INF

