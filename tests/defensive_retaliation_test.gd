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

func hit(actor: Dinosaur, source: Node3D, amount := 1.0) -> void:
	# Evento de daño del juego, sin depender del equipo que lo originó.
	actor.apply_damage(amount, actor.global_position, Vector3.BACK, source, false)

func _run() -> void:
	lab = (load("res://scenes/fase10_ai_lab.tscn") as PackedScene).instantiate() as DynamicAILab
	root.add_child(lab)
	await frames(20)
	var player := lab.player
	for scenario_number in [4, 5]:
		var actor := await setup(scenario_number)
		var label := "raptor saciado" if scenario_number == 4 else "Triceratops territorial"
		var distance := 4.8 if scenario_number == 4 else 5.5
		set_player(actor, distance)
		check(await until(func(): return actor.state == S.THREATEN and actor.ai_intent == I.DEFEND, 120), label + ": inicia advertencia")
		await frames(60)
		check(actor.state == S.THREATEN, label + ": intruso pasivo no activa ataque")
		hit(actor, null)
		await frames(20)
		check(actor.state == S.THREATEN and actor.ai_attacker == null, label + ": daño sin autor no atribuido al jugador")
		# Para el herbívoro, prueba también el intervalo de liberación > 8 m.
		if scenario_number == 5:
			set_player(actor, 8.5)
			await frames(5)
		var budget_before := actor.ai_pursuit_time
		hit(actor, player)
		check(actor.ai_attacker == player, label + ": agresor real registrado")
		check(await until(func(): return actor.state == S.ATTACK and actor._target == player, 120), label + ": escala ante daño aunque agresor esté fuera del radio pasivo")
		check(actor.ai_pursuit_time >= budget_before, label + ": daño no reinicia presupuesto")
		# No exigir superar el límite de desplazamiento: al Triceratops
		# le acercamos al mismo intervalo de advertencia para la mordida.
		if scenario_number == 5:
			set_player(actor, 5.5)
		var hp := player.health
		check(await until(func(): return player.health < hp, 330), label + ": aproximación y ataque causan daño real")
		check(actor.ai_intent == I.DEFEND and actor.hunger == 0.0, label + ": represalia no equivale a caza")
		set_player(actor, 15.0)
		check(await until(func(): return clean(actor), 120), label + ": libera al agresor distante")
		check(actor.ai_attacker == null and actor.ai_defense_time == 0.0, label + ": limpia memoria de agresión al terminar")

	var r := await setup(4)
	r.global_position = Vector3(3, 0.08, -3)
	r.rotation.y = PI / 2.0
	player.global_position = Vector3(3, 0.08, -7.8)
	r.rotation.y = 0.0
	check(await until(func(): return r.state == S.THREATEN and r._target == player, 120), "prepara advertencia para pérdida de visión")
	player.global_position = Vector3(-3, 0.08, -3)
	player.velocity = Vector3.ZERO
	hit(r, player)
	await frames(70)
	check(r.state != S.ATTACK and not r.perception.sees_target, "agresor tras muro no causa ataque a ciegas")
	check(await until(func(): return clean(r), 120), "perder visión termina la defensa")

	r = await setup(4)
	# Un rival pasivo provoca la advertencia; otro actor causa el daño.
	set_player(r, 13.0)
	r.walk_speed = 0.0
	r.run_speed = 0.0
	r._rest_time = 999.0
	lab.partner.data.pack = &"rival"
	lab.partner.global_position = r.global_position - r.global_basis.z * 4.0
	check(await until(func(): return r.state == S.THREATEN and r._target == lab.partner, 120), "rival provoca advertencia antes de nuevo agresor")
	await frames(60)
	player.global_position = r.global_position - r.global_basis.z * 5.0 + r.global_basis.x * 2.5
	player.velocity = Vector3.ZERO
	var old_budget := r.ai_pursuit_time
	var origin := r.ai_hunt_origin
	hit(r, player)
	check(await until(func(): return r._target == player and r.ai_intent == I.DEFEND, 100), "cambia al nuevo agresor visible fuera del radio pasivo")
	check(r.ai_pursuit_time >= old_budget and r.ai_hunt_origin == origin, "cambio conserva presupuesto y origen del conflicto")
	check(await until(func(): return r.state == S.ATTACK, 100), "nuevo agresor también recibe escalada defensiva")

	r = await setup(4)
	r.data.defense_budget = 2.5
	set_player(r, 4.8)
	r.run_speed = 0.0
	r.walk_speed = 0.0
	check(await until(func(): return r.state == S.THREATEN, 120), "prepara conflicto acotado ante daño repetido")
	for i in 300:
		if r._ai_engaged() and i % 10 == 0:
			hit(r, player, 0.1)
		await physics_frame
		if not r._ai_engaged():
			break
	check(clean(r) and r.ai_ignore_time > 0.0, "impactos repetidos no prolongan indefinidamente el conflicto")

	r = await setup(4)
	set_player(r, 4.8)
	check(await until(func(): return r.state == S.THREATEN, 120), "prepara retirada por heridas")
	hit(r, player, r.health - r.flee_health + 1.0)
	await frames(5)
	check(r.state == S.FLEE and r._target == null, "heridas graves conservan prioridad de huida")

	lab.free()
	await frames(8)
	check(get_nodes_in_group("dinosaurs").is_empty(), "sin actores residuales")
	print("Fallos: ", failures)
	quit(1 if failures else 0)
