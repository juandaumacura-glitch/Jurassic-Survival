extends SceneTree

## Regresión: conservar una referencia no significa que el nodo tenga mundo 3D.
var failures := 0
var lab: SurvivalLab
var player: PlayerController
var arm: PlayerArmInteraction

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func grab(item: RigidBody3D) -> bool:
	item.global_position = player.camera.global_position - player.camera.global_basis.z * 1.5
	item.linear_velocity = Vector3.ZERO
	item.angular_velocity = Vector3.ZERO
	item.sleeping = false
	await frames(2)
	return arm.try_grab_object() and arm.held_body == item

func _run() -> void:
	lab = (load("res://scenes/fase10_survival_lab.tscn") as PackedScene).instantiate() as SurvivalLab
	root.add_child(lab)
	await frames(30)
	player = lab.player
	arm = player.camera.get_node("ArmRig") as PlayerArmInteraction
	var bottle := lab.supply_items[0]
	check(await grab(bottle), "agarre físico antes de salir del árbol")
	arm.release_object()
	check(arm._leaving.has(bottle), "la botella soltada espera separación del jugador")
	lab.remove_child(bottle)
	check(is_instance_valid(bottle) and not bottle.is_inside_tree(), "referencia válida pero fuera del árbol")
	# Fuerza el orden reportado: procesar antes de finalizar queue_free.
	arm._restore_player_collisions()
	check(not arm._leaving.has(bottle), "limpia objeto separado sin consultar transform global")
	check(not bottle.get_collision_exceptions().has(player), "restaura el par de colisión incluso fuera del árbol")
	lab.add_child(bottle)
	bottle.global_position = player.global_position + Vector3(5, 1, 0)
	await frames(3)
	check(not bottle.get_collision_exceptions().has(player), "la colisión sigue restaurada al reinsertar")
	check(await grab(bottle), "puede volver a agarrar el mismo objeto")
	lab.remove_child(bottle)
	arm._physics_process(1.0 / 60.0)
	check(arm.held_body == null and not bottle.get_collision_exceptions().has(player), "mano limpia al retirar directamente objeto sujeto")
	lab.add_child(bottle)
	bottle.global_position = player.global_position + Vector3(5, 1, 0)
	await frames(2)
	var bread := lab.supply_items[1]
	check(await grab(bread), "agarra pan antes de F12")
	# Reinicio mientras sostiene un suministro, sin esperar el fin del frame.
	lab._reset_survival_lab()
	arm._physics_process(1.0 / 60.0)
	check(arm.held_body == null and not arm._leaving.has(bread), "F12 con objeto en mano y limpieza inmediata")
	await frames(5)
	check(not is_instance_valid(bread) and get_nodes_in_group("survival_consumables").size() == 4, "F12 elimina anteriores y repone cuatro")
	# El objeto normal cercano mantiene la excepción hasta separarse de verdad.
	var water := lab.supply_items[0]
	check(await grab(water), "agarre posterior a reinicio")
	arm.release_object()
	water.global_position = player.global_position + Vector3(0, 1, 0.7)
	arm._restore_player_collisions()
	check(arm._leaving.has(water) and water.get_collision_exceptions().has(player), "soltar cerca conserva protección contra empujes")
	water.global_position = player.global_position + Vector3(5, 1, 0)
	arm._restore_player_collisions()
	check(not arm._leaving.has(water) and not water.get_collision_exceptions().has(player), "alejar restaura colisión normal")
	check(await grab(water), "agarra tras restaurar colisión")
	water.queue_free()
	arm._physics_process(1.0 / 60.0)
	check(arm.held_body == null and not arm._leaving.has(water), "objeto en cola de borrado no recibe fuerzas")
	await frames(3)
	check(not is_instance_valid(water), "borrado diferido finaliza sin referencias retenidas")

	# Cuerpo de equipo de prueba: no depende de modelos ni daño.
	var equipment := Weapon.new()
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.18
	collision.shape = sphere
	equipment.add_child(collision)
	lab.add_child(equipment)
	check(await grab(equipment), "agarra equipo físico de prueba")
	lab.remove_child(equipment)
	arm._update_arm_pose(1.0 / 60.0)
	check(not arm.has_held_body(), "postura del brazo ignora equipo retirado")
	arm._physics_process(1.0 / 60.0)
	lab.add_child(equipment)
	check(await grab(equipment), "equipo vuelve a estar disponible")
	check(arm.swap_equipment() and equipment.is_stowed, "equipo guardado en soporte")
	lab.remove_child(equipment)
	arm._update_back_mount()
	check(arm.back_weapon == null and not equipment.is_stowed and not equipment.freeze, "soporte limpia equipo retirado y restaura su física")
	lab.add_child(equipment)
	equipment.global_position = player.global_position + Vector3(5, 1, 0)
	await frames(2)
	check(not arm.drop_back_weapon() and not arm.swap_equipment(), "ranuras vacías se mantienen seguras")

	# Repetir F12 mientras hay objetos soltados o sostenidos.
	for i in 3:
		var item := lab.supply_items[1]
		check(await grab(item), "agarre antes de reinicio repetido %d" % (i + 1))
		if i % 2 == 0:
			arm.release_object()
		var reset_key := InputEventKey.new()
		reset_key.keycode = KEY_F12
		reset_key.pressed = true
		lab._unhandled_key_input(reset_key)
		arm._physics_process(1.0 / 60.0)
		await frames(3)
		check(arm.held_body == null and arm._leaving.is_empty() and get_nodes_in_group("survival_consumables").size() == 4,
			"reinicio %d sin objetos duplicados ni referencias antiguas" % (i + 1))
	lab.queue_free()
	await frames(3)
	print("Fallos ciclo de vida del brazo: ", failures)
	quit(1 if failures else 0)
