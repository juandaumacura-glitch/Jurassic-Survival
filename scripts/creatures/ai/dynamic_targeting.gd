extends "res://scripts/creatures/dinosaur_ecology.gd"

## Selección, intención y memoria de objetivos.
const Utility := preload("res://scripts/creatures/ai/target_utility.gd")
const Defense := preload("res://scripts/creatures/ai/defensive_policy.gd")
var ai_decision_left := 0.0
var ai_commit_time := 0.0
var ai_pursuit_time := 0.0
var ai_hunt_origin := Vector3.ZERO
var ai_seen := false
var ai_ignore_id := 0
var ai_ignore_time := 0.0
var ai_clock := 0.0
var ai_recent_conflicts: Dictionary = {}
var ai_recover_time := 0.0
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
	if ai_decision_left <= 0.0 and not ai_recent_conflicts.is_empty():
		for id in ai_recent_conflicts.keys():
			if float(ai_recent_conflicts[id]) <= ai_clock:
				ai_recent_conflicts.erase(id)
	ai_commit_time = maxf(0.0, ai_commit_time - delta)
	ai_ignore_time = maxf(0.0, ai_ignore_time - delta)
	ai_defense_time = maxf(0.0, ai_defense_time - delta)
	if ai_defense_time <= 0.0 or not _valid(ai_attacker) or DinosaurRelations.same_pack(self, ai_attacker):
		ai_attacker = null
		ai_defense_time = 0.0
		ai_retaliation_radius = 0.0
	ai_recover_time = maxf(0.0, ai_recover_time - delta)
	if ai_search_active:
		ai_search_elapsed += delta
	if _ai_engaged():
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

func _ai_abandon(reason: String, recover: bool = false) -> void:
	if is_instance_valid(_target):
		ai_ignore_id = _target.get_instance_id()
		ai_ignore_time = 5.0 if _ai_is_defensive() else 12.0
		ai_recent_conflicts[ai_ignore_id] = ai_clock + ai_ignore_time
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
	# No heredar visión, rumbo, comida ni presupuesto de otro individuo.
	var previous_attacker := ai_attacker
	var retaliation := ai_defense_time
	var retaliation_radius := ai_retaliation_radius
	_ai_clear_tracking()
	if is_instance_valid(previous_attacker) and previous_attacker == candidate and retaliation > 0.0:
		ai_attacker = previous_attacker
		ai_defense_time = retaliation
		ai_retaliation_radius = retaliation_radius
	_target = candidate
	ai_score = score
	ai_intent = next_intent
	ai_reason = reason
	ai_commit_time = 2.0
	ai_hunt_origin = global_position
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
		if ai_intent == Utility.Intent.DEFEND and global_position.distance_to(candidate.global_position) <= Defense.conflict_range(self, candidate):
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
	if kind == Utility.Intent.HUNT and (state == State.EAT or ai_recover_time > 0.0):
		return -INF
	# Una represalia confirmada y visible prevalece sobre presas o intrusos pasivos.
	if kind == Utility.Intent.DEFEND and Defense.confirmed_aggressor(self, candidate):
		return 150.0
	var score := Utility.score(self, candidate, kind)
	return score if score >= 22.0 else -INF

func _ai_select() -> void:
	if state == State.DEAD or state == State.FLEE or data.timid:
		return
	if _ai_engaged() and not _valid(_target):
		_ai_abandon("Objetivo perdido o muerto")
		return
	if _valid(_target) and _ai_engaged():
		if stamina <= data.retreat_stamina or health <= flee_health:
			var retreat_point := perception.last_seen if ai_seen else global_position - global_basis.z
			_ai_abandon("Fatiga o heridas: retirada", true)
			call("_flee_from_point", retreat_point, false)
			return
		if not _ai_is_defensive():
			if ai_intent == Utility.Intent.HUNT and hunger < data.hungry_at * 0.65:
				# Resolver tras actualizar percepción en este mismo paso.
				return
			if ai_pursuit_time >= data.pursuit_budget * lerpf(0.8, 1.2, ai_persistence) or _distance_to(ai_hunt_origin) > data.hunt_leash:
				_ai_abandon("Límite de persecución", true)
				return
			if ai_seen and perception.time_unseen > data.lost_sight_grace:
				ai_reason = "Perdió la visión: búsqueda"
				call("_start_search", perception.last_seen)
		# Defensa cerrada: la acción evalúa la visión fresca y su propio
		# presupuesto antes de permitir una mordida. No cambia de víctima.
		else:
			# Durante una defensa solo se reconsidera un agresor confirmado
			# o un depredador dominante. No se busca una presa más rentable.
			if ai_decision_left <= 0.0:
				ai_decision_left = data.decision_interval
				var eye_defense := get_eye_position()
				for rival: DinosaurCore in living_dinosaurs():
					if rival != self and rival.is_targetable() and Utility.dangerous_rival(self, rival) \
							and _distance_to(rival.global_position) < minf(9.0, data.sight_range) \
							and perception.can_see(self, eye_defense, rival):
						var danger := rival.global_position
						_ai_abandon("Defensa: evita depredador dominante", true)
						call("_flee_from_point", danger, false)
						return
				if Defense.confirmed_aggressor(self, ai_attacker) and ai_attacker != _target \
						and _distance_to(ai_attacker.global_position) <= Defense.conflict_range(self, ai_attacker) \
						and _can_approach_elevation(ai_attacker) \
						and perception.can_see(self, eye_defense, ai_attacker):
					# Cambiar de agresor no debe prolongar el mismo conflicto.
					var elapsed := ai_pursuit_time
					var origin := ai_hunt_origin
					_ai_track(ai_attacker, 100.0, "Defensa: nuevo agresor confirmado")
					ai_pursuit_time = elapsed
					ai_hunt_origin = origin
			return
	if not _ai_engaged() and stamina <= data.retreat_stamina:
		if state != State.REST:
			_ai_abandon("Recupera resistencia", true)
		return
	if ai_decision_left > 0.0:
		return
	var interval_scale := 1.0
	if _valid(_player) and _distance_to(_player.global_position) > 70.0 and not _ai_engaged():
		interval_scale = 2.0
	ai_decision_left = data.decision_interval * (1.0 + caution * 0.3) * interval_scale
	var eye := get_eye_position()
	var best: Node3D
	var best_score := -INF
	var current_score := _ai_score_candidate(_target, eye)
	if current_score > -INF:
		best = _target
		best_score = current_score
	var player_score := _ai_score_candidate(_player, eye)
	if player_score > best_score:
		best = _player
		best_score = player_score
	for other: DinosaurCore in living_dinosaurs():
		if other == self or not other.is_targetable():
			continue
		if _distance_to(other.global_position) < minf(9.0, data.sight_range) \
				and Utility.dangerous_rival(self, other) and perception.can_see(self, eye, other):
			var danger := other.global_position
			_ai_abandon("Evita depredador dominante", true)
			call("_flee_from_point", danger, false)
			return
		var score := _ai_score_candidate(other, eye)
		if score > best_score:
			best = other
			best_score = score
	if best == null:
		ai_score = 0.0
		if not _ai_engaged() and state not in [State.SEARCH, State.INVESTIGATE]:
			_target = null
			ai_seen = false
			ai_intent = Utility.Intent.NONE
			perception.reset()
		return
	if best == _target:
		var current_kind := _ai_kind(best)
		if current_kind != ai_intent:
			_ai_track(best, best_score, "Reevalúa intención")
		else:
			ai_score = best_score
		return
	var lost := current_score == -INF
	var immediate_defense := _ai_kind(best) == Utility.Intent.DEFEND and _distance_to(best.global_position) <= Defense.escalation_range(self, best)
	if not lost and not immediate_defense and (ai_commit_time > 0.0 or best_score < current_score + data.switch_margin):
		ai_score = current_score
		return
	_ai_track(best, best_score, "Defiende espacio personal" if _ai_kind(best) == Utility.Intent.DEFEND else ("Nueva presa visible" if lost else "Cambia a objetivo de mayor valor"))

## Guardia de transiciones: se evalúa con la percepción del paso físico actual.
func _ai_guard() -> bool:
	if not dynamic_ai:
		return false
	if nav_failures >= 3:
		if state == State.WANDER:
			_reset_navigation()
			_rest_time = 2.0
			ai_reason = "Ruta bloqueada: cambia recorrido"
		else:
			_ai_abandon("Ruta bloqueada: abandona acción", state == State.FLEE)
		return true
	if _ai_engaged() and not _valid(_target):
		_ai_abandon("Objetivo perdido o muerto")
		return true
	if _ai_engaged() and _valid(_target):
		if DinosaurRelations.same_pack(self, _target):
			_ai_abandon("Objetivo ahora es aliado")
			return true
		if perception.sees_target and not _can_approach_elevation(_target):
			_ai_abandon("Objetivo fuera de altura navegable")
			return true
	if ai_intent == Utility.Intent.HUNT and _ai_engaged() and hunger < data.hungry_at * 0.65:
		if perception.sees_target and Defense.intrudes(self, _target):
			_ai_track(_target, Utility.score(self, _target, Utility.Intent.DEFEND), "Saciado: defensa personal")
		else:
			_ai_abandon("Saciado", true)
		return true
	if ai_intent == Utility.Intent.HUNT and _ai_engaged() and perception.sees_target and not Utility.hunt_eligible(self, _target):
		if Defense.intrudes(self, _target):
			_ai_track(_target, Utility.score(self, _target, Utility.Intent.DEFEND), "Defensa sin caza")
		else:
			_ai_abandon("Objetivo de caza fuera de alcance")
		return true
	if state == State.SEARCH and ai_intent == Utility.Intent.HUNT:
		if not _valid(_target) or hunger < data.hungry_at * 0.65:
			_ai_abandon("Búsqueda: presa inválida o saciedad")
			return true
		if DinosaurRelations.same_pack(self, _target):
			_ai_abandon("Búsqueda: objetivo ahora es aliado")
			return true
	if state == State.INVESTIGATE and _state_time >= data.search_duration:
		_ai_abandon("Investigación agotada")
		return true
	if state == State.SEARCH and ai_search_elapsed >= data.search_duration * lerpf(0.85, 1.15, ai_persistence):
		_ai_abandon("Búsqueda agotada")
		return true
	return false
