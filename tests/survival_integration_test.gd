extends SceneTree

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
	if is_instance_valid(arm.held_body):
		var previous := arm.held_body
		arm.release_object()
		previous.global_position = player.global_position + Vector3(4, 1, 0)
		previous.linear_velocity = Vector3.ZERO
	item.global_position = player.camera.global_position - player.camera.global_basis.z * 1.5
	item.linear_velocity = Vector3.ZERO
	item.angular_velocity = Vector3.ZERO
	item.sleeping = false
	await frames(2)
	return arm.try_grab_object()

func _run() -> void:
	var lab := (load("res://scenes/fase10_survival_lab.tscn") as PackedScene).instantiate() as SurvivalLab
	root.add_child(lab)
	await frames(30)
	var player := lab.player
	var arm := player.camera.get_node("ArmRig") as PlayerArmInteraction
	check(player.survival_enabled and lab.supply_items.size() == 4 and lab.test_dinosaurs.size() == 1, "laboratorio con tres alimentos/bebidas y vendaje, un raptor")
	var hud := player.get_node("HUD")
	check(not hud._survival_indicator.visible, "indicador de salud oculto de forma predeterminada")
	Input.action_press("inspect_health")
	await process_frame
	await process_frame
	check(hud._survival_indicator.visible and hud._survival_text.visible, "H muestra indicador contextual")
	Input.action_release("inspect_health")
	await process_frame
	await process_frame
	check(not hud._survival_indicator.visible, "soltar H oculta indicador")
	var bottle := lab.supply_items[0]
	var bread := lab.supply_items[1]
	var tuna := lab.supply_items[2]
	var bandage := lab.supply_items[3]
	player.take_damage(30.0, &"left_leg")
	await frames(70)
	check(player.health < 70.0 and player.is_bleeding() and player.scent.size() > 0 and player.vitals.left_leg > 0.0, "daño, sangrado, olor y lesión integrados")
	var trail_count := player.scent.size()
	check(await grab(bandage, player, arm), "agarrar vendaje con rayo real")
	check(arm.use_consumable() and not player.is_bleeding() and player.scent.size() >= trail_count, "vendaje detiene sangrado sin borrar rastro previo")
	await frames(4)
	check(not is_instance_valid(bandage) and arm.held_body == null, "vendaje consumido, mano liberada")
	player.vitals.hydration = 20.0
	var health_before := player.health
	check(await grab(bottle, player, arm), "agarrar botella física")
	check(arm.use_consumable() and bottle.remaining == 2 and player.vitals.hydration > 39.0 and player.health > health_before, "agua hidrata, cura y conserva dos porciones")
	check(arm.use_consumable() and arm.use_consumable() and bottle.remaining == 0, "botella se agota exactamente")
	check(not arm.use_consumable() and is_instance_valid(bottle) and arm.held_body == bottle, "botella vacía queda física sin reutilización")
	player.vitals.nutrition = 10.0
	health_before = player.health
	check(await grab(bread, player, arm), "agarrar pan")
	# Ejercita la misma ruta de input que el jugador, no solo el método.
	var click := InputEventAction.new()
	click.action = "use_weapon"
	click.pressed = true
	Input.parse_input_event(click)
	await process_frame
	click = InputEventAction.new()
	click.action = "use_weapon"
	click.pressed = false
	Input.parse_input_event(click)
	await frames(4)
	check(not is_instance_valid(bread) and arm.held_body == null and player.health > health_before and player.vitals.nutrition > 34.0, "clic consume pan y cura")
	player.health = 96.0
	check(await grab(tuna, player, arm), "agarrar lata")
	check(arm.use_consumable() and is_equal_approx(player.health, 100.0) and player.vitals.nutrition > 78.0, "atún cura hasta máximo y alimenta")
	check(tuna.remaining == 0 and is_instance_valid(tuna) and not arm.use_consumable(), "lata vacía permanece sin duplicación")
	arm.release_object()
	player.global_position = Vector3(0, -1, -17)
	player.velocity = Vector3.ZERO
	await frames(20)
	check(player.is_swimming, "entrada real en agua")
	player.vitals.hydration = 10.0
	var data: ConsumableData = preload("res://resources/consumables/water.tres")
	check(not player.apply_consumable(data), "no se usa comida o bebida nadando")
	player.global_position = Vector3(0, 0.1, 3)
	player.velocity = Vector3.ZERO
	await frames(20)
	check(not player.is_swimming, "salida real del agua")
	player.vitals.stamina = 12.0
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await frames(100)
	Input.action_release("move_forward")
	Input.action_release("sprint")
	check(player.vitals.sprint_locked and not player.can_sprint(), "correr físicamente agota resistencia")
	var tired_stamina := player.vitals.stamina
	await frames(60)
	check(player.vitals.stamina > tired_stamina and not player.can_sprint(), "hidratación crítica ralentiza la recuperación")
	# Aísla la segunda condición: descanso con necesidades satisfechas.
	player.vitals.hydration = 100.0
	player.vitals.nutrition = 100.0
	await frames(200)
	check(player.can_sprint(), "reposo en buenas condiciones permite volver a correr")
	player.respawn_protection = 0.0
	player.global_position = Vector3(5, 7, 2)
	player.velocity = Vector3.ZERO
	health_before = player.health
	await frames(100)
	check(player.health < health_before and player.vitals.right_leg > 0.0, "caída física causa daño y lesión de pierna")
	# Muerte en el agua sostiene el contrato de reaparición de fases anteriores.
	player.global_position = Vector3(0, -1, -17)
	player.velocity = Vector3.ZERO
	await frames(20)
	player.respawn_protection = 0.0
	player.take_damage(1000.0)
	await frames(4)
	check(player.health == 100.0 and not player.is_bleeding() and not player.is_swimming and player.vitals.left_leg == 0.0 and player.vitals.right_leg == 0.0, "muerte bajo agua: respawn limpio")
	var dino := lab.test_dinosaurs[0]
	dino.global_position = player.global_position + Vector3(1.5, 0, 0)
	dino._target = player
	player.respawn_protection = 0.0
	health_before = player.health
	dino._bite()
	check(player.health < health_before and player.is_bleeding(), "la mordida real de la IA activa el daño y olor de Fase 10")
	lab._reset_survival_lab()
	await frames(5)
	check(lab.supply_items.size() == 4 and get_nodes_in_group("survival_consumables").size() == 4, "F12 repone únicamente cuatro objetos")
	lab._reset_survival_lab()
	await frames(5)
	check(get_nodes_in_group("survival_consumables").size() == 4 and get_nodes_in_group("dinosaurs").size() == 1, "reinicios repetidos sin duplicados")
	lab.queue_free()
	await frames(4)
	check(get_nodes_in_group("survival_consumables").is_empty() and get_nodes_in_group("player").is_empty(), "limpieza al cerrar laboratorio")

	var island := (load("res://scenes/fase10.tscn") as PackedScene).instantiate() as SurvivalIsland
	root.add_child(island)
	await frames(30)
	check(island.player.survival_enabled and get_nodes_in_group("dinosaurs").size() == 18 and get_nodes_in_group("survival_consumables").size() == 10, "isla Fase 10 conserva 18 animales y activa 10 suministros")
	check(island.get_node("WaterCamp").data.display_name == "Agua" and island.get_node("TunaCamp").remaining == 1, "suministros del campamento inicializados")
	island.queue_free()
	await frames(4)
	print("Fallos integración supervivencia: ", failures)
	quit(1 if failures else 0)
