extends "res://scripts/creatures/dinosaur_core.gd"

## Movimiento, navegación y equilibrio.

var _destination := Vector3.ZERO
var _path_index := 0
var _repath_time := 0.0
var _cooldown := 0.0
var _flee_from := Vector3.ZERO
var _stuck_origin := Vector3.ZERO
var _detour_side := 1.0
var _impact_speed := 0.0
var _last_vertical := 0.0
var _was_grounded := false
var _turned_this_tick := false
var nav_failures := 0
var nav_progress_time := 0.0
var nav_probe_left := 0.0
var nav_best_remaining := INF
var nav_progress_goal := Vector3.ZERO
var _nav_goal_input := Vector3.ZERO
var _nav_goal_projection := Vector3.ZERO
var _nav_goal_map := RID()
var _nav_goal_iteration := -1

func _reset_navigation() -> void:
	_has_destination = false
	_path.clear()
	_path_index = 0
	_repath_time = 0.0
	_stuck_time = 0.0
	_stuck_origin = global_position
	_detour_time = 0.0
	_nav_goal_iteration = -1
	_reset_route_progress()

func _reset_route_progress() -> void:
	nav_failures = 0
	nav_progress_time = 0.0
	nav_probe_left = 0.0
	nav_best_remaining = INF
	nav_progress_goal = _destination

## No perseguir indefinidamente una posición alta sin superficie
## navegable. Las pendientes/puentes conectados conservan su ruta.
func _can_approach_elevation(candidate: Node3D) -> bool:
	if not _valid(candidate):
		return false
	if absf(candidate.global_position.y - global_position.y) <= 2.0:
		return true
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return true
	var projected := NavigationServer3D.map_get_closest_point(map, candidate.global_position)
	return absf(projected.y - candidate.global_position.y) <= 1.8

func _go_to(point: Vector3) -> void:
	var map := get_world_3d().navigation_map
	var iteration := NavigationServer3D.map_get_iteration_id(map)
	if iteration == 0:
		return
	var reachable: Vector3
	if dynamic_ai and _nav_goal_map == map and _nav_goal_iteration == iteration and _nav_goal_input.distance_squared_to(point) < 0.25:
		reachable = _nav_goal_projection
	else:
		reachable = NavigationServer3D.map_get_closest_point(map, point)
		_nav_goal_input = point
		_nav_goal_projection = reachable
		_nav_goal_map = map
		_nav_goal_iteration = iteration
	if _has_destination and reachable.distance_to(_destination) < 0.75:
		return
	var was_moving := _has_destination
	_destination = reachable
	_has_destination = true
	if not dynamic_ai:
		_repath_time = 0.0
	elif not was_moving and _path.is_empty() and nav_failures == 0:
		_repath_time = 0.0
	# En IA dinámica una presa móvil modifica la meta sin forzar
	# una consulta al servidor de navegación cada paso físico.

func _pick_wander_point() -> void:
	var angle := rng.randf() * TAU
	var radius := rng.randf_range(3.0, wander_radius)
	_go_to(home + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius))
	_rest_time = rng.randf_range(1.5, 4.0)

func _pick_flee_point() -> void:
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return
	var away := global_position - _flee_from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	var best := global_position
	var best_score := -INF
	for degrees in [0, 40, -40, 80, -80, 130, -130]:
		var candidate := NavigationServer3D.map_get_closest_point(map,
				global_position + away.rotated(Vector3.UP, deg_to_rad(degrees)) * 12.0)
		var score := candidate.distance_to(_flee_from) - absf(degrees) * 0.02
		if candidate.distance_to(global_position) > 2.0 and score > best_score:
			best = candidate
			best_score = score
	_go_to(best)

func _move(delta: float) -> void:
	var desired := Vector3.ZERO
	_repath_time -= delta
	if _has_destination and _windup < 0.0:
		var updated_path := false
		if _repath_time <= 0.0:
			updated_path = true
			_repath_time = 0.5
			_path = NavigationServer3D.map_get_path(
					get_world_3d().navigation_map, global_position, _destination, true)
			_path_index = 0
			# El servidor puede devolver una ruta parcial válida. Si ni
			# su extremo permite el contacto y la meta es el blanco real,
			# no recorrerla tres veces solo para descubrir el mismo corte.
			if dynamic_ai and _partial_target_route():
				_path.clear()
		while _path_index < _path.size() and _distance_to(_path[_path_index]) < 0.6:
			_path_index += 1
		if _distance_to(_destination) < 0.8:
			_has_destination = false
			if dynamic_ai:
				# La meta completada termina su historial, pero conserva el
				# intervalo y la caché de rutas para no recalcular cada frame.
				_reset_route_progress()
		elif _path_index >= _path.size():
			# Ruta parcial o vacía: solo contabiliza cuando se ha solicitado
			# otra ruta, no cuando espera el siguiente intervalo.
			if dynamic_ai and updated_path:
				nav_failures += 1
			_has_destination = false
		else:
			var to_point := _path[_path_index] - global_position
			to_point.y = 0.0
			desired = to_point.normalized()

	var speed := run_speed if state in [State.ATTACK, State.FLEE] else walk_speed
	if state == State.SEARCH:
		speed = lerpf(walk_speed, run_speed, 0.4)
	# Herido corre menos.
	speed *= lerpf(0.7, 1.0, health / max_health)
	speed *= injury_speed_factor()
	if advanced_ecology:
		speed *= lerpf(0.70, 1.0, clampf(stamina / 28.0, 0.0, 1.0))
	# Evita deslizar en giros cerrados a máxima velocidad.
	if weighted_turns:
		speed *= lerpf(1.0, 0.76, clampf(absf(yaw_velocity) / maxf(turn_speed, 0.01), 0.0, 1.0))
	var forward_speed := 0.0
	if desired != Vector3.ZERO:
		if _detour_time > 0.0:
			_detour_time -= delta
			desired = desired.rotated(Vector3.UP, _detour_side * PI / 2.0)
		_face(global_position + desired, delta)
		# Primero gira; avanza más cuanto mejor orientado está.
		var error := _facing(global_position + desired)
		forward_speed = speed * clampf(1.0 - error / 1.2, 0.0, 1.0)

	var forward := -global_transform.basis.z
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(forward * forward_speed, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	_impact_speed = Vector2(velocity.x, velocity.z).length()
	_last_vertical = velocity.y
	move_and_slide()
	_check_balance_impact()
	_push_objects()
	_check_stuck(delta, desired != Vector3.ZERO and (not dynamic_ai or speed > 0.1))
	if dynamic_ai and desired != Vector3.ZERO and speed > 0.1:
		_check_navigation_progress(delta)

func _partial_target_route() -> bool:
	if state not in [State.ATTACK, State.STALK] or _path.is_empty() or not perception.sees_target or not _valid(_target):
		return false
	var target_point := _target.global_position
	# No penalizar un punto lateral de cobertura/manada con esta regla.
	if _destination.distance_squared_to(target_point) > 2.25:
		return false
	var endpoint := _path[-1]
	var reach := bite_range + (0.8 if data.attack_style == DinosaurData.AttackStyle.TAIL_SWING else 0.6)
	return endpoint.distance_to(_destination) > 1.0 \
		and (endpoint.distance_to(target_point) > reach + 0.35 or absf(endpoint.y - target_point.y) > 1.8)

func _check_stuck(delta: float, wants_to_move: bool) -> void:
	if not wants_to_move:
		_stuck_time = 0.0
		_stuck_origin = global_position
		return
	_stuck_time += delta
	if _stuck_time < 1.5:
		return
	if _distance_to(_stuck_origin) < 0.4:
		if dynamic_ai:
			nav_failures += 1
		# Atascado: rodea por un lado, alternando, o elige otro destino.
		_detour_side = -_detour_side
		_detour_time = 0.7
		_repath_time = 0.0
		if state == State.WANDER and not dynamic_ai:
			_has_destination = false
	elif dynamic_ai:
		# Progreso real: no penalizar una ruta que consiguió rodear el obstáculo.
		nav_failures = 0
	_stuck_time = 0.0
	_stuck_origin = global_position

## La distancia restante de la ruta detecta oscilaciones aunque
## el cuerpo se mueva lateralmente. Consultar solo dos veces por segundo.
func _check_navigation_progress(delta: float) -> void:
	nav_progress_time += delta
	nav_probe_left -= delta
	if nav_probe_left > 0.0:
		return
	nav_probe_left = 0.5
	var remaining := _distance_to(_destination)
	if _path_index < _path.size():
		remaining = _distance_to(_path[_path_index])
		for i in range(_path_index + 1, _path.size()):
			remaining += _path[i - 1].distance_to(_path[i])
	if nav_best_remaining == INF or nav_progress_goal.distance_to(_destination) > 4.0:
		nav_progress_goal = _destination
		nav_best_remaining = remaining
		nav_progress_time = 0.0
	elif remaining < nav_best_remaining - 0.65:
		nav_best_remaining = remaining
		nav_progress_time = 0.0
	elif nav_progress_time >= 6.0:
		nav_failures = maxi(nav_failures, 3)

func _push_objects() -> void:
	for i in get_slide_collision_count():
		var other := get_slide_collision(i).get_collider() as RigidBody3D
		if other != null:
			other.apply_central_impulse(-get_slide_collision(i).get_normal() * 0.8)

func _face(point: Vector3, delta: float) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() < 0.05:
		return
	var wanted := atan2(-to.x, -to.z)
	if turn_speed <= 0.0:
		yaw_velocity = 0.0
		return
	if not weighted_turns:
		rotation.y = rotate_toward(rotation.y, wanted, turn_speed * delta)
		return
	if _turned_this_tick:
		return
	_turned_this_tick = true
	var error := angle_difference(rotation.y, wanted)
	var speed_ratio := clampf(Vector2(velocity.x, velocity.z).length() / maxf(run_speed, 0.1), 0.0, 1.0)
	var limit := turn_speed * lerpf(1.0, 0.78, speed_ratio)
	var wanted_rate := clampf(error * 9.0, -limit, limit)
	yaw_velocity = move_toward(yaw_velocity, wanted_rate, maxf(turn_speed, 0.1) * 12.0 * delta)
	var step := yaw_velocity * delta
	if signf(step) == signf(error) and absf(step) > absf(error):
		step = error
		yaw_velocity = 0.0
	rotation.y += step


## Ángulo en radianes entre el frente y el punto.

func _animate(delta: float) -> void:
	if not _turned_this_tick:
		yaw_velocity = move_toward(yaw_velocity, 0.0, 20.0 * delta)
	var fall := 1.0 if balance == Balance.FALL else 0.0
	if balance == Balance.GET_UP:
		fall = clampf(balance_time / 0.90, 0.0, 1.0)
	var stumble := clampf(balance_time / 0.75, 0.0, 1.0) if balance == Balance.STUMBLE else 0.0
	locomotion.tick(delta, fall, stumble, fall_side)


# --- Equilibrio: capa física independiente de la decisión de IA --------------

func _request_stumble_impl(severity: float = 0.7, side: float = 1.0) -> bool:
	if not balance_enabled or state == State.DEAD or balance != Balance.STABLE or balance_cooldown > 0.0:
		return false
	fall_side = -1.0 if side < 0.0 else 1.0
	balance = Balance.FALL if severity >= 1.0 else Balance.STUMBLE
	balance_time = 1.05 if balance == Balance.FALL else 0.65
	_windup = -1.0
	_cooldown = maxf(_cooldown, 0.65)
	return true

func _check_balance_impact() -> void:
	if balance_enabled and balance == Balance.STABLE and balance_cooldown <= 0.0:
		if not _was_grounded and is_on_floor() and _last_vertical < -5.8:
			request_stumble(1.1 if _last_vertical < -9.0 else 0.7)
		elif _impact_speed > 3.7 and is_on_floor():
			for i in get_slide_collision_count():
				var collision := get_slide_collision(i)
				var normal := collision.get_normal()
				if collision.get_collider() is StaticBody3D and absf(normal.y) < 0.32:
					var blocked := -(-global_basis.z).dot(normal)
					if blocked > 0.75:
						request_stumble(1.1 if _impact_speed > 5.5 else 0.65, normal.dot(global_basis.x))
						break
	_was_grounded = is_on_floor()

func _update_balance(delta: float) -> void:
	balance_time -= delta
	# Conserva inercia inicial, pero no vuelve a morder hasta recuperar el apoyo.
	var drag := 9.0 if balance == Balance.STUMBLE else 18.0
	velocity.x = move_toward(velocity.x, 0.0, drag * delta)
	velocity.z = move_toward(velocity.z, 0.0, drag * delta)
	move_and_slide()
	_was_grounded = is_on_floor()
	if balance_time <= 0.0:
		if balance == Balance.FALL:
			balance = Balance.GET_UP
			balance_time = 0.90
		else:
			balance = Balance.STABLE
			balance_cooldown = 3.0
			_repath_time = 0.0
			_stuck_time = 0.0


# --- Ecología ampliada (activada en la escena Fase 7) --------------------------

func investigate(point: Vector3) -> void:
	if state == State.DEAD or state == State.FLEE:
		return
	_change(State.INVESTIGATE)
	_go_to(point)
