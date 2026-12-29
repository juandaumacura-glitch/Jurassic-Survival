extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	print(("OK    " if condition else "FALLO ") + message)
	if not condition:
		failures += 1

func _run() -> void:
	var packed := load("res://tests/fixtures/ecosystem_swimming.tscn") as PackedScene
	check(packed != null, "la escena independiente de laboratorio se puede cargar")
	if packed == null:
		quit(1)
		return
	var lab := packed.instantiate() as Fase9Lab
	root.add_child(lab)
	await physics_frame
	await physics_frame
	check(lab.player is PlayerController, "el laboratorio instancia el controlador de jugador")
	check(lab.player.is_in_group("player"), "el jugador se registra para las áreas de agua y la percepción")
	check(lab.water_area is LabWaterArea, "existe un volumen de agua con eventos de entrada y salida")
	check(lab.water_area.surface_y > lab.water_area.bottom_y, "la superficie y el fondo del tanque tienen alturas válidas")
	check(lab.test_dinosaurs.size() >= 9, "el laboratorio contiene muestras de las nueve especies")
	var species: Dictionary = {}
	for dinosaur: Dinosaur in lab.test_dinosaurs:
		species[dinosaur.data.species] = true
	check(species.size() >= 9, "las nueve especies mantienen fichas y dietas diferenciadas")
	check(lab.has_node("Navigation") and (lab.get_node("Navigation") as NavigationRegion3D).navigation_mesh != null,
		"la escena de ensayo incluye navegación para los dinosaurios")
	lab.water_area._on_body_entered(lab.player)
	check(lab.player.is_swimming, "entrar en el volumen del tanque activa natación")
	check(is_equal_approx(lab.player.water_surface_y, lab.water_area.surface_y), "el controlador recibe la cota de agua")
	lab.water_area._on_body_exited(lab.player)
	check(not lab.player.is_swimming, "salir del volumen devuelve el movimiento terrestre")
	lab._reset_test_species()
	check(lab.test_dinosaurs.all(func(animal: Dinosaur) -> bool: return animal.health == animal.max_health),
		"F12 restaura la vida de las muestras del laboratorio")
	lab.queue_free()
	await process_frame
	print("Fallos laboratorio: ", failures)
	quit(1 if failures else 0)
