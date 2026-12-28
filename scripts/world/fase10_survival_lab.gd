extends "res://scripts/world/fase9_lab_interface.gd"
class_name SurvivalLab

const ITEM_SCENES: Array[PackedScene] = [
	preload("res://scenes/items/water.tscn"), preload("res://scenes/items/bread.tscn"),
	preload("res://scenes/items/tuna.tscn"), preload("res://scenes/items/bandage.tscn")
]
var supply_items: Array[PhysicalConsumable] = []

func _ready() -> void:
	_build_environment()
	_build_ground_and_pool()
	_add_static_box("Supplies", Vector3(-3, 0.43, 0.5), Vector3(3.2, 0.86, 0.85), Color(0.35, 0.29, 0.21))
	_add_lab_sign("SUMINISTROS", "E agarrar · clic consumir · H pulso", Vector3(-3, 2.0, 0.5))
	_add_static_box("FallPlatform", Vector3(7.5, 3.0, 2), Vector3(2.3, 6.0, 2.3), Color(0.38, 0.37, 0.33))
	_build_water_volume()
	_build_navigation()
	_spawn_player()
	if is_instance_valid(player):
		player.survival_enabled = true
	_spawn_supplies()
	await get_tree().physics_frame
	_spawn_test_species()
	_add_day_night_and_locomotion_lab()
	_build_guide()
	print("Laboratorio Fase 10.1: supervivencia activa.")

func _add_lab_sign(title_text: String, subtitle_text: String, label_position: Vector3) -> void:
	if title_text == "CAMPO DE OBSERVACION":
		super._add_lab_sign("CAMPO DE OBSERVACIÓN", "Raptor de prueba · F12 restablecer", label_position)
	else:
		super._add_lab_sign(title_text, subtitle_text, label_position)

func _spawn_test_species() -> void:
	var raptor := DINO_SCENE.instantiate() as Dinosaur
	raptor.name = "RaptorSurvival"
	raptor.data = RAPTOR.duplicate(true) as DinosaurData
	raptor.data.hunts_player = false
	raptor.advanced_ecology = true
	raptor.wander_radius = 8.0
	raptor.position = Vector3(-12, 0.08, 16)
	add_child(raptor)
	test_dinosaurs.append(raptor)

func _spawn_supplies() -> void:
	for i in ITEM_SCENES.size():
		var item := ITEM_SCENES[i].instantiate() as PhysicalConsumable
		item.position = Vector3(-4.1 + float(i) * 0.74, 1.12, 0.5)
		item.name = "Supply%d" % i
		add_child(item)
		supply_items.append(item)

func _build_guide() -> void:
	super._build_guide()
	guide_label.position = Vector2(24, 100)
	guide_label.text = "LABORATORIO 10.1 · H estado · E agarrar · clic consumir\n1 herida leve · 2 lesión pierna · 3 reducir necesidades · 4 caída\n5 alternar caza del jugador · F3 depuración · F12 reiniciar pruebas"

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or not is_instance_valid(player):
		return
	match event.physical_keycode:
		KEY_1:
			player.respawn_protection = 0.0
			player.take_damage(20.0)
		KEY_2:
			player.respawn_protection = 0.0
			player.take_damage(28.0, &"left_leg")
		KEY_3:
			player.vitals.hydration = 25.0
			player.vitals.nutrition = 25.0
			player.vitals.energy = 35.0
			player.vitals.stamina = 20.0
		KEY_4:
			player.respawn_protection = 0.0
			player.global_position = Vector3(5, 8, 2)
			player.velocity = Vector3.ZERO
		KEY_5:
			if not test_dinosaurs.is_empty() and is_instance_valid(test_dinosaurs[0]):
				var dino := test_dinosaurs[0]
				dino.data.hunts_player = not dino.data.hunts_player
				print("Raptor caza al jugador: ", dino.data.hunts_player)
		_:
			if event.keycode == KEY_F12:
				_reset_survival_lab()
				get_viewport().set_input_as_handled()
			return
	get_viewport().set_input_as_handled()

func _reset_survival_lab() -> void:
	player._respawn()
	_reset_test_species()
	for item in supply_items:
		if is_instance_valid(item):
			remove_child(item)
			item.queue_free()
	supply_items.clear()
	_spawn_supplies()
	print("Laboratorio 10.1: jugador y suministros restablecidos.")
