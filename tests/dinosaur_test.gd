extends SceneTree

## Coherencia y movimiento del dinosaurio.
## godot --headless --fixed-fps 60 --path . --script res://tests/dinosaur_test.gd

var failures := 0
var main: Node3D
var player: PlayerController
var dino: Dinosaur
var log_states: Array = []
var _frame := 0


func _initialize() -> void:
	# Solo en la prueba: sincronizar la navegación en el hilo principal para que
	# el resultado no dependa de la carga de la CPU al recargar la escena.
	NavigationServer3D.map_set_use_async_iterations(root.world_3d.navigation_map, false)
	ProjectSettings.set_setting("navigation/world/region_use_async_iterations", false)
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
		_frame += 1


func _state() -> String:
	return Dinosaur.State.keys()[dino.state]


func _setup(dino_pos: Vector3, yaw: float, player_pos: Vector3) -> void:
	if main != null:
		main.free()
	main = (load("res://tests/fixtures/player_physics.tscn") as PackedScene).instantiate()
	player = main.get_node("Player")
	dino = main.get_node("Dinosaur")
	player.position = player_pos
	dino.position = dino_pos
	dino.rotation.y = yaw
	dino.rng.seed = 7
	root.add_child(main)
	log_states.clear()
	_frame = 0
	dino.state_changed.connect(func(a, b): log_states.append([_frame, a, b]))
	await _frames(5)


func _until(state: Dinosaur.State, limit: int) -> bool:
	for i in limit:
		if dino.state == state:
			return true
		await _frames(1)
	return dino.state == state


func _run() -> void:
	const FAR := Vector3(-35, 0, 35)

	# 1. Deambular dos minutos sin nadie cerca.
	await _setup(Vector3(10, 0.05, -22), 0.0, FAR)
	var max_home := 0.0
	var travelled := 0.0
	var max_turn := 0.0
	var side_slip := 0.0
	var fell := false
	var last := dino.global_position
	var last_yaw := dino.rotation.y
	for i in 7200:
		await _frames(1)
		var step := dino.global_position - last
		step.y = 0.0
		travelled += step.length()
		if step.length() > 0.02:
			side_slip = maxf(side_slip, rad_to_deg((-dino.global_transform.basis.z).angle_to(step)))
		max_turn = maxf(max_turn, absf(angle_difference(last_yaw, dino.rotation.y)) * 60.0)
		max_home = maxf(max_home, dino.global_position.distance_to(dino.home))
		fell = fell or dino.global_position.y < -0.2 or dino.global_position.y > 0.5
		last = dino.global_position
		last_yaw = dino.rotation.y
	_check(travelled > 40.0, "deambula (%.0f m en 2 min)" % travelled)
	_check(max_home < 11.0, "no se aleja de su zona (máx. %.1f m)" % max_home)
	_check(not fell, "no se hunde ni flota")
	_check(max_turn <= dino.turn_speed + 0.6, "gira sin saltos (máx. %.1f rad/s)" % max_turn)
	_check(side_slip < 75.0, "camina hacia donde mira (desvío máx. %.0f grados)" % side_slip)
	_check(log_states.is_empty(), "sin estímulos no cambia de estado")

	# 2. Vista: detrás de una pared, fuera de rango y de espaldas.
	await _setup(Vector3(8, 0.05, -14), PI, Vector3(8, 0, -6))
	dino.walk_speed = 0.0
	await _frames(120)
	_check(dino.state == Dinosaur.State.WANDER, "no ve a través de la pared")
	await _setup(Vector3(0, 0.05, -15), PI, Vector3(0, 0, 8))
	dino.walk_speed = 0.0
	await _frames(120)
	_check(dino.state == Dinosaur.State.WANDER, "no ve a 23 m")
	await _setup(Vector3(0, 0.05, -15), 0.0, Vector3(0, 0, -7))
	dino.walk_speed = 0.0
	await _frames(120)
	_check(dino.state == Dinosaur.State.WANDER, "no ve a su espalda")

	# 3. Ver, amenazar, atacar, morder.
	await _setup(Vector3(15, 0.05, 6), PI / 2.0, Vector3(4, 0, 6))
	player.rotation.y = -PI / 2.0
	_check(await _until(Dinosaur.State.THREATEN, 90), "ve al jugador y amenaza primero")
	_check(await _until(Dinosaur.State.ATTACK, 150), "después ataca")
	var hits: Array[int] = []
	var previous := player.health
	var closest := INF
	for i in 600:
		await _frames(1)
		if player.health < previous:
			hits.append(_frame)
		previous = player.health
		closest = minf(closest, dino._distance_to(player.global_position))
	_check(hits.size() >= 3, "alcanza y muerde (%d mordiscos)" % hits.size())
	var spaced := true
	for i in range(1, hits.size()):
		spaced = spaced and hits[i] - hits[i - 1] >= 80
	_check(spaced, "respeta la pausa entre mordiscos")
	_check(closest > 0.9, "no se mete dentro del jugador (%.2f m)" % closest)
	for i in 900:
		await _frames(1)
		if player.respawn_protection > 0.0:
			break
	await _frames(30)
	_check(player.health == 100.0 and dino.state == Dinosaur.State.WANDER,
			"al morir el jugador reaparece y el dinosaurio deja de atacar (%s)" % _state())

	# 4. Oído: investiga, llega y vuelve a deambular.
	await _setup(Vector3(-4, 0.05, -24), 0.0, FAR)
	var noise := Vector3(6, 0, -24)
	dino.hear_noise(noise, 8.0)
	_check(dino.state == Dinosaur.State.WANDER, "no oye fuera del radio del ruido")
	dino.hear_noise(noise, 30.0)
	_check(dino.state == Dinosaur.State.INVESTIGATE, "oye y va a investigar")
	var nearest := INF
	for i in 1000:
		await _frames(1)
		nearest = minf(nearest, dino._distance_to(noise))
		if dino.state == Dinosaur.State.WANDER:
			break
	_check(nearest < 1.2, "llega al ruido (%.1f m)" % nearest)
	_check(dino.state == Dinosaur.State.WANDER, "se rinde y vuelve a deambular")

	# 5. Rodear obstáculos, incluido el centro exacto de la pared.
	for x in [8.0, 6.0, 11.0]:
		await _setup(Vector3(8, 0.05, -15), 0.0, FAR)
		var goal := Vector3(x, 0, -5)
		dino.investigate(goal)
		var reached := false
		for i in 900:
			await _frames(1)
			if dino._distance_to(goal) < 1.2:
				reached = true
				break
		_check(reached, "rodea la pared hasta x=%d (%.1f s)" % [x, _frame / 60.0])

	# 6. Herido: huye, se aleja y se calma.
	await _setup(Vector3(0, 0.05, -20), PI, Vector3(0, 0, -12))
	await _until(Dinosaur.State.ATTACK, 200)
	dino.apply_damage(80.0, dino.global_position, Vector3.FORWARD)
	_check(dino.state == Dinosaur.State.FLEE, "con poca vida huye")
	var start := dino._distance_to(player.global_position)
	await _frames(240)
	_check(dino._distance_to(player.global_position) > start + 6.0,
			"se aleja (%.0f -> %.0f m)" % [start, dino._distance_to(player.global_position)])
	_check(await _until(Dinosaur.State.WANDER, 300), "se calma")
	await _frames(180)
	_check(dino.state != Dinosaur.State.ATTACK, "no vuelve a atacar enseguida")

	# 6b. Arrinconado en una esquina del mapa, no se queda pegado al borde.
	await _setup(Vector3(37, 0.05, -37), 0.0, Vector3(32, 0, -32))
	dino.apply_damage(80.0, dino.global_position, Vector3(1, 0, -1))
	await _frames(300)
	_check(dino._distance_to(player.global_position) > 10.0,
			"sale de la esquina (%.0f m)" % dino._distance_to(player.global_position))

	# 7. Muerte.
	dino.apply_damage(999.0, dino.global_position, Vector3.FORWARD)
	await _frames(60)
	var body_pos := dino.global_position
	dino.hear_noise(body_pos, 50.0)
	dino.apply_damage(10.0, body_pos, Vector3.FORWARD)
	await _frames(120)
	_check(dino.state == Dinosaur.State.DEAD and dino.global_position.distance_to(body_pos) < 0.05,
			"muerto no se mueve ni reacciona")

	# 9. Armas reales contra el dinosaurio.
	await _setup(Vector3(0, 0.05, 0), PI, Vector3(8, 0, 5))
	dino.walk_speed = 0.0
	dino.run_speed = 0.0
	dino.turn_speed = 0.0
	var camera := player.get_node("Head/Camera3D") as Camera3D
	var arm := camera.get_node("ArmRig")
	var rifle := main.get_node("Rifle") as Firearm
	var space := dino.get_world_3d().direct_space_state
	var head := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(0, 1.9, 5), Vector3(0, 1.9, -5)))
	_check(not head.is_empty() and head.collider.has_method("apply_damage"), "la cabeza recibe disparos")
	rifle.global_position = Vector3(0, 1.4, 4)
	rifle.global_rotation = Vector3.ZERO
	rifle.freeze = true
	rifle.use(camera, player)
	# Desde la cámara del jugador el muro de línea de tiro debe estar libre.
	player.global_position = Vector3(0, 0, 5)
	rifle._cooldown = 0.0
	await _frames(2)
	var before := dino.health
	rifle.use(camera, player)
	_check(dino.health == before - 40.0, "un disparo real quita 40 (vida %d)" % dino.health)

	await _setup(Vector3(-30, 0.05, -30), PI, Vector3(8, 0, 5.2))
	dino.walk_speed = 0.0
	dino.run_speed = 0.0
	dino.bite_damage = 0.0
	camera = player.get_node("Head/Camera3D")
	arm = camera.get_node("ArmRig")
	var club := main.get_node("Club") as MeleeWeapon
	club.global_position = camera.global_position - camera.global_transform.basis.z * 1.2
	club.rotation = Vector3(0, PI / 2.0, 0)
	club.gravity_scale = 0.0
	await _frames(2)
	_check(arm.try_grab_object(), "agarrar el garrote frente al dinosaurio")
	club.gravity_scale = 1.0
	await _frames(60)
	dino.global_position = Vector3(8, 0.05, 2.6)
	dino.rotation.y = PI
	dino.turn_speed = 0.0
	await _frames(5)
	arm.use_weapon()
	await _frames(60)
	_check(dino.health == 85.0, "un golpe de garrote cuenta una vez (vida %d)" % dino.health)

	# 10. Lanzar un objeto distrae, también si se relanza en el aire.
	await _setup(Vector3(4, 0.05, -32), PI / 2.0, Vector3(18, 0, -24))
	dino.walk_speed = 0.0
	camera = player.get_node("Head/Camera3D")
	arm = camera.get_node("ArmRig")
	rifle = main.get_node("Rifle")
	for i in 2:
		rifle.global_position = camera.global_position - camera.global_transform.basis.z * 1.3
		rifle.linear_velocity = Vector3.ZERO
		arm.held_body = rifle
		rifle.add_collision_exception_with(player)
		arm.throw_object()
		await _frames(2)
	await _frames(90)
	_check(dino.state == Dinosaur.State.INVESTIGATE, "el ruido del objeto lo distrae (%s)" % _state())

	# 11. Jugador subido a la mesa: no lo pierde de vista ni se traba.
	await _setup(Vector3(9, 0.05, 3.2), PI / 2.0, Vector3(0, 1.0, 3.2))
	player.take_damage(0.0)
	dino.bite_damage = 0.0
	await _frames(600)
	_check(dino.state == Dinosaur.State.ATTACK and dino._facing(player.global_position) < 0.6,
			"jugador en alto: lo sigue encarando (%s, %.1f m)"
			% [_state(), dino._distance_to(player.global_position)])

	# 8. Estrés: cinco minutos con el jugador saltando a sitios aleatorios.
	await _setup(Vector3(10, 0.05, -22), 0.0, FAR)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var stuck_worst := 0
	var stuck := 0
	var bad_value := false
	var anchor := dino.global_position
	var noises: Array[int] = []
	for i in 18000:
		if i % 420 == 0:
			player.global_position = Vector3(rng.randf_range(-18, 18), 0.1, rng.randf_range(-28, 6))
			player.velocity = Vector3.ZERO
		if i % 1100 == 0:
			dino.hear_noise(player.global_position, 60.0)
			noises.append(_frame)
		await _frames(1)
		bad_value = bad_value or not dino.global_position.is_finite() or absf(dino.global_position.y) > 1.0
		if dino._has_destination and dino._windup < 0.0:
			if i % 60 == 0:
				stuck = stuck + 1 if dino.global_position.distance_to(anchor) < 0.3 else 0
				stuck_worst = maxi(stuck_worst, stuck)
				anchor = dino.global_position
		else:
			stuck = 0
	_check(not bad_value, "estrés: posición siempre válida")
	_check(stuck_worst < 4, "estrés: nunca atascado (peor caso %d s)" % stuck_worst)
	var flicker := 0
	for i in range(1, log_states.size()):
		# Parpadeo = volver al estado anterior sin un ruido nuevo que lo explique.
		var new_noise := noises.any(func(f): return absi(log_states[i][0] - f) <= 2)
		var back_and_forth: bool = log_states[i][2] == log_states[i - 1][1]
		if back_and_forth and log_states[i][0] - log_states[i - 1][0] < 30 and not new_noise:
			flicker += 1
	_check(flicker == 0, "estrés: sin parpadeo de estados (%d cambios, %d rápidos)"
			% [log_states.size(), flicker])

	print("Fallos: ", failures)
	quit(1 if failures > 0 else 0)
