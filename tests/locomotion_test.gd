extends SceneTree

var failures := 0
var main: Node3D
var dino: Dinosaur
var player: PlayerController

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func until(condition: Callable, n: int) -> bool:
	for i in n:
		if condition.call():
			return true
		await physics_frame
	return condition.call()

func setup() -> void:
	if main != null:
		main.free()
	main = (load("res://tests/fixtures/ecology_equipment.tscn") as PackedScene).instantiate()
	for id in ["Raptor1", "Raptor2", "Herbivoro", "PracticeRaptor"]:
		main.get_node(id).free()
	dino = main.get_node("Dinosaur")
	player = main.get_node("Player")
	player.position = Vector3(34, 0.05, 34)
	dino.position = Vector3(-5, 0.05, 15)
	dino.rng.seed = 8
	root.add_child(main)
	await frames(8)

func _run() -> void:
	await setup()
	var rig := dino.locomotion as DinosaurLocomotion
	check(rig.feet.size() == 2 and rig.tail.size() == 3 and rig.jaw != null, "rig articulado creado")
	var previous := rig.feet[0].point
	await frames(10)
	check(rig.feet[0].grounded and absf(rig.feet[0].point.y - rig.SOLE) < 0.025, "pie apoyado a la altura del suelo")
	check(previous.distance_to(rig.feet[0].point) < 0.01, "pie quieto en coordenadas mundiales")
	dino.investigate(Vector3(-5, 0, 1))
	var planted_frames := 0
	var sliding := false
	var finite := true
	var old_yaw := dino.rotation.y
	var max_turn := 0.0
	for i in 480:
		var before: Array[Vector3] = [rig.feet[0].point, rig.feet[1].point]
		var facing_before: Array[Vector3] = [rig.feet[0].facing, rig.feet[1].facing]
		var settled: Array[bool] = [rig.feet[0].grounded, rig.feet[1].grounded]
		await frames(1)
		for j in 2:
			var f := rig.feet[j]
			if settled[j] and f.grounded:
				planted_frames += 1
				sliding = sliding or before[j].distance_to(f.point) > 0.015 or facing_before[j].distance_to(f.facing) > 0.015
			finite = finite and f.shoe.global_transform.is_finite()
		max_turn = maxf(max_turn, absf(angle_difference(old_yaw, dino.rotation.y)) * 60.0)
		old_yaw = dino.rotation.y
	check(rig.step_count >= 8 and planted_frames > 100, "camina alternando apoyos (%d pasos)" % rig.step_count)
	check(not sliding and finite, "apoyos sin deslizamiento mientras están plantados")
	check(max_turn <= dino.turn_speed + 0.25, "giro limitado y continuo (%.2f rad/s)" % max_turn)
	# Rayos sobre la pendiente existente: altura y normal no iguales a suelo plano.
	var low := rig.sample_floor(Vector3(-17, 0.3, 2.0))
	var high := rig.sample_floor(Vector3(-17, 0.7, -2.0))
	check(not low.is_empty() and not high.is_empty() and high.point.y > low.point.y + 0.30, "detecta pendiente y alturas distintas")
	check(not high.is_empty() and high.normal.y < 0.999 and high.normal.y > 0.9, "normal de pendiente válida")
	# En el área de ensayo, comprobar que los pies usan esa elevación.
	dino.global_position = Vector3(-17, 0.65, -1.5)
	dino.velocity = Vector3.ZERO
	dino.walk_speed = 0.0
	dino.run_speed = 0.0
	dino._change(Dinosaur.State.WANDER)
	await frames(45)
	check(rig.feet[0].grounded and rig.feet[1].grounded and rig.feet[0].point.y > 0.30,
		"los dos pies se ajustan al suelo elevado")
	# Giro sintético, la cola responde con retardo en sus tres secciones.
	dino.set_physics_process(false)
	for i in 24:
		dino.rotation.y += 0.04
		rig.tick(1.0 / 60.0, 0, 0, 1)
	check(absf(rig.tail[0].rotation.y) > 0.12 and absf(rig.tail[2].rotation.y) > 0.12, "cola segmentada compensa el giro")
	# Mordida: apertura anticipada y cierre; comprobación visual del evento.
	dino._windup = 0.4
	for i in 18:
		rig.tick(1.0 / 60.0, 0, 0, 1)
	check(rig.jaw.rotation.x < -0.60, "mandíbula abierta antes del impacto")
	dino._windup = -1.0
	rig.start_bite()
	for i in 9:
		rig.tick(1.0 / 60.0, 0, 0, 1)
	check(absf(rig.jaw.rotation.x) < 0.30, "cierre de mordida")
	dino.set_physics_process(true)
	check(dino.request_stumble(0.65), "tropiezo solicitado")
	await frames(12)
	check(dino.balance == Dinosaur.Balance.STUMBLE and dino._windup < 0.0, "no muerde mientras tropieza")
	check(await until(func(): return dino.balance == Dinosaur.Balance.STABLE, 100), "recupera equilibrio")
	await frames(190)
	check(dino.request_stumble(1.2), "caída solicitada")
	await frames(40)
	check(dino.balance == Dinosaur.Balance.FALL and rig.fall_amount > 0.75 and absf(dino.model.rotation.z) > 0.70, "caída con inclinación visible")
	check(await until(func(): return dino.balance == Dinosaur.Balance.GET_UP, 90), "transición a levantarse")
	check(await until(func(): return dino.balance == Dinosaur.Balance.STABLE, 100), "vuelve a caminar tras levantarse")
	await frames(190)
	dino.global_position = Vector3(-6, 3.7, 10)
	dino.velocity = Vector3.ZERO
	check(await until(func(): return dino.balance != Dinosaur.Balance.STABLE, 120), "una caída desde altura activa pérdida de equilibrio")
	dino.set_debug(true)
	await frames(4)
	check(is_instance_valid(dino._debug_geometry) and dino._debug_geometry.mesh != null, "F3 muestra geometría de depuración")
	dino.apply_damage(999.0, dino.global_position, Vector3.FORWARD)
	await frames(90)
	check(dino.state == Dinosaur.State.DEAD and rig.fall_amount > 0.95, "muerte con caída procedural")
	check(dino.model.global_transform.is_finite(), "pose final finita")
	var lab := main.get_node("Lab")
	lab.clock = 0.75
	lab._update_cycle(0.0)
	check(dino.perception.visibility_factor < 0.8, "noche reduce la visibilidad")
	print("Fallos: ", failures)
	quit(1 if failures > 0 else 0)
