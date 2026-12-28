extends "res://scripts/world/fase9_lab_environment.gd"

## Navegación y población de pruebas.

func _build_navigation() -> void:
	var navigation := NavigationRegion3D.new()
	navigation.name = "Navigation"
	navigation.set_script(NAVIGATION_SCRIPT)
	add_child(navigation)

func _spawn_player() -> void:
	var player_instance := PLAYER_SCENE.instantiate() as PlayerController
	if player_instance == null:
		push_error("[JURASSIC][LAB_POPULATION] No se pudo instanciar el jugador del laboratorio.")
		return
	player = player_instance
	player.name = "Player"
	player.position = Vector3(0, 0.08, 3.0)
	add_child(player)

func _spawn_test_species() -> void:
	var entries: Array[Dictionary] = [
		{"name": "RaptorLab1", "data": RAPTOR, "position": Vector3(-12, 0.08, 10)},
		{"name": "RaptorLab2", "data": RAPTOR, "position": Vector3(-14, 0.08, 12)},
		{"name": "DilophosaurusLab", "data": DILO, "position": Vector3(-17, 0.08, 20)},
		{"name": "TyrannosaurusLab", "data": TREX, "position": Vector3(18, 0.08, 16)},
		{"name": "TriceratopsLab", "data": TRIKE, "position": Vector3(9, 0.08, 14)},
		{"name": "StegosaurusLab", "data": STEGO, "position": Vector3(13, 0.08, 17.5)},
		{"name": "ParasaurolophusLab", "data": PARA, "position": Vector3(-4, 0.08, 13)},
		{"name": "AllosaurusLab", "data": ALLO, "position": Vector3(4, 0.08, 17.5)},
		{"name": "GallimimusLab", "data": GALLI, "position": Vector3(-9, 0.08, 17.0)},
		{"name": "AnkylosaurusLab", "data": ANKY, "position": Vector3(4, 0.08, 11)}
	]
	for entry: Dictionary in entries:
		var species_name := str(entry.get("name", "DinosaurioLabSinNombre"))
		var base_data := entry.get("data") as DinosaurData
		if base_data == null:
			push_error("[JURASSIC][LAB_POPULATION] Ficha de especie inválida para '%s'." % species_name)
			continue
		var dinosaur_instance := DINO_SCENE.instantiate()
		if dinosaur_instance == null:
			push_error("[JURASSIC][LAB_POPULATION] No se pudo instanciar la escena de dinosaurio para '%s'." % species_name)
			continue
		var dinosaur := dinosaur_instance as Dinosaur
		if dinosaur == null:
			push_error("[JURASSIC][LAB_POPULATION] La escena de '%s' no tiene un script Dinosaur válido." % species_name)
			dinosaur_instance.queue_free()
			continue
		dinosaur.name = species_name
		var species_data := base_data.duplicate(true) as DinosaurData
		if species_data == null:
			push_error("[JURASSIC][LAB_POPULATION] No se pudo duplicar la ficha de '%s'." % species_name)
			dinosaur.queue_free()
			continue
		# El laboratorio aísla el ecosistema: los carnívoros cazan dinosaurios,
		# no al jugador que está probando el tanque de agua.
		if species_data.diet == DinosaurData.Diet.CARNIVORE:
			species_data.hunts_player = false
			dinosaur.hunger = 100.0
		dinosaur.data = species_data
		dinosaur.advanced_ecology = true
		dinosaur.wander_radius = 12.0
		dinosaur.position = entry.position
		add_child(dinosaur)
		test_dinosaurs.append(dinosaur)

