extends "res://scripts/creatures/ai/defense_behavior.gd"

## Máquina de estados y comportamiento táctico.

var _scent_time := 0.0

func _think(delta: float) -> void:
	if _ai_guard() or _think_defense(delta):
		return
	# Recién escapado, solo reacciona si se le echan encima.
	var alerted := perception.is_alerted() and _valid(_target) \
			and (_calm_time <= 0.0 or _distance_to(_target.global_position) < 4.0)
	if dynamic_ai and ((ai_recover_time > 0.0 and not _ai_is_defensive()) or ai_intent == Utility.Intent.NONE):
		alerted = false
	if dynamic_ai and ai_intent == Utility.Intent.HUNT and state in [State.WANDER, State.THREATEN] and not perception.sees_target and ai_seen and perception.time_unseen > data.lost_sight_grace:
		_start_search(perception.last_seen)
		return
	if data.timid and state != State.FLEE:
		var threat := _nearby_threat()
		if threat != null:
			_flee_from_point(threat.global_position)
			return
		alerted = false
	match state:
		State.WANDER:
			if alerted:
				_engage()
				return
			# No iniciar otra tarea mientras se reconoce a una presa visible.
			if dynamic_ai and ai_intent == Utility.Intent.HUNT and _valid(_target):
				_has_destination = false
				if perception.sees_target:
					_face(_target.global_position, delta)
				elif ai_seen:
					_face(perception.last_seen, delta)
				return
			if dynamic_ai and ai_route_retry_time > 0.0:
				return
			if _follow_pack_if_separated():
				return
			if _calm_time <= 0.0:
				if _try_eat() or _try_smell():
					return
				var needs_healing := health < max_health and (not dynamic_ai or data.heal_rate > 0.0)
				if (needs_healing or leg_injury.length_squared() > 0.001) and _state_time > 8.0 and weapon_alert_time <= 0.0:
					_change(State.REST)
					return
			if dynamic_ai and data.territorial and _distance_to(territory_center) > data.territory_radius:
				ai_reason = "Regresa a su territorio"
				_go_to(territory_center)
				return
			if not _has_destination:
				_rest_time -= delta
				if _rest_time <= 0.0:
					_pick_wander_point()
		State.INVESTIGATE:
			if alerted:
				_engage()
				return
			if not _has_destination:
				_rest_time -= delta
				# Olfatea mirando a los lados antes de rendirse.
				rotate_y(sin(_state_time * 2.0) * delta)
			# No se rinde mientras tenga algo a la vista.
			if not perception.sees_target \
					and ((not _has_destination and _rest_time <= 0.0) or _state_time > 14.0):
				if dynamic_ai:
					_ai_abandon("Investigación sin pistas")
				else:
					_change(State.WANDER)
		State.THREATEN:
			_face(perception.last_seen, delta)
			var close := _valid(_target) and perception.sees_target \
					and _distance_to(_target.global_position) < 3.5
			if _state_time >= (0.6 if close else 1.5):
				if perception.sees_target:
					_change(State.ATTACK)
				elif not dynamic_ai:
					investigate(perception.last_seen)
				# En caza dinámica espera el margen visual y pasa a SEARCH.
		State.ATTACK:
			_think_attack(delta)
		State.STALK:
			_think_stalk()
		State.SEARCH:
			_think_search(delta)
		State.EAT:
			if alerted and _valid(_target):
				_engage()
				return
			_think_eat(delta)
		State.GRAZE:
			if alerted and _valid(_target):
				_engage()
				return
			_think_graze(delta)
		State.REST:
			if alerted:
				_engage()
				return
			health = minf(health + data.heal_rate * delta, max_health)
			leg_injury.x = move_toward(leg_injury.x, 0.0, delta * 0.025)
			leg_injury.y = move_toward(leg_injury.y, 0.0, delta * 0.025)
			var healed := health >= max_health and leg_injury.length_squared() < 0.001
			var recovered := not dynamic_ai or (stamina >= 65.0 and ai_recover_time <= 0.0)
			# El descanso antiguo exigía 100% de salud, incluso con curación
			# desactivada. La pausa dinámica es finita; mantiene las lesiones.
			if recovered and (healed or (dynamic_ai and _state_time >= 20.0)):
				if healed:
					leg_injury = Vector2.ZERO
				if dynamic_ai and not healed:
					_calm_time = maxf(_calm_time, 4.0)
				_change(State.WANDER)
		State.FLEE:
			if not _has_destination:
				_pick_flee_point()
			if _state_time > 6.0:
				_calm_time = 12.0
				if dynamic_ai:
					_ai_clear_tracking()
					ai_reason = "Recuperación tras huida"
					ai_recover_time = maxf(ai_recover_time, 4.0)
				else:
					perception.reset()
				_change(State.REST if dynamic_ai else State.WANDER)

func _engage() -> void:
	var far := _distance_to(_target.global_position) > data.pounce_distance
	if advanced_ecology and not data.territorial and caution > 0.67 and memory_time > 0.0 and health < max_health * 0.80:
		_flee_from_point(memory_position)
		return
	if dynamic_ai and _ai_is_defensive():
		_change(State.THREATEN)
	elif data.stalks and far:
		_change(State.STALK)
	elif _target is DinosaurCore:
		_change(State.ATTACK)
	else:
		_change(State.THREATEN)

func _think_attack(delta: float) -> void:
	if data.territorial and data.diet == DinosaurData.Diet.HERBIVORE \
			and _target is DinosaurCore \
			and not dynamic_ai \
			and territory_center.distance_to(_target.global_position) > data.territory_radius + 4.0:
		_target = null
		_change(State.WANDER)
		return
	if not _valid(_target):
		var was_prey := _target is DinosaurCore
		perception.reset()
		_calm_time = 0.0 if was_prey else 8.0
		_target = null
		_change(State.WANDER)
		return
	if dynamic_ai and not perception.sees_target:
		# No gira hacia un cuerpo oculto, ni ejecuta una mordida a ciegas.
		_windup = -1.0
		if ai_seen and perception.time_unseen <= data.lost_sight_grace:
			_go_to(perception.last_seen)
		else:
			_start_search(perception.last_seen if ai_seen else global_position)
		return
	if perception.time_unseen > 4.0 and _windup < 0.0:
		_start_search(perception.last_seen)
		return

	# Contra una presa en carrera lanza una dentellada más larga y rápida.
	var is_prey := _target is DinosaurCore and (not dynamic_ai or ai_intent == Utility.Intent.HUNT)
	var style_reach := 0.8 if data.attack_style == DinosaurData.AttackStyle.TAIL_SWING else 0.0
	var reach := bite_range + (0.6 if is_prey else 0.0) + style_reach
	var in_range := _distance_to(_target.global_position) <= reach \
			and absf(_target.global_position.y - global_position.y) < 1.5 \
			and perception.sees_target

	if _windup >= 0.0:
		_windup -= delta
		_face(_target.global_position, delta)
		if _windup < 0.0:
			# Si la presa se apartó a tiempo, el mordisco falla.
			locomotion.start_bite()
			if in_range and _facing(_target.global_position) < 0.8:
				_bite()
			_cooldown = bite_cooldown
		return

	if in_range:
		_has_destination = false
		_face(_target.global_position, delta)
		if _cooldown <= 0.0 and _facing(_target.global_position) < 0.5:
			var attack_windup := bite_windup * (0.72 if is_prey else 1.0)
			if data.attack_style == DinosaurData.AttackStyle.CHARGE:
				attack_windup *= 1.25
			_windup = maxf(0.18, attack_windup)
	elif perception.sees_target:
		_go_to(_target.global_position if dynamic_ai and _ai_is_defensive() else _flank_point())
		# Si no puede acercarse más, lo sigue con la mirada.
		if not _has_destination:
			_face(_target.global_position, delta)
	else:
		_go_to(perception.last_seen)

func _bite() -> void:
	if not _valid(_target):
		return
	var direction := (_target.global_position - global_position).normalized()
	if direction.length_squared() < 0.001:
		direction = -global_basis.z
	if _target is DinosaurCore:
		_target.apply_damage(bite_damage, _target.global_position, direction, self)
		if data.attack_style == DinosaurData.AttackStyle.CHARGE:
			_target.velocity.x += direction.x * 4.2
			_target.velocity.z += direction.z * 4.2
			_target.request_stumble(0.75, direction.dot(_target.global_basis.x))
		elif data.attack_style == DinosaurData.AttackStyle.TAIL_SWING:
			var sweep := direction.rotated(Vector3.UP, 0.35)
			_target.velocity.x += sweep.x * 3.0
			_target.velocity.z += sweep.z * 3.0
	elif _target is PlayerController:
		if _target.survival_enabled:
			_target.take_contact_damage(bite_damage, global_position + Vector3.UP * get_sight_height() * 0.55)
		else:
			_target.take_damage(bite_damage)
		if data.attack_style == DinosaurData.AttackStyle.CHARGE:
			_target.velocity.x += direction.x * 3.5
			_target.velocity.z += direction.z * 3.5


## Las manadas se abren para llegar por los lados.

func _flank_point() -> Vector3:
	var target_pos := _target.global_position
	var distance := _distance_to(target_pos)
	if data.pack.is_empty() or distance < (bite_range + 0.8 if dynamic_ai else 5.0):
		return target_pos
	if advanced_ecology and pack_leader == self:
		ai_role = "Líder"
		return target_pos
	var side := 1.0 if get_index() % 2 == 0 else -1.0
	if dynamic_ai:
		if ai_cooperation < 0.3:
			ai_role = "Individual"
			return target_pos
		# La ecología ya revisa la manada en su cadencia; no repetir
		# un recorrido por todos los dinosaurios por paso físico.
		side = pack_flank_side if advanced_ecology else side
		ai_role = "Flanco I" if side > 0.0 else "Flanco D"
	var from := global_position - target_pos
	from.y = 0.0
	# Reducir progresivamente el flanco cerca de la mordida en vez
	# de converger todos al mismo punto al cruzar un umbral fijo.
	var offset := clampf(distance - bite_range - 0.8, 0.0, 3.0) if dynamic_ai else 3.0
	return target_pos + from.normalized().rotated(Vector3.UP, side * 0.9) * offset

func _think_stalk() -> void:
	if dynamic_ai and not perception.sees_target:
		if ai_seen and perception.time_unseen <= data.lost_sight_grace:
			_go_to(perception.last_seen)
		else:
			_start_search(perception.last_seen if ai_seen else global_position)
		return
	if not _valid(_target):
		_change(State.WANDER)
		return
	if perception.time_unseen > 4.0:
		_start_search(perception.last_seen)
		return
	var seen_by_prey := false
	if _target is PlayerController:
		var camera: Camera3D = _target.camera
		var to_me := (global_position + Vector3.UP - camera.global_position).normalized()
		seen_by_prey = perception.sees_target and (-camera.global_transform.basis.z).dot(to_me) > 0.9
	if _distance_to(_target.global_position) <= data.pounce_distance \
			or _state_time > 10.0 or (seen_by_prey and _state_time > MIN_STATE_TIME):
		_change(State.ATTACK)
		return
	if advanced_ecology and _valid(_target) and pack_leader != self and not data.pack.is_empty():
		# El acompañante toma un punto lateral de la ruta en lugar de seguir al líder.
		var flank := _flank_point()
		# Una ruta lateral se prefiere solo si ofrece cobertura estática real.
		_go_to(_flank_with_cover(flank))
	else:
		_go_to(perception.last_seen)

func _think_search(delta: float) -> void:
	if dynamic_ai and ai_search_elapsed >= data.search_duration * lerpf(0.85, 1.15, ai_persistence):
		_ai_abandon("Búsqueda agotada")
		return
	if perception.is_alerted() and _valid(_target) and (not dynamic_ai or _ai_kind(_target) != Utility.Intent.NONE):
		if dynamic_ai:
			_engage()
		else:
			_change(State.ATTACK)
		return
	_try_smell()
	if not _has_destination:
		_rest_time -= delta
		rotate_y(sin(_state_time * 3.0) * delta * 2.0)
		if _rest_time <= 0.0:
			if _search_points.is_empty():
				if dynamic_ai:
					_ai_abandon("Sin nuevas pistas")
				else:
					_change(State.WANDER)
				return
			_go_to(_search_points.pop_front())
			_rest_time = 1.2
	if not dynamic_ai and _state_time > 20.0:
		_change(State.WANDER)


## Sigue el rastro de sangre más reciente que alcance a oler.

func _try_smell() -> bool:
	if data.smell_range <= 0.0 or not _valid(_player):
		return false
	if dynamic_ai and (not data.hunts_player or hunger < data.hungry_at or ai_recover_time > 0.0 or _ai_ignores(_player)):
		return false
	var drop := _player.get_scent(global_position, data.smell_range, _scent_time)
	if drop.is_empty():
		return false
	_scent_time = drop.time
	if dynamic_ai:
		if state != State.SEARCH:
			_start_search(drop.position)
		ai_reason = "Investiga rastro de sangre"
		ai_clue = drop.position
	elif state != State.SEARCH:
		_change(State.SEARCH)
	_search_points = [drop.position]
	_has_destination = false
	_rest_time = 0.0
	_state_time = 0.0
	return true

