extends SceneTree

const WATER: ConsumableData = preload("res://resources/consumables/water.tres")
const BREAD: ConsumableData = preload("res://resources/consumables/bread.tres")
const TUNA: ConsumableData = preload("res://resources/consumables/tuna.tres")
const BANDAGE: ConsumableData = preload("res://resources/consumables/bandage.tres")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func grab(item: PhysicalConsumable, player: PlayerController, arm: PlayerArmInteraction) -> bool:
	item.global_position = player.camera.global_position - player.camera.global_basis.z * 1.5
	item.linear_velocity = Vector3.ZERO
	item.angular_velocity = Vector3.ZERO
	item.sleeping = false
	await frames(2)
	return arm.try_grab_object() and arm.held_body == item

func _run() -> void:
	var lab := (load("res://scenes/fase10_survival_lab.tscn") as PackedScene).instantiate() as SurvivalLab
	root.add_child(lab)
	await frames(30)
	var player := lab.player
	var arm := player.camera.get_node("ArmRig") as PlayerArmInteraction
	var dino := lab.test_dinosaurs[0]
	# Aísla las interacciones físicas de decisiones aleatorias de la IA.
	dino.set_physics_process(false)
	dino.global_position = Vector3(12, 0.08, 12)
	player.respawn_protection = 0.0
	player.take_damage(20.0, &"left_leg")
	player.take_damage(5.0, &"right_leg")
	player.take_damage(3.0, &"arm")
	check(player.vitals.left_leg > 0.0 and player.vitals.right_leg > 0.0 and player.vitals.arm_injury > 0.0 and player.survival_speed_factor() < 1.0, "lesión real en ambas piernas y brazo reduce marcha")
	check(player.apply_consumable(BANDAGE) and not player.is_bleeding(), "vendaje corta hemorragia sin recuperar por sí solo la movilidad")
	var injury_before := player.vitals.left_leg
	check(player.apply_consumable(BREAD) and player.health < 100.0 and player.vitals.left_leg > 0.0 and player.vitals.left_leg < injury_before, "pan reduce lesión de forma parcial")
	player.apply_consumable(TUNA)
	for i in 3:
		player.apply_consumable(WATER)
	check(player.health == 100.0 and player.vitals.left_leg == 0.0 and player.vitals.right_leg == 0.0 and player.vitals.arm_injury == 0.0 and is_equal_approx(player.survival_speed_factor(), 1.0),
		"vida 100 restaura lesiones y marcha normal (no solo barra)")
	print("Recuperación: salud=", player.health, " izquierda=", player.vitals.left_leg, " derecha=", player.vitals.right_leg, " brazo=", player.vitals.arm_injury, " factor=", player.survival_speed_factor())

	# Paso terrestre y cámara reales, no solo los valores de supervivencia.
	player.global_position = Vector3(0, 0.08, 7)
	player.velocity = Vector3.ZERO
	await frames(10)
	Input.action_press("move_forward")
	await frames(45)
	Input.action_release("move_forward")
	check(Vector2(player.velocity.x, player.velocity.z).length() > player.walk_speed * 0.95 and absf(player.camera.rotation.z) < 0.002,
		"camina a velocidad normal sin balanceo lateral de cojera")
	await frames(30)
	var hud := player.get_node("HUD")
	player.health = 99.7
	Input.action_press("inspect_health")
	hud._survival_elapsed = 0.0
	hud._update_survival_indicator(0.16)
	check(hud._survival_text.text.begins_with("Pulso 99%"), "HUD no anuncia 100 cuando falta vida")
	player.health = 99.98
	hud._survival_indicator.set_health(player.health)
	hud._survival_indicator.set_health(100.0)
	check(hud._survival_indicator.value == 100.0, "el anillo de pulso alcanza exactamente 100")
	player.vitals.left_leg = 0.2
	player.vitals.recovery_delay = 0.0
	await frames(45)
	check(player.health == 100.0 and player.vitals.left_leg == 0.0, "curación natural de vida completa también elimina lesión")
	hud._survival_elapsed = 0.0
	hud._update_survival_indicator(0.16)
	check(hud._survival_text.text.begins_with("Pulso 100%") and hud._survival_indicator.value == 100.0, "HUD solo muestra 100 después de recuperación real")
	Input.action_release("inspect_health")
	player.global_position = Vector3(0, 0.08, 3)
	player.velocity = Vector3.ZERO
	await frames(5)

	# Acercamiento controlado: la cápsula de movimiento no debe tratar la
	# comida sostenida como un obstáculo/plataforma física, aunque siga siendo rígida.
	for index in lab.supply_items.size():
		var item := lab.supply_items[index]
		dino.global_position = Vector3(12, 0.08, 12)
		dino.velocity = Vector3.ZERO
		check(await grab(item, player, arm), "%s: agarre real" % item.data.display_name)
		await frames(12)
		check(item.get_collision_exceptions().has(dino) and dino.get_collision_exceptions().has(item),
			"%s: excepción física en ambos sentidos" % item.data.display_name)
		var origin := item.global_position
		dino.global_position = Vector3(origin.x, 0.02, origin.z - 1.0)
		var collision := KinematicCollision3D.new()
		var blocked := dino.test_move(dino.global_transform, Vector3(0, 0, 0.8), collision)
		check(not blocked or collision.get_collider() != item, "%s no bloquea cápsula del dinosaurio mientras se sostiene" % item.data.display_name)
		# Reproduce el orden de contacto superior con movimiento de la mano.
		dino.global_position = origin + Vector3(0, 0.18, 0)
		dino.velocity = Vector3(0, -0.3, 0)
		var max_height := dino.global_position.y
		var start := dino.global_position
		var max_step := 0.0
		var max_speed := 0.0
		for frame in 90:
			var prev := dino.global_position
			dino.velocity.y -= dino.gravity / 60.0
			dino.move_and_slide()
			dino._push_objects()
			max_height = maxf(max_height, dino.global_position.y)
			max_step = maxf(max_step, prev.distance_to(dino.global_position))
			max_speed = maxf(max_speed, dino.get_real_velocity().length())
			if frame == 9:
				player.rotate_y(0.9)
			await physics_frame
		print(item.data.display_name, ": altura ", max_height, " paso ", max_step, " velocidad ", max_speed, " desplazamiento ", start.distance_to(dino.global_position))
		check(max_height < start.y + 0.25 and max_step < 0.45 and max_speed < 18.0, "%s contacto superior sin catapulta" % item.data.display_name)
		# La IA debe poder atacar de verdad: no desactivar al dinosaurio
		# ni convertir el suministro en un escudo contra mordidas.
		player.rotation.y = 0.0
		player.health = 100.0
		player._bleed_time = 0.0
		player.respawn_protection = 0.0
		player.vitals.reset()
		dino.global_position = player.global_position + Vector3(-0.35, 0.02, -1.9)
		var facing := player.global_position - dino.global_position
		dino.rotation.y = atan2(-facing.x, -facing.z)
		dino.velocity = Vector3.ZERO
		dino.data.hunts_player = true
		dino._target = player
		dino._change(Dinosaur.State.ATTACK)
		dino._windup = -1.0
		dino._cooldown = 0.0
		dino._has_destination = false
		dino.balance = Dinosaur.Balance.STABLE
		dino.balance_cooldown = 3.0
		dino._was_grounded = true
		dino.set_physics_process(true)
		var bite_start := dino.global_position
		var max_bite_distance := 0.0
		var max_bite_height := 0.0
		for frame in 70:
			await physics_frame
			max_bite_distance = maxf(max_bite_distance, dino.global_position.distance_to(bite_start))
			max_bite_height = maxf(max_bite_height, dino.global_position.y)
		check(player.health < 100.0 and player.is_bleeding(), "%s: ataque real de IA mantiene daño" % item.data.display_name)
		check(max_bite_distance < 3.5 and max_bite_height < 0.5 and arm.held_body == item,
			"%s: mordida sin desplazamiento explosivo ni caída del objeto" % item.data.display_name)
		dino.set_physics_process(false)
		dino.global_position = item.global_position - Vector3.UP * 0.9
		arm.release_object()
		check(item.get_collision_exceptions().has(dino) and dino.get_collision_exceptions().has(item), "%s: no restaura colisión estando superpuesto" % item.data.display_name)
		item.global_position = Vector3(6 + float(index) * 3.0, 1.0, 7)
		item.linear_velocity = Vector3.ZERO
		dino.global_position = Vector3(-12, 0.08, 12)
		await frames(5)
		check(not item.get_collision_exceptions().has(dino) and not dino.get_collision_exceptions().has(item), "%s: al separarse restaura ambas colisiones" % item.data.display_name)
		# La prueba de desplazamiento vuelve a detectar el objeto suelto.
		dino.global_position = Vector3(item.global_position.x, 0.02, item.global_position.z - 1.0)
		var dropped_collision := KinematicCollision3D.new()
		var detected := dino.test_move(dino.global_transform, Vector3(0, 0, 0.8), dropped_collision)
		check(detected and dropped_collision.get_collider() == item, "%s suelto vuelve a ser obstáculo físico normal" % item.data.display_name)
		dino.global_position = Vector3(-12, 0.08, 12)

	# Reemplazar solo al animal mientras el suministro está sujeto.
	var water := lab.supply_items[0]
	check(await grab(water, player, arm), "recoger suministro para reiniciar dinosaurio")
	lab._reset_test_species()
	await frames(5)
	var replacement := lab.test_dinosaurs[0]
	check(arm.held_body == water and water.get_collision_exceptions().has(replacement) and replacement.get_collision_exceptions().has(water),
		"nuevo dinosaurio recibe protección sin retener el eliminado")
	lab._reset_survival_lab()
	await frames(5)
	check(arm.held_body == null and get_nodes_in_group("survival_consumables").size() == 4 and get_nodes_in_group("dinosaurs").size() == 1,
		"F12 con protección activa elimina nodos y repone sin duplicados")
	lab.queue_free()
	await frames(4)
	print("Fallos recuperación/contactos: ", failures)
	quit(1 if failures else 0)
