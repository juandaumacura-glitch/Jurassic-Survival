extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _run() -> void:
	var main := (load("res://tests/fixtures/ecology_equipment.tscn") as PackedScene).instantiate()
	var a: Dinosaur = main.get_node("Raptor1")
	var b: Dinosaur = main.get_node("Raptor2")
	var c: Dinosaur = main.get_node("PracticeRaptor")
	var player: PlayerController = main.get_node("Player")
	player.position = Vector3(37, 0.1, 37)
	root.add_child(main)
	await frames(10)
	check(a.advanced_ecology and b.advanced_ecology, "ecología activa en la escena jugable")
	check(a.pack_leader == a and b.pack_leader == a and c.pack_leader == a, "manada elige líder")
	check(not is_equal_approx(a.caution, b.caution), "personalidad individual estable según nombre")
	a.apply_damage(25, a.global_position, Vector3.FORWARD, player)
	await frames(2)
	check(a.memory_time > 40.0 and a.memory_position.distance_to(player.global_position) < 1.0, "memoria de encuentro peligroso")
	check(b.pack_leader == b and a.pack_leader == b, "liderazgo pasa a compañero más sano")
	# Prueba de fatiga controlada, independiente de las decisiones de navegación.
	b.set_physics_process(false)
	b.stamina = 100.0
	b.velocity = Vector3(0, 0, b.run_speed)
	for i in 300:
		b._update_ecology(1.0 / 60.0)
	check(b.stamina < 61.0 and b.stamina > 59.0, "correr consume resistencia")
	b.velocity = Vector3.ZERO
	for i in 240:
		b._update_ecology(1.0 / 60.0)
	check(b.stamina >= 99.0, "al parar recupera resistencia")
	b.set_physics_process(true)
	a.apply_damage(999.0, a.global_position, Vector3.FORWARD)
	await frames(15)
	check(b.pack_leader != a and c.pack_leader != a, "líder muerto no sigue dirigiendo")
	var bad := false
	for i in 5400:
		if i % 450 == 0:
			player.global_position = Vector3(-24 + float(i % 37), 0.1, -14 + float(i % 19))
			player.velocity = Vector3.ZERO
		await physics_frame
		for dino: Dinosaur in get_nodes_in_group("dinosaurs"):
			bad = bad or not dino.global_transform.is_finite() or not dino.model.global_transform.is_finite()
	check(not bad, "90 segundos simulados en la escena Fase 7: posiciones y poses válidas")
	print("Fallos: ", failures)
	quit(1 if failures > 0 else 0)
