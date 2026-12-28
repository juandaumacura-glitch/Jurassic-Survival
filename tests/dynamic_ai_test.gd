extends SceneTree

const S := Dinosaur.State
var failures := 0
var lab: DynamicAILab

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func until(condition: Callable, limit: int) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	return condition.call()

func face(animal: Dinosaur, point: Vector3) -> void:
	var offset := point - animal.global_position
	animal.rotation.y = atan2(-offset.x, -offset.z)

func setup() -> void:
	lab._set_scenario(1)
	for animal in [lab.alternate, lab.partner, lab.defender, lab.rival]:
		animal.set_physics_process(false)
	lab.hunter.data.hunger_rate = 0.0
	lab.hunter.data.pack = &""
	lab.hunter.balance_enabled = false
	lab.hunter.walk_speed = 0.0
	lab.hunter.run_speed = 0.0
	await frames(4)

func _run() -> void:
	lab = (load("res://scenes/fase10_ai_lab.tscn") as PackedScene).instantiate() as DynamicAILab
	root.add_child(lab)
	await frames(20)
	check(lab.test_dinosaurs.size() == 5 and lab.hunter.dynamic_ai, "laboratorio inicia con cinco animales y nueva IA")
	await setup()
	var hunter := lab.hunter
	var player := lab.player
	check(await until(func(): return hunter._target == player and hunter.state in [S.STALK,S.ATTACK,S.THREATEN], 150), "depredador hambriento detecta y sigue a humano visible")
	var remembered := hunter.perception.last_seen
	player.global_position = Vector3(-8, 0.08, -5)
	await frames(15)
	check(not hunter.perception.sees_target, "pared corta línea de visión real")
	check(hunter.perception.last_seen.distance_to(remembered) < 0.1, "memoria visual no se actualiza tras la pared")
	check(await until(func(): return hunter.state == S.SEARCH, 240), "pérdida de contacto inicia búsqueda")
	check(hunter._search_points.any(func(point: Vector3): return point.distance_to(player.global_position) > 2.0), "búsqueda usa pistas, no posición actual")
	# Nueva presa visible durante búsqueda.
	lab.alternate.global_position = Vector3(8, 0.08, 0)
	lab.alternate.health *= 0.3
	lab.alternate.leg_injury.x = 0.5
	face(hunter, lab.alternate.global_position)
	check(await until(func(): return hunter._target == lab.alternate and hunter.perception.sees_target, 120), "abandona al humano oculto por herbívoro herido visible")
	check(await until(func(): return hunter.state in [S.ATTACK,S.STALK,S.THREATEN], 120), "inicia caza de nueva presa")
	check(not hunter.can_hunt_species(lab.rival.data.species), "carnívoro dominante no es presa")
	# Saciedad real invalida la caza.
	hunter.hunger = 0.0
	check(await until(func(): return hunter._target == null and hunter.state == S.REST, 120), "saciado abandona caza y descansa")

	await setup()
	hunter = lab.hunter
	check(await until(func(): return hunter._target == player and hunter.state in [S.ATTACK,S.STALK,S.THREATEN], 150), "reinicio limpia búsqueda y descansos")
	hunter.stamina = 0.0
	check(await until(func(): return hunter.state == S.FLEE, 30), "abandona por resistencia insuficiente")
	check(hunter._target == null, "retirada borra objetivo activo")

	await setup()
	hunter = lab.hunter
	check(await until(func(): return hunter._target == player and hunter.state in [S.ATTACK,S.STALK,S.THREATEN], 150), "caza inicial para probar cambio visible")
	lab.alternate.global_position = Vector3(9, 0.08, -2)
	lab.alternate.health *= 0.25
	lab.alternate.leg_injury.x = 0.6
	hunter.ai_commit_time = 1.5
	await frames(30)
	check(hunter._target == player, "compromiso impide cambios instantáneos con objetivo visible")
	check(await until(func(): return hunter._target == lab.alternate, 210), "cambia a presa herida de valor claramente superior")
	hunter.data.pursuit_budget = 5.0
	hunter.ai_pursuit_time = 6.0
	check(await until(func(): return hunter.state == S.REST and hunter._target == null, 120), "abandona persecución al agotar presupuesto")
	
	await setup()
	hunter = lab.hunter
	hunter.data.search_duration = 4.0
	check(await until(func(): return hunter._target == player and hunter.state in [S.ATTACK,S.STALK,S.THREATEN], 150), "nuevo encuentro tras reinicio")
	player.global_position = Vector3(-8, 0.08, -5)
	check(await until(func(): return hunter.state == S.SEARCH, 240), "repite pérdida de objetivo")
	check(await until(func(): return hunter.state == S.WANDER and hunter._target == null, 400), "búsqueda sin pistas termina")
	check(hunter.ai_ignore_time > 0.0, "abandono incluye intervalo sin fijación repetitiva")

	await setup()
	hunter = lab.hunter
	hunter.hunger = 0.0
	await frames(100)
	check(hunter._target == null, "carnívoro saciado ignora humano no amenazante")
	hunter.hunger = 85.0
	lab.rival.global_position = Vector3(8, 0.08, 0)
	face(hunter, lab.rival.global_position)
	check(await until(func(): return hunter.state == S.FLEE, 100), "evita carnívoro dominante visible")

	lab._set_scenario(3)
	await frames(10)
	for animal in [lab.hunter, lab.rival, lab.alternate, lab.partner]:
		animal.set_physics_process(false)
	var defender := lab.defender
	defender.walk_speed = 0.0
	defender.run_speed = 0.0
	face(defender, lab.hunter.global_position)
	check(await until(func(): return defender._target == lab.hunter and defender.state in [S.THREATEN,S.ATTACK], 150), "herbívoro territorial advierte o ataca intruso visible")
	lab.hunter.global_position = Vector3(25, 0.08, 20)
	check(await until(func(): return defender.state not in [S.ATTACK,S.THREATEN], 300), "defensor no persigue intruso indefinidamente")
	lab._set_scenario(2)
	await frames(240)
	check(lab.test_dinosaurs.size() == 5 and get_nodes_in_group("dinosaurs").size() == 5, "reinicios múltiples no duplican animales")
	for animal in lab.test_dinosaurs:
		check(animal.global_position.is_finite(), "posición finita: " + String(animal.name))
	print("Fallos: ", failures)
	quit(1 if failures else 0)
