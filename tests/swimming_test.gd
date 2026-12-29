extends SceneTree

var failures := 0
var island: IslandWorld

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	island = (load("res://tests/fixtures/island_base.tscn") as PackedScene).instantiate() as IslandWorld
	root.add_child(island)
	await frames(30)
	var player := island.player
	var lagoon := IslandTerrain.LAGOON
	player.global_position = island.terrain.ground_point(lagoon, 0.05)
	player.velocity = Vector3.ZERO
	island._update_water()
	check(player.is_swimming, "la entrada a la laguna activa el modo de natación")
	await frames(120)
	var surface_y := player.global_position.y
	check(surface_y > island.terrain.height_at(lagoon.x, lagoon.y) + 0.35 and surface_y < IslandTerrain.WATER_Y,
		"la flotación estabiliza al jugador entre el lecho y la superficie")
	check(player.camera.global_position.y < IslandTerrain.WATER_Y and island.underwater_overlay.visible,
		"la cámara queda bajo la superficie y activa el filtro visual submarino")
	Input.action_press("crouch")
	await frames(90)
	Input.action_release("crouch")
	var dive_y := player.global_position.y
	check(dive_y < surface_y - 0.18, "Ctrl permite sumergirse sin atravesar el fondo")
	Input.action_press("jump")
	await frames(90)
	Input.action_release("jump")
	check(player.global_position.y > dive_y + 0.18, "Espacio permite volver hacia la superficie")
	player.global_position = island.terrain.ground_point(IslandTerrain.CAMP, 0.1)
	player.velocity = Vector3.ZERO
	island._update_water()
	await frames(45)
	check(not player.is_swimming and player.is_on_floor(), "al salir del agua recupera la locomoción terrestre")
	print("Fallos: ", failures)
	quit(1 if failures else 0)
