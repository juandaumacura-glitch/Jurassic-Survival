extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	print(("OK    " if condition else "FALLO ") + message)
	if not condition:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	var lab := (load("res://tests/fixtures/ecosystem_swimming.tscn") as PackedScene).instantiate() as Fase9Lab
	root.add_child(lab)
	await frames(10)
	var victim := lab.test_dinosaurs[0]
	victim.apply_damage(victim.max_health + 1.0, victim.global_position, Vector3.FORWARD)
	check(victim.state == Dinosaur.State.DEAD and victim.is_in_group("food"), "la muerte crea un cadáver comestible")
	lab._reset_test_species()
	var revived := lab.test_dinosaurs[0]
	check(revived.state == Dinosaur.State.WANDER and revived.is_targetable(), "F12 revive realmente un dinosaurio muerto")
	check(revived.collision_layer == 1 and revived.get_node("Hitbox").collision_layer == 2 and revived.is_in_group("listeners") and not revived.is_in_group("food"), "F12 restaura las colisiones y grupos")
	check(revived.balance == Dinosaur.Balance.STABLE and is_equal_approx(revived.health, revived.max_health), "F12 restaura equilibrio y salud")
	for i in 2:
		lab._reset_test_species()
		await frames(3)
	check(lab.test_dinosaurs.size() == 10 and get_nodes_in_group("dinosaurs").size() == 10, "varios reinicios no duplican la población")
	var debug_dino := lab.test_dinosaurs[0]
	debug_dino.set_debug(true)
	await frames(3)
	var first_mesh: Mesh = debug_dino._debug_geometry.mesh
	await frames(3)
	check(first_mesh == debug_dino._debug_geometry.mesh, "F3 reutiliza la misma malla de depuración")
	lab._reset_test_species()
	await frames(3)
	check(is_instance_valid(lab.test_dinosaurs[0]._debug_geometry), "F12 conserva F3 activado")
	call_group("dinosaurs", "set_debug", false)
	var player := lab.player
	player.global_position = Vector3(0, -1.0, -18)
	player.velocity = Vector3.ZERO
	await frames(15)
	check(player.is_swimming, "entrada real en el Area3D del tanque")
	player.set_movement_enabled(false)
	Input.action_press("jump")
	await frames(120)
	Input.action_release("jump")
	check(player.global_position.y < -0.45 and player.is_swimming, "bloquear el movimiento también bloquea el ascenso por entrada manual")
	player.set_movement_enabled(true)
	player.global_position = Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	await frames(15)
	check(not player.is_swimming, "salida real del Area3D del tanque")
	player.global_position = Vector3(60, -30, 0)
	player.velocity = Vector3.ZERO
	await frames(20)
	check(player.global_position.y > -5.0 and player.global_position.is_finite(), "el jugador se recupera al caer fuera del laboratorio")
	lab.queue_free()
	await process_frame
	print("Fallos de auditoría: ", failures)
	quit(1 if failures else 0)
