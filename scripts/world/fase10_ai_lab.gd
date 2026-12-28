extends "res://scripts/world/fase9_lab_interface.gd"
class_name DynamicAILab

## Patio independiente: pared opaca y situaciones controlables.
var scenario := 1
var hunter: Dinosaur
var alternate: Dinosaur
var partner: Dinosaur
var defender: Dinosaur
var rival: Dinosaur
var status_label: Label
var status_timer := 0.0

func _ready() -> void:
	_build_environment()
	_add_static_box("Ground", Vector3(0, -0.5, 0), Vector3(64, 1, 56), Color(0.24, 0.32, 0.24))
	_add_static_box("CoverWall", Vector3(0, 1.7, -3), Vector3(1.0, 3.4, 10.0), Color(0.36, 0.40, 0.36))
	_add_static_box("WestWall", Vector3(-31, 1.5, 0), Vector3(1, 3, 56), Color(0.29, 0.35, 0.29))
	_add_static_box("EastWall", Vector3(31, 1.5, 0), Vector3(1, 3, 56), Color(0.29, 0.35, 0.29))
	_add_static_box("NorthWall", Vector3(0, 1.5, -27), Vector3(64, 3, 1), Color(0.29, 0.35, 0.29))
	_add_static_box("SouthWall", Vector3(0, 1.5, 27), Vector3(64, 3, 1), Color(0.29, 0.35, 0.29))
	_add_lab_sign("COBERTURA", "Oculta al jugador; rodea los extremos", Vector3(0, 3.7, -3))
	_build_navigation()
	_spawn_player()
	player.survival_enabled = true
	await get_tree().physics_frame
	_add_day_night_and_locomotion_lab()
	_build_guide()
	_add_status_panel()
	_set_scenario(1)
	print("Laboratorio 10.2.2: IA y defensa natural activas.")

func _animal(node_name: String, profile: DinosaurData, pos: Vector3) -> Dinosaur:
	var animal := DINO_SCENE.instantiate() as Dinosaur
	animal.name = node_name
	animal.data = profile.duplicate(true) as DinosaurData
	animal.dynamic_ai = true
	animal.advanced_ecology = true
	animal.wander_radius = 10.0
	animal.position = pos
	animal.rng.seed = abs(node_name.hash())
	add_child(animal)
	test_dinosaurs.append(animal)
	return animal

func _spawn_test_species() -> void:
	hunter = _animal("Cazador", RAPTOR, Vector3(8, 0.08, 4))
	hunter.state_changed.connect(_log_actor_state.bind(hunter))
	alternate = _animal("Presa", GALLI, Vector3(-22, 0.08, 20))
	partner = _animal("Companero", RAPTOR, Vector3(22, 0.08, 20))
	defender = _animal("Defensor", TRIKE, Vector3(-23, 0.08, -20))
	defender.state_changed.connect(_log_actor_state.bind(defender))
	rival = _animal("Dominante", TREX, Vector3(24, 0.08, -20))
	for animal in test_dinosaurs:
		animal.data.hunts_player = false
		animal.hunger = 20.0

func _log_actor_state(previous: Dinosaur.State, current: Dinosaur.State, actor: Dinosaur) -> void:
	print("[JURASSIC][AI_LAB] %s: %s -> %s | %s | %s" % [
		actor.name, Dinosaur.State.keys()[previous], Dinosaur.State.keys()[current], actor.ai_reason, DinosaurTargetUtility.Intent.keys()[actor.ai_intent]])

func _build_guide() -> void:
	super._build_guide()
	guide_label.position = Vector2(24, 112)
	guide_label.text = "IA NATURAL 10.2.2\n1 persecución · 2 presa alternativa · 3 defensa y rival\n4 saciar cazador · 5 cansar cazador · 6 habilitar caza humana\n7 acercar presa herida · 8 ocultar jugador\n9 carnívoro saciado · 0 herbívoro territorial\nR relación de manada · T alternar aliado/rival\nF3 IA · F12 reiniciar · H supervivencia"

func _add_status_panel() -> void:
	status_label = Label.new()
	status_label.position = Vector2(24, 288)
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_outline_color", Color.BLACK)
	status_label.add_theme_constant_override("outline_size", 5)
	guide_label.get_parent().add_child(status_label)

func _physics_process(delta: float) -> void:
	status_timer -= delta
	if status_timer > 0.0 or not is_instance_valid(hunter) or not is_instance_valid(status_label):
		return
	status_timer = 0.25
	var actor := defender if scenario == 5 else hunter
	if not is_instance_valid(actor):
		return
	status_label.text = "Actor: %s | %s | objetivo: %s\n%s | intención %s\nPrioridad %.0f · hambre %.0f · resistencia %.0f · rutas fallidas %d" % [
		actor.name, Dinosaur.State.keys()[actor.state],
		String(actor._target.name) if actor._valid(actor._target) else "-",
		actor.ai_reason, DinosaurTargetUtility.Intent.keys()[actor.ai_intent], actor.ai_score, actor.hunger, actor.stamina, actor.nav_failures]
	status_label.text += "\nRelación: " + DinosaurRelations.describe(actor, actor._food if actor.state == Dinosaur.State.EAT else actor._target)
	if scenario == 6 and is_instance_valid(partner):
		status_label.text += "\nCompañero: " + DinosaurRelations.describe(actor, partner)

func _set_scenario(number: int) -> void:
	scenario = number
	# Escenarios desde cero: sin memoria residual, cadáveres ni objetivos antiguos.
	_reset_test_species()
	player._respawn()
	player.respawn_protection = 0.0
	player.global_position = Vector3(8, 0.08, -6)
	player.velocity = Vector3.ZERO
	player.rotation.y = PI
	hunter.hunger = 85.0
	hunter.data.hunts_player = true
	hunter.rotation.y = 0.0
	partner.rotation.y = 0.0
	if number == 2:
		alternate.global_position = Vector3(11, 0.08, -2)
		alternate.health *= 0.45
		alternate.leg_injury.x = 0.55
		partner.global_position = Vector3(13, 0.08, 8)
		partner.hunger = 85.0
	elif number == 3:
		hunter.data.hunts_player = false
		hunter.global_position = Vector3(-10, 0.08, 7)
		hunter.rotation.y = PI
		defender.global_position = Vector3(-10, 0.08, 14)
		defender.territory_center = defender.global_position
		defender.rotation.y = 0.0
		rival.global_position = Vector3(-19, 0.08, 12)
		rival.hunger = 80.0
		rival.rotation.y = -PI / 2.0
	if number == 4:
		hunter.hunger = 0.0
		hunter.data.hunger_rate = 0.0
		hunter.data.pack = &""
		player.global_position = Vector3(8, 0.08, -2)
	elif number == 5:
		hunter.data.hunts_player = false
		hunter.hunger = 0.0
		defender.global_position = Vector3(8, 0.08, 4)
		defender.rotation.y = 0.0
		defender.hunger = 0.0
		defender.data.hunger_rate = 0.0
		hunter.global_position = Vector3(-22, 0.08, 15)
		player.global_position = Vector3(8, 0.08, -2)
	elif number == 6:
		hunter.hunger = 0.0
		hunter.data.hunger_rate = 0.0
		hunter.data.hunts_player = false
		partner.hunger = 0.0
		partner.data.hunger_rate = 0.0
		partner.global_position = Vector3(8, 0.08, 0)
		partner.rotation.y = PI
		# Ambos permanecen en posiciones de prueba; giran y atacan
		# normalmente si se cambia la relación, sin modificar la isla.
		hunter.walk_speed = 0.0
		partner.walk_speed = 0.0
		hunter._rest_time = 999.0
		partner._rest_time = 999.0
		player.global_position = Vector3(8, 0.08, -9)
	for animal in test_dinosaurs:
		animal.home = animal.global_position
		animal.territory_center = animal.global_position
	print("Laboratorio IA: escenario ", number)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or not is_instance_valid(hunter):
		return
	match event.physical_keycode:
		KEY_1: _set_scenario(1)
		KEY_2: _set_scenario(2)
		KEY_3: _set_scenario(3)
		KEY_9: _set_scenario(4)
		KEY_0: _set_scenario(5)
		KEY_R: _set_scenario(6)
		KEY_T:
			if scenario == 6 and is_instance_valid(partner):
				partner.data.pack = &"rival_prueba" if partner.data.pack == hunter.data.pack else hunter.data.pack
				print("Relación de manada: ", DinosaurRelations.describe(hunter, partner))
		KEY_4:
			hunter.hunger = 0.0
			partner.hunger = 0.0
		KEY_5: hunter.stamina = 0.0
		KEY_7:
			if alternate.is_targetable():
				var forward := -hunter.global_basis.z
				var candidate := hunter.global_position + forward * 6.0
				var map := get_world_3d().navigation_map
				if NavigationServer3D.map_get_iteration_id(map) > 0:
					candidate = NavigationServer3D.map_get_closest_point(map, candidate) + Vector3.UP * 0.08
				if candidate.distance_to(hunter.global_position) < 2.5:
					return
				alternate.global_position = candidate
				alternate.velocity = Vector3.ZERO
				alternate.health = maxf(alternate.max_health * 0.4, 1.0)
				alternate.leg_injury.x = 0.55
		KEY_8:
			player.global_position = Vector3(-8 if hunter.global_position.x > 0 else 8, 0.08, -5)
			player.velocity = Vector3.ZERO
		KEY_6:
			hunter.data.hunts_player = not hunter.data.hunts_player
			print("Caza humana: ", hunter.data.hunts_player)
		_:
			if event.keycode == KEY_F12:
				_set_scenario(scenario)
				get_viewport().set_input_as_handled()
			return
	get_viewport().set_input_as_handled()
