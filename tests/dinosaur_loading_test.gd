extends SceneTree

## Reproduce y detectar errores de carga/instanciación del dinosaurio y población.

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	print(("OK    " if condition else "FALLO ") + message)
	if not condition:
		failures += 1

func _run() -> void:
	var data := load("res://resources/dinosaurs/raptor.tres") as DinosaurData
	check(data != null, "ficha de raptor carga")
	var dinosaur_scene := load("res://scenes/creatures/dinosaur.tscn") as PackedScene
	check(dinosaur_scene != null, "escena de dinosaurio carga")
	if data == null or dinosaur_scene == null:
		quit(1)
		return

	var instance := dinosaur_scene.instantiate()
	check(instance != null, "PackedScene de dinosaurio se instancia")
	var dinosaur := instance as Dinosaur
	check(dinosaur != null, "script Dinosaur se resuelve y se aplica")
	if dinosaur == null:
		if is_instance_valid(instance):
			instance.free()
		quit(1)
		return

	dinosaur.data = data.duplicate(true) as DinosaurData
	root.add_child(dinosaur)
	await process_frame
	var rig := dinosaur.locomotion as Node
	check(rig != null, "rig procedural se crea en _ready")
	if rig != null:
		check(rig.has_method("setup"), "interfaz de configuración de locomoción disponible")
		check(rig.has_method("tick"), "interfaz de actualización de locomoción disponible")
	check(dinosaur.max_health == data.max_health, "la ficha aplica sus estadísticas")
	dinosaur.queue_free()
	await process_frame

	var island_scene := load("res://tests/fixtures/island_base.tscn") as PackedScene
	check(island_scene != null, "escena Isla Bruma carga")
	if island_scene != null:
		var island := island_scene.instantiate() as IslandWorld
		check(island != null, "escena Isla Bruma se instancia")
		if island != null:
			root.add_child(island)
			for _frame in 30:
				await physics_frame
			var spawned := get_nodes_in_group("dinosaurs").size()
			check(spawned == 18, "se crean los 18 dinosaurios de la isla (encontrados: %d)" % spawned)
			check(island.get_node_or_null("RaptorBruma1") is Dinosaur, "se crea el primer raptor de Bruma")
			check(island.get_node_or_null("TyrannosaurusCentro") is Dinosaur, "se crea el T. rex")
			check(island.get_node_or_null("AnkylosaurusPradera1") is Dinosaur, "se crea el ankylosaurus")
			island.queue_free()
			await process_frame

	print("Fallos carga dinosaurios: ", failures)
	quit(1 if failures else 0)
