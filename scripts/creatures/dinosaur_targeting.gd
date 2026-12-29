extends "res://scripts/creatures/ai/transition_guard.gd"

## Selección de objetivos, territorio, cohesión de manada y respuesta a estímulos.


func _find_territorial_intruder() -> DinosaurCore:
	var best: DinosaurCore = null
	var best_distance := INF
	var eye := get_eye_position()
	for other: DinosaurCore in living_dinosaurs():
		if other == self or not should_defend_against(other):
			continue
		var distance := _distance_to(other.global_position)
		if distance < best_distance and (distance < 3.5 or perception.can_see(self, eye, other)):
			best = other
			best_distance = distance
	return best

func _select_target() -> void:
	if dynamic_ai:
		_ai_select()
		return
	# No cambia de objetivo durante una persecución activa.
	if state in [State.THREATEN, State.ATTACK, State.STALK] and _valid(_target) \
			and perception.time_unseen < 4.0:
		return
	if state in [State.ATTACK, State.STALK]:
		return
	_target = null
	if data.diet == DinosaurData.Diet.HERBIVORE:
		if data.territorial:
			_target = _find_territorial_intruder()
		return

	# Los carnívoros pueden perseguir al jugador, pero solo cazan otras especies
	# si están hambrientos (o si protegen un territorio).
	if data.hunts_player and _valid(_player) \
			and _distance_to(_player.global_position) <= data.player_hunt_range \
			and perception.can_see(self, global_position + Vector3.UP * 1.7, _player):
		_target = _player
		return
	var hunting_allowed := hunger >= data.hungry_at
	if not hunting_allowed or data.prey.is_empty():
		return
	var best := data.sight_range if data != null else 20.0
	for other: DinosaurCore in living_dinosaurs():
		var distance := _distance_to(other.global_position)
		if other == self or not other.is_targetable() or not can_hunt_species(other.data.species):
			continue
		if other.data.diet == DinosaurData.Diet.CARNIVORE or distance >= best:
			continue
		if perception.can_see(self, global_position + Vector3.UP * 1.7, other):
			_target = other
			best = distance

func _nearby_threat() -> Node3D:
	var eye := get_eye_position()
	var best: Node3D
	var best_score := -INF
	if _valid(_player) and _distance_to(_player.global_position) < data.flee_distance \
			and perception.can_see(self, eye, _player):
		if not dynamic_ai:
			return _player
		best = _player
		best_score = 1.0 - _distance_to(_player.global_position) / maxf(data.flee_distance, 1.0)
	for other in living_dinosaurs():
		if other == self or not DinosaurRelations.is_predator(other):
			continue
		var distance := _distance_to(other.global_position)
		if distance >= data.flee_distance or not perception.can_see(self, eye, other):
			continue
		if not dynamic_ai:
			return other
		# El depredador suele representar mayor peligro que un humano;
		# la proximidad sigue importando. Solo amenazas visibles.
		var score := 0.35 + 1.6 * (1.0 - distance / maxf(data.flee_distance, 1.0))
		if score > best_score:
			best = other
			best_score = score
	return best

## Los miembros de una manada vuelven a reunirse si se alejan demasiado del líder.

func _follow_pack_if_separated() -> bool:
	if not advanced_ecology or not _valid(pack_leader) or not shares_pack_with(pack_leader) or pack_leader == self:
		return false
	if pack_leader.state == State.DEAD or pack_leader.state == State.FLEE:
		return false
	if not _pack_is_separated(9.0):
		return false
	var away := global_position - pack_leader.global_position
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = -pack_leader.global_basis.z
	var side := away.normalized().cross(Vector3.UP)
	var offset := away.normalized() * 3.2 + side * (2.0 if get_index() % 2 == 0 else -2.0)
	_go_to(pack_leader.global_position + offset)
	return true

func _pack_alert_impl(target: Node3D, point: Vector3) -> void:
	if dynamic_ai:
		if not _valid(target) or state == State.FLEE or state == State.DEAD or ai_recover_time > 0.0:
			return
		if ai_cooperation < 0.3 or _ai_ignores(target) or _ai_route_blocked(target, point) or hunger < data.hungry_at or not Utility.hunt_eligible(self, target) or ai_search_active or _calm_time > 0.0:
			return
		if _ai_engaged() or perception.sees_target or ai_intent != Utility.Intent.NONE:
			return
		# Solo comunica las coordenadas observadas por el compañero.
		_target = null
		perception.reset()
		ai_seen = false
		ai_reason = "Aviso de la manada"
		_start_search(point)
		return
	if state in [State.WANDER, State.REST, State.EAT, State.GRAZE, State.INVESTIGATE, State.SEARCH]:
		_target = target
		_calm_time = 0.0
		_start_search(point)

# --- Estímulos --------------------------------------------------------------

func _hear_noise_impl(point: Vector3, radius: float) -> void:
	if state == State.DEAD or global_position.distance_to(point) > radius:
		return
	if data.timid:
		if dynamic_ai and state == State.REST and ai_recover_time > 0.0 and _distance_to(point) > 6.0:
			return
		if radius >= 30.0:
			_flee_from_point(point, false)
		return
	if dynamic_ai and state == State.REST and ai_recover_time > 0.0:
		return
	if state in [State.WANDER, State.REST] and _calm_time <= 0.0:
		if not dynamic_ai or ai_curiosity >= 0.35 or radius >= 25.0:
			if dynamic_ai:
				ai_reason = "Investiga ruido"
			investigate(point)
	elif state == State.SEARCH:
		if dynamic_ai:
			ai_clue = point
			ai_reason = "Nueva pista sonora"
		_search_points = [point]
		_has_destination = false
		_rest_time = 0.0
	elif state == State.INVESTIGATE:
		_rest_time = 3.0
		_go_to(point)


## Ruido explícito del evento de juego: no depende del volumen de los altavoces.

func _hear_weapon_noise_impl(point: Vector3, radius: float) -> void:
	if state == State.DEAD or global_position.distance_to(point) > radius:
		return
	if data.diet == DinosaurData.Diet.HERBIVORE:
		if data.timid:
			if radius >= 25.0:
				_flee_from_point(point, false)
		elif state in [State.WANDER, State.REST] and _calm_time <= 0.0 and (not dynamic_ai or ai_recover_time <= 0.0):
			# Los defensores territoriales investigan el estruendo, pero solo
			# atacan cuando identifican un carnívoro dentro de su zona.
			investigate(point)
		return
	if not data.eats_meat:
		return
	weapon_alert_time = maxf(weapon_alert_time, 10.0)
	if dynamic_ai and state == State.REST and ai_recover_time > 0.0:
		return
	if dynamic_ai and _calm_time > 0.0 and state in [State.WANDER, State.REST]:
		return
	last_weapon_noise = point
	# No abandona una presa visible ni deja de huir por escuchar un sonido.
	if state in [State.FLEE, State.ATTACK, State.THREATEN, State.STALK]:
		return
	_calm_time = 0.0
	if state == State.SEARCH:
		if dynamic_ai:
			ai_clue = point
			ai_reason = "Nueva pista sonora"
		_search_points = [point]
		_has_destination = false
		_rest_time = 0.0
	else:
		if dynamic_ai:
			ai_reason = "Investiga sonido fuerte"
		investigate(point)

func _start_search(point: Vector3) -> void:
	if dynamic_ai:
		if _ai_is_defensive():
			_ai_abandon("Defensa: perdió contacto")
			return
		ai_clue = point
		if _ai_engaged():
			ai_reason = "Perdió la visión: búsqueda"
	if dynamic_ai and not ai_search_active:
		ai_search_active = true
		ai_search_elapsed = 0.0
		perception.last_seen = point
	_change(State.SEARCH)
	# Primero donde lo vio, luego hacia donde huía y alrededor.
	_search_points = [point, point + _last_dir * 5.0]
	for i in 2:
		var angle := rng.randf() * TAU
		_search_points.append(point + Vector3(cos(angle), 0.0, sin(angle)) * 5.0)
	_rest_time = 0.0
