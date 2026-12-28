extends SceneTree

const S := Dinosaur.State
const I := DinosaurTargetUtility.Intent
var failures := 0
var updates := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for _i in count:
		await physics_frame

func _run() -> void:
	var lab := (load("res://scenes/fase10_ai_lab.tscn") as PackedScene).instantiate() as DynamicAILab
	root.add_child(lab)
	await frames(20)
	for actor in lab.test_dinosaurs:
		actor.set_physics_process(false)
	lab.player.set_physics_process(false)
	var hunter := lab.hunter
	var prey := lab.alternate
	var ally := lab.partner
	var player := lab.player

	# El contrato de alimentación se verifica independientemente de la IA.
	var original_meat := prey.meat
	check(prey.eat(4.0) == 0.0 and prey.meat == original_meat, "Un actor vivo no permite comer su carne")
	prey.meat = original_meat
	prey.apply_damage(prey.max_health + 1.0, prey.global_position, Vector3.ZERO)
	check(prey.state == S.DEAD and prey.is_in_group("food"), "Muerte crea una fuente de comida válida")
	check(prey.eat(-5.0) == 0.0 and prey.meat == original_meat, "Cadáver: no crea carne con cantidades negativas")
	prey.meat = original_meat
	check(prey.eat(NAN) == 0.0 and is_equal_approx(prey.meat, original_meat), "Cadáver: rechaza NaN")
	prey.meat = original_meat
	if not prey.is_in_group("food"):
		prey.add_to_group("food")
	check(prey.eat(INF) == 0.0 and prey.meat == original_meat, "Cadáver: rechaza infinito")
	prey.meat = original_meat
	if not prey.is_in_group("food"):
		prey.add_to_group("food")
	check(prey.eat(2.0) == 2.0 and prey.meat == original_meat - 2.0, "Cadáver: consumo positivo exacto")
	var remaining := prey.meat
	check(prey.eat(remaining + 5.0) == remaining and prey.meat == 0.0 and not prey.is_in_group("food"), "Cadáver agotado sale del grupo food")
	check(prey.eat(1.0) == 0.0, "Cadáver agotado no reaparece como comida")
	prey.add_to_group("food")
	check(prey.eat(1.0) == 0.0 and not prey.is_in_group("food"), "Cadáver configurado sin carne se retira del grupo")

	var piece := (load("res://scenes/objects/meat.tscn") as PackedScene).instantiate() as RigidBody3D
	lab.add_child(piece)
	piece.freeze = true
	var stock: float = piece.get("meat")
	var taken: float = piece.call("eat", -3.0)
	check(taken == 0.0 and piece.get("meat") == stock, "Carne física: no aumenta por solicitud negativa")
	piece.set("meat", stock)
	taken = piece.call("eat", INF)
	check(taken == 0.0 and piece.get("meat") == stock and not piece.is_queued_for_deletion(), "Carne física: infinito no agota el objeto")
	if piece.is_queued_for_deletion():
		# La versión previa consume con infinito; usar un segundo objeto
		# para que las pruebas posteriores sigan siendo independientes.
		piece = (load("res://scenes/objects/meat.tscn") as PackedScene).instantiate() as RigidBody3D
		lab.add_child(piece)
		piece.freeze = true
	taken = piece.call("eat", NAN)
	check(taken == 0.0 and piece.get("meat") == stock, "Carne física: NaN rechazado")
	if piece.is_queued_for_deletion():
		piece = (load("res://scenes/objects/meat.tscn") as PackedScene).instantiate() as RigidBody3D
		lab.add_child(piece)
		piece.freeze = true
	piece.set("meat", stock)
	taken = piece.call("eat", 2.0)
	check(taken == 2.0 and piece.get("meat") == stock - 2.0, "Carne física: consumo válido exacto")
	taken = piece.call("eat", stock)
	check(taken == stock - 2.0 and piece.is_queued_for_deletion() and not piece.is_in_group("food"), "Carne física: agotamiento normal")
	taken = piece.call("eat", 1.0)
	check(taken == 0.0, "Carne física: no se consume una segunda vez al salir")
	var empty_piece := (load("res://scenes/objects/meat.tscn") as PackedScene).instantiate() as RigidBody3D
	empty_piece.set("meat", 0.0)
	lab.add_child(empty_piece)
	taken = empty_piece.call("eat", 1.0)
	check(taken == 0.0 and empty_piece.is_queued_for_deletion() and not empty_piece.is_in_group("food"), "Carne configurada vacía se elimina sin bloquear alimentación")

	# Retirar una amenaza no debe conservar una represalia obsoleta.
	hunter.ai_attacker = lab.rival
	hunter.ai_defense_time = 12.0
	hunter._tick_dynamic(0.1)
	check(hunter.ai_attacker == lab.rival and hunter.ai_defense_time > 0.0 and hunter.ai_defense_time < 12.0, "Agresor vivo válido conserva su memoria")
	hunter.ai_attacker = prey
	hunter.ai_defense_time = 12.0
	hunter._tick_dynamic(0.1)
	check(hunter.ai_attacker == null and hunter.ai_defense_time == 0.0, "Agresor muerto se olvida inmediatamente")
	hunter.ai_attacker = ally
	hunter.ai_defense_time = 12.0
	hunter.data.pack = &"audit_pack"
	ally.data.pack = hunter.data.pack
	hunter._tick_dynamic(0.1)
	check(hunter.ai_attacker == null and hunter.ai_defense_time == 0.0, "Agresor convertido en aliado deja de ser represalia")
	hunter._ai_clear_tracking()
	hunter.hunger = 90.0
	hunter._target = ally
	hunter.ai_intent = I.HUNT
	hunter._start_search(ally.global_position)
	hunter._ai_guard()
	check(hunter._target == null and hunter.ai_intent == I.NONE and hunter.state != S.SEARCH, "Búsqueda de caza termina si el objetivo pasa a ser aliado")

	# Entrada y salida de huida sin depender de que el objetivo siga vivo.
	hunter._ai_clear_tracking()
	hunter._change(S.SEARCH)
	hunter._target = prey
	hunter.ai_intent = I.HUNT
	hunter.ai_search_active = true
	hunter.ai_search_elapsed = 3.0
	hunter._food = prey
	hunter._flee_from_point(hunter.global_position + Vector3.RIGHT * 4.0, false)
	check(hunter.state == S.FLEE and hunter._target == null and hunter._food == null and hunter.ai_intent == I.NONE and not hunter.ai_search_active, "Huida limpia objetivo inválido y comida anterior")
	hunter.ai_intent = I.DEFEND
	hunter.ai_score = 45.0
	hunter.ai_pursuit_time = 3.0
	hunter._state_time = 6.1
	hunter._think(0.1)
	check(hunter.state == S.REST and hunter.ai_intent == I.NONE and hunter.ai_score == 0.0 and hunter.ai_pursuit_time == 0.0 and hunter.ai_recover_time > 0.0, "Fin de huida: reposo sin intención previa")
	hunter._ai_abandon("Fatiga o heridas: retirada", true)
	hunter._flee_from_point(hunter.global_position + Vector3.RIGHT * 4.0, false)
	check(hunter.ai_reason == "Fatiga o heridas: retirada", "Huida conserva diagnóstico específico de la retirada")

	# Una ruta alcanzada no debe arrastrar su contador a una meta nueva.
	hunter._ai_clear_tracking()
	hunter._change(S.WANDER)
	hunter._destination = hunter.global_position
	hunter._has_destination = true
	hunter._repath_time = 1.0
	hunter._path = PackedVector3Array([hunter.global_position])
	hunter._path_index = 0
	hunter.nav_progress_time = 5.9
	hunter.nav_best_remaining = 0.3
	hunter.nav_failures = 2
	hunter._move(1.0 / 60.0)
	check(not hunter._has_destination and hunter.nav_failures == 0 and hunter.nav_progress_time == 0.0 and hunter.nav_best_remaining == INF, "Llegada a destino reinicia progreso y fallos")
	check(hunter._repath_time > 0.0 and not hunter._path.is_empty(), "Llegada conserva caché e intervalo de recálculo")
	hunter._go_to(hunter.global_position + Vector3(2, 0, 0))
	check(hunter.nav_progress_time == 0.0 and hunter.nav_best_remaining == INF, "Nueva ruta no hereda histórico de la completada")

	# Un actor temporalmente fuera del conjunto de observación puede volver.
	var telemetry := JurassicDevTelemetry.new()
	var observed: Array[Node] = [hunter]
	var empty: Array[Node] = []
	var original_connections := hunter.state_changed.get_connections().size()
	telemetry.observe(observed, 0.25, true)
	check(hunter.state_changed.get_connections().size() == original_connections + 1, "Telemetría conecta solo un observador")
	telemetry.observe(empty, 0.25, true)
	check(hunter.state_changed.get_connections().size() == original_connections, "Observador ausente libera conexión")
	telemetry.observe(observed, 0.25, true)
	telemetry.history.clear()
	hunter._change(S.INVESTIGATE)
	check(telemetry.history.size() == 1, "Reobservación: una única transición y sin conexión duplicada")

	# Las señales son parte del contrato de integración con HUD y herramientas.
	player.survival_changed.connect(_count_update)
	player.respawn_protection = 0.0
	player.health = 10.0
	player.take_damage(20.0, &"left_leg")
	check(updates == 1 and player.health == player.MAX_HEALTH and is_zero_approx(player.vitals.left_leg) and not player.is_bleeding(), "Daño letal notifica una vez y restaura estados")
	updates = 0
	player.respawn_protection = 0.0
	player.take_damage(1.0)
	check(updates == 1 and player.health < player.MAX_HEALTH, "Daño no letal sigue notificando una vez")
	lab.queue_free()
	await frames(4)
	check(get_nodes_in_group("food").is_empty() and get_nodes_in_group("dinosaurs").is_empty(), "Escena libera actores y comida")
	print("Fallos núcleo: ", failures)
	quit(1 if failures else 0)

func _count_update() -> void:
	updates += 1
