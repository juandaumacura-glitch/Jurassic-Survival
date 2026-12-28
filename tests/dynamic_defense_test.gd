extends SceneTree

const S := Dinosaur.State
const I := DinosaurTargetUtility.Intent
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

func setup(number: int) -> Dinosaur:
	lab._set_scenario(number)
	var active := lab.defender if number == 5 else lab.hunter
	for animal in lab.test_dinosaurs:
		animal.set_physics_process(animal == active)
	active.data.pack = &""
	active.data.hunger_rate = 0.0
	active.balance_enabled = false
	active.stamina = 100.0
	lab.player.respawn_protection = 0.0
	# No input; avoid incidental survival needs in scripted trials.
	await frames(5)
	return active

func set_player(actor: Dinosaur, distance: float) -> void:
	lab.player.global_position = actor.global_position - actor.global_basis.z * distance
	lab.player.global_position.y = 0.08
	lab.player.velocity = Vector3.ZERO

func clean(actor: Dinosaur) -> bool:
	return actor._target == null and actor.ai_intent == I.NONE and actor._windup < 0.0 and not actor.ai_search_active \
		and actor._search_points.is_empty() and not actor._has_destination

func _run() -> void:
	lab = (load("res://scenes/fase10_ai_lab.tscn") as PackedScene).instantiate() as DynamicAILab
	root.add_child(lab)
	await frames(20)
	var r := await setup(4)
	var player := lab.player
	set_player(r, 12.0)
	await frames(100)
	check(r._target == null and r.ai_intent == I.NONE and player.health == player.MAX_HEALTH, "raptor saciado no caza a humano distante")
	r.rotation.y = 0
	set_player(r, 4.8)
	var initial_health := player.health
	check(await until(func(): return r.state == S.THREATEN and r.ai_intent == I.DEFEND, 90), "raptor saciado advierte al entrar en espacio personal")
	await frames(45)
	check(r.state == S.THREATEN and player.health == initial_health, "advertencia no equivale a mordida automática")
	set_player(r, 1.8)
	check(await until(func(): return player.health < initial_health, 240), "raptor saciado realiza mordida defensiva real al acercarse más")
	check(r.hunger == 0.0 and r.ai_intent == I.DEFEND, "la mordida no cambia hambre ni convierte defensa en caza")
	set_player(r, 5.8)
	check(await until(func(): return r.state == S.THREATEN, 90), "retroceso intermedio detiene avance y vuelve a advertencia")
	var after := player.health
	set_player(r, 12.0)
	check(await until(func(): return clean(r), 120), "al salir de zona de defensa limpia objetivo, camino, mordida y pistas")
	await frames(100)
	check(player.health >= after - 5.0 and r.ai_intent == I.NONE and r.state != S.ATTACK, "no persigue ni vuelve a morder al intruso que retrocede")

	var h := await setup(5)
	check(h.data.player_hunt_range == 1.0, "Triceratops conserva límite de caza humana histórico")
	set_player(h, 5.5)
	check(await until(func(): return h.state == S.THREATEN and h.ai_intent == I.DEFEND, 100), "herbívoro territorial advierte a humano fuera del límite de caza")
	set_player(h, 2.0)
	var hb := player.health
	check(await until(func(): return player.health < hb, 300), "herbívoro territorial realiza ataque defensivo físico")
	set_player(h, 14.0)
	check(await until(func(): return clean(h), 120), "herbívoro libera al intruso al salir de su espacio")

	r = await setup(4)
	set_player(r, 13.0)
	r.data.pack = &"grupo_prueba"
	r.walk_speed = 0.0
	r.run_speed = 0.0
	r._rest_time = 999.0
	lab.partner.data.pack = r.data.pack
	lab.partner.global_position = r.global_position - r.global_basis.z * 4.0
	await frames(100)
	check(r._target == null, "compañero de manada cercano no genera disputa defensiva")
	lab.partner.data.pack = &"grupo_rival"
	lab.partner.global_position = r.global_position - r.global_basis.z * 4.0
	await frames(4)
	check(await until(func(): return r._target == lab.partner and r.ai_intent == I.DEFEND and r.state == S.THREATEN, 120), "carnívoro rival comparable provoca advertencia sin ser presa")
	lab.partner.global_position = r.global_position - r.global_basis.z * 1.8
	var rival_hp := lab.partner.health
	check(await until(func(): return lab.partner.health < rival_hp, 240), "rival próximo recibe ataque defensivo real")
	lab.partner.global_position = r.global_position - r.global_basis.z * 13.0
	check(await until(func(): return clean(r), 120), "conflicto entre carnívoros termina al separarse")

	r = await setup(4)
	set_player(r, 4.0)
	check(await until(func(): return r.ai_intent == I.DEFEND and r.state == S.THREATEN, 100), "inicia defensa antes de perder visión")
	player.global_position = Vector3(-8,0.08,-5)
	check(await until(func(): return clean(r), 120), "defensa pierde contacto sin convertirlo en búsqueda de caza")
	check(r.state != S.SEARCH and r.state != S.ATTACK, "no hay búsqueda ni mordida defensiva a ciegas")

	r = await setup(4)
	r.data.defense_budget = 2.5
	set_player(r, 4.8)
	check(await until(func(): return r.ai_intent == I.DEFEND, 100), "conflicto defensivo con presupuesto corto")
	check(await until(func(): return clean(r) and r.ai_ignore_time > 0.0, 240), "presupuesto limita advertencia aun si el intruso no sale")
	await frames(90)
	check(r.ai_intent == I.NONE, "enfriamiento evita reiniciar defensa cada paso físico")

	r = await setup(1)
	r.walk_speed = 0.0
	r.run_speed = 0.0
	set_player(r, 10.0)
	check(await until(func(): return r.ai_intent == I.HUNT and r._ai_engaged(), 120), "cazador hambriento inicia caza")
	set_player(r, 3.0)
	await frames(5)
	r.hunger = 0.0
	check(await until(func(): return r.ai_intent == I.DEFEND and r.state == S.THREATEN, 120), "misma víctima: saciedad cambia intención de caza a defensa")
	set_player(r, 12.0)
	check(await until(func(): return clean(r), 120), "cambio de intención conserva salida correctamente")

	r = await setup(1)
	r.data.hunts_player = false
	r.hunger = 0.0
	set_player(r, 13)
	r.investigate(r.global_position + Vector3(3,0,0))
	r.data.search_duration = 3.0
	# Repetir pistas en cada actualización no renueva el límite.
	for i in 220:
		if i % 10 == 0:
			r.hear_noise(r.global_position + Vector3(4,0,0), 25.0)
		await physics_frame
	check(r.state != S.INVESTIGATE and r._target == null, "investigación termina aunque haya estímulos reiterados")

	r = await setup(1)
	r.walk_speed = 0.0
	r.run_speed = 0.0
	set_player(r, 10.0)
	check(await until(func(): return r.ai_intent == I.HUNT and r._ai_engaged(), 120), "prepara caza para probar ruta bloqueada")
	r.nav_failures = 3
	check(await until(func(): return clean(r), 30), "guarda de navegación abandona ruta fallida y limpia ataque")
	check(r.ai_reason.contains("Ruta bloqueada"), "diagnóstico identifica bloqueo de navegación")

	r = await setup(1)
	r.global_position = Vector3(10, 0.08, 5)
	r.rotation.y = 0.0
	set_player(r, 9.0)
	var start := r.global_position
	# Obstáculos nuevos y bajos: no bloquean rayos de visión pero impiden
	# progresar con una ruta horneada antes de añadir los cuerpos.
	var obstacles: Array[Node] = []
	for setup_info in [
			[Vector3(10, 0.4, 3.6), Vector3(4,0.8,0.25)],
			[Vector3(8.6,0.4,5), Vector3(0.25,0.8,4)],
			[Vector3(11.4,0.4,5), Vector3(0.25,0.8,4)],
			[Vector3(10,0.4,6.4), Vector3(4,0.8,0.25)]]:
		var block := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = setup_info[1]
		shape.shape = box
		block.add_child(shape)
		lab.add_child(block)
		block.global_position = setup_info[0]
		obstacles.append(block)
	await frames(5)
	check(await until(func(): return r._target == player and r._ai_engaged(), 150), "presa visible tras obstáculo bajo no horneado")
	check(await until(func(): return r.ai_reason.contains("Ruta bloqueada") and not r._ai_engaged(), 900), "bloqueo físico real provoca salida de la persecución")
	check(r.global_position.distance_to(start) < 2.2 and r.global_position.is_finite(), "recuperación sin teletransporte")
	for block in obstacles:
		block.free()
	await frames(4)

	r = await setup(1)
	r.walk_speed = 0.0
	r.run_speed = 0.0
	set_player(r, 10.0)
	check(await until(func(): return r._target == player and r._ai_engaged(), 120), "objetivo válido antes de invalidación")
	player.respawn_protection = 5.0
	check(await until(func(): return clean(r), 30), "objetivo temporalmente no atacable se limpia sin error")

	lab.free()
	await frames(8)
	check(get_nodes_in_group("dinosaurs").is_empty(), "libera escenarios sin actores residuales")
	print("Fallos: ", failures)
	quit(1 if failures else 0)
