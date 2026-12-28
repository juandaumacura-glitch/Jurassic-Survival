extends SceneTree

const S := Dinosaur.State
const I := DinosaurTargetUtility.Intent
const E := DinosaurRelations.Identity
const R := DinosaurRelations.Relation
var failures := 0
var lab: DynamicAILab

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for _i in count:
		await physics_frame

func until(condition: Callable, limit: int) -> bool:
	for _i in limit:
		if condition.call():
			return true
		await physics_frame
	return condition.call()

func face(animal: Dinosaur, point: Vector3) -> void:
	var offset := point - animal.global_position
	animal.rotation.y = atan2(-offset.x, -offset.z)

func reset(number: int = 1) -> void:
	lab._set_scenario(number)
	for animal in lab.test_dinosaurs:
		animal.set_physics_process(false)
		animal.hunger = 0.0
		animal.data.hunger_rate = 0.0
		animal.balance_enabled = false
	lab.player.set_physics_process(false)
	lab.player.respawn_protection = 0.0
	await frames(5)

func _run() -> void:
	lab = (load("res://scenes/fase10_ai_lab.tscn") as PackedScene).instantiate() as DynamicAILab
	root.add_child(lab)
	await frames(20)
	await reset()
	var player := lab.player
	var profiles := ["raptor", "tyrannosaurus", "allosaurus", "dilophosaurus", "triceratops", "stegosaurus", "ankylosaurus", "gallimimus", "parasaurolophus"]
	var animals: Array[Dinosaur] = []
	for species_id in profiles:
		var profile := load("res://resources/dinosaurs/%s.tres" % species_id) as DinosaurData
		var animal := lab._animal("Matriz_" + species_id, profile, Vector3(12, 0.08, 5))
		animal.set_physics_process(false)
		animals.append(animal)
	# 81 pares dirigidos: el resultado se deriva de la dieta y lista de presas,
	# no de la implementación de DinosaurRelations. Cada par comprueba
	# identidad, permiso de caza, intención con hambre y defensa saciada.
	var pair_checks := 0
	for observer in animals:
		observer.global_position = Vector3(12, 0.08, 5)
		for candidate in animals:
			if candidate != observer:
				candidate.global_position = observer.global_position + Vector3(0, 0, -2)
			var pred := observer.data.diet == DinosaurData.Diet.CARNIVORE
			var target_pred := candidate.data.diet == DinosaurData.Diet.CARNIVORE
			var expected_identity := E.CARNIVORE if target_pred else E.HERBIVORE
			var eligible := observer != candidate and pred and not target_pred and observer.data.prey.has(candidate.data.species)
			var defensive := observer != candidate and not observer.data.timid \
				and ((pred and (target_pred or candidate.data.territorial)) or (observer.data.territorial and not pred and target_pred))
			observer.hunger = 90.0
			var hungry := DinosaurTargetUtility.intent(observer, candidate)
			observer.hunger = 0.0
			var fed := DinosaurTargetUtility.intent(observer, candidate)
			check(DinosaurRelations.identity(candidate) == expected_identity
				and DinosaurTargetUtility.hunt_eligible(observer, candidate) == eligible
				and (hungry == I.HUNT) == eligible and (fed == I.DEFEND) == defensive
				and fed != I.HUNT, "%s -> %s: identidad/caza/defensa" % [observer.data.species, candidate.data.species])
			pair_checks += 1
		player.global_position = observer.global_position + Vector3(0, 0, -2)
		observer.hunger = 90.0
		var human_eligible := observer.data.diet == DinosaurData.Diet.CARNIVORE and observer.data.hunts_player
		observer.hunger = 0.0
		var human_defense := not observer.data.timid and (observer.data.diet == DinosaurData.Diet.CARNIVORE or observer.data.territorial)
		check(DinosaurRelations.identity(player) == E.PLAYER and DinosaurTargetUtility.hunt_eligible(observer, player) == human_eligible
			and (DinosaurTargetUtility.intent(observer, player) == I.DEFEND) == human_defense, "%s -> jugador: identidad/caza/defensa" % observer.data.species)
	print("Pares dirigidos de especies: ", pair_checks, " | interacciones con jugador: ", animals.size())

	await reset(6)
	var r := lab.hunter
	var partner := lab.partner
	player.name = "HumanoConNombreDeDinosaurio"
	r.name = "Player"
	var fake := Node3D.new()
	fake.name = "DinosaurioFalso"
	lab.add_child(fake)
	fake.add_to_group("player")
	fake.add_to_group("dinosaurs")
	fake.add_to_group("food")
	lab.move_child(fake, 0)
	r._player = null
	check(DinosaurRelations.identity(r) == E.CARNIVORE and DinosaurRelations.identity(player) == E.PLAYER, "cambiar nombres no modifica identidad")
	check(DinosaurRelations.identity(fake) == E.UNKNOWN and not r._valid(fake) and r.living_dinosaurs().size() == lab.test_dinosaurs.size(), "grupos erróneos no convierten objetos en actores")
	check(DinosaurTargetUtility.intent(r, fake) == I.NONE, "objeto desconocido nunca es objetivo de ataque")
	check(DinosaurRelations.relation(r, partner) == R.ALLY and DinosaurTargetUtility.intent(r, partner) == I.NONE, "miembros de misma especie y manada son aliados")
	var old_pack := lab.defender.data.pack
	lab.defender.data.pack = r.data.pack
	check(not DinosaurRelations.same_pack(r, lab.defender), "mismo identificador de grupo no une especies diferentes")
	lab.defender.data.pack = old_pack
	partner.data.pack = &"rival_test"
	check(DinosaurRelations.relation(r, partner) == R.SAME_SPECIES and DinosaurTargetUtility.intent(r, partner) == I.DEFEND, "congénere externo es rival defensivo, no presa")
	r.set_physics_process(true)
	check(await until(func(): return r._target == partner and r.ai_intent == I.DEFEND, 150), "rival visible activa defensa con física real")
	check(r._player == player, "resuelve jugador por clase aunque haya otro nodo en el grupo")
	partner.data.pack = r.data.pack
	check(await until(func(): return r._target == null and r.ai_intent == I.NONE, 50), "cambio a aliado cancela ataque y limpia objetivo")
	r.set_physics_process(false)
	fake.free()

	# Pausas de conflicto independientes.
	await reset(4)
	r = lab.hunter
	partner = lab.partner
	r._target = player
	r.ai_intent = I.DEFEND
	r._ai_abandon("prueba A")
	r._target = partner
	r.ai_intent = I.DEFEND
	r._ai_abandon("prueba B")
	check(r._ai_ignores(player) and r._ai_ignores(partner), "abandonar segundo conflicto conserva la pausa del primero")
	r._tick_dynamic(6.0)
	check(not r._ai_ignores(player) and not r._ai_ignores(partner) and r.ai_recent_conflicts.is_empty(), "las pausas caducan y se liberan")

	# Receptor de daño: cuerpo, hitbox y pata conservan al agresor real.
	await reset(4)
	r = lab.hunter
	var dispatcher := Weapon.new()
	player.global_position = r.global_position + Vector3(0, 0, -3)
	var hp := r.health
	dispatcher.dispatch_damage(r.get_node("Hitbox"), 2.0, r.global_position + Vector3.UP, Vector3.BACK, player)
	check(r.health < hp and r.ai_attacker == player and DinosaurRelations.relation(r, player) == R.AGGRESSOR, "daño con origen explícito conserva al jugador real")
	var injury: Vector2 = r.leg_injury
	dispatcher.dispatch_damage(r.locomotion.feet[0].hurtboxes[0], 3.0, r.global_position, Vector3.BACK, player)
	check(r.ai_attacker == player and r.leg_injury.x > injury.x, "hitbox de pata conserva agresor y daño localizado")
	r._ai_clear_tracking()
	var unknown := Node3D.new()
	lab.add_child(unknown)
	dispatcher.dispatch_damage(r, 1.0, r.global_position, Vector3.BACK, unknown)
	check(r.ai_attacker == null, "daño de fuente desconocida no se atribuye al jugador")
	unknown.free()
	dispatcher.free()
	r._ai_clear_tracking()
	partner = lab.partner
	r.data.pack = &"prueba_amigos"
	partner.data.pack = r.data.pack
	partner.global_position = r.global_position + Vector3(0, 0, -3)
	r.apply_damage(1.0, r.global_position, Vector3.BACK, partner)
	check(r.ai_attacker == null and r._ai_kind(partner) == I.NONE, "daño accidental de compañero no inicia represalia mutua")

	# Un atacante comprobado físicamente no otorga visión atravesando paredes.
	r.global_position = Vector3(3, 0.08, -3)
	player.global_position = Vector3(-3, 0.08, -3)
	face(r, player.global_position)
	await frames(5)
	r.apply_damage(1.0, r.global_position, Vector3.RIGHT, player)
	check(r.ai_attacker == player and r._ai_score_candidate(player, r.get_eye_position()) == -INF, "agresor conocido tras pared no es objetivo visible")
	player.global_position = r.global_position + Vector3(0, 5.0, -2)
	await frames(4)
	check(not r._can_approach_elevation(player), "jugador elevado sin superficie navegable no se persigue")
	player.global_position.y = 0.08
	check(r._can_approach_elevation(player), "suelo alcanzable conserva persecución posible")

	# Herbívoro huidizo: no da prioridad fija al jugador frente al depredador.
	await reset()
	var timid := lab.alternate
	timid._player = player
	r = lab.hunter
	timid.global_position = Vector3(8, 0.08, 4)
	timid.rotation.y = 0.0
	player.global_position = Vector3(8, 0.08, 0)
	r.global_position = Vector3(10, 0.08, -3)
	await frames(5)
	check(timid._nearby_threat() == r, "huidizo elige depredador visible más peligroso en lugar de jugador")
	r.global_position = Vector3(-8, 0.08, -3)
	await frames(5)
	check(timid._nearby_threat() == player, "huidizo no reacciona al depredador oculto y evita humano visible")

	# Carroña de herbívoro: visible, no viva, no oculta, no del propio grupo.
	await reset()
	r = lab.hunter
	var corpse := lab.alternate
	r.global_position = Vector3(8, 0.08, 4)
	r.hunger = 90.0
	corpse.global_position = Vector3(8, 0.08, 0)
	face(r, corpse.global_position)
	check(not DinosaurRelations.can_scavenge(r, corpse), "herbívoro vivo nunca es cadáver")
	corpse.apply_damage(999.0, corpse.global_position, Vector3.ZERO)
	await frames(5)
	check(DinosaurRelations.identity(corpse) == E.CORPSE and not r._valid(corpse) and DinosaurTargetUtility.intent(r, corpse) == I.NONE, "cadáver no se clasifica como objetivo vivo")
	check(DinosaurRelations.can_scavenge(r, corpse) and r.perception.can_see_corpse(r, r.get_eye_position(), corpse), "cadáver de herbívoro visible se reconoce como comida")
	r.global_position = Vector3(8, 0.08, -3)
	corpse.global_position = Vector3(-8, 0.08, -3)
	face(r, corpse.global_position)
	await frames(5)
	check(not r.perception.can_see_corpse(r, r.get_eye_position(), corpse) and not r._try_eat(), "pared impide descubrir cadáver oculto")
	r.global_position = Vector3(8, 0.08, 4)
	corpse.global_position = Vector3(8, 0.08, 2.5)
	face(r, corpse.global_position)
	await frames(4)
	check(r._try_eat() and r.state == S.EAT and r._food == corpse, "carroña visible inicia alimentación sin objetivo de ataque")
	var hunger_before := r.hunger
	r._think_eat(0.25)
	check(r.hunger < hunger_before, "consumo permitido conserva nutrición")
	# Un obstáculo añadido después de descubrir el cadáver también bloquea
	# la alimentación, incluso cuando está dentro del alcance horizontal.
	var divider := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var wall := BoxShape3D.new()
	wall.size = Vector3(3, 3, 0.2)
	shape.shape = wall
	divider.add_child(shape)
	lab.add_child(divider)
	divider.global_position = Vector3(8, 1.5, 3.25)
	await frames(5)
	var meat_before := corpse.meat
	r._think_eat(0.25)
	check(corpse.meat == meat_before, "obstáculo interpuesto bloquea consumo aunque el cadáver esté cerca")
	for _i in 16:
		r._think_eat(0.25)
		if r.state != S.EAT:
			break
	check(r.state != S.EAT and r._food == null, "abandona carroña que pierde de vista, sin retener referencia")
	divider.free()
	partner = lab.partner
	partner.apply_damage(999.0, partner.global_position, Vector3.ZERO)
	check(not DinosaurRelations.can_scavenge(r, partner), "no consume cadáver de propia especie/manada")
	lab.rival.apply_damage(999.0, lab.rival.global_position, Vector3.ZERO)
	check(not DinosaurRelations.can_scavenge(r, lab.rival), "carroña carnívora deshabilitada por defecto")
	r.data.scavenge_carnivores = true
	check(DinosaurRelations.can_scavenge(r, lab.rival) and not DinosaurRelations.can_scavenge(r, partner), "perfil opcional no habilita canibalismo")
	r._cover_goal = Vector3(1, 2, 3)
	r._cover_found = true
	r._clear_cover()
	check(r._cover_goal == Vector3.ZERO and not r._cover_found and r._cover_time == 0.0, "módulo de cobertura limpia sus variables")

	lab.free()
	await frames(8)
	check(get_nodes_in_group("dinosaurs").is_empty() and get_nodes_in_group("food").is_empty(), "laboratorio libera actores y cadáveres")
	print("Fallos: ", failures)
	quit(1 if failures else 0)
