extends SceneTree

## Ensayo de integración, no benchmark de GPU. 60 pasos por segundo simulado.
var failures := 0
const FRAMES_PER_SCENE := 2400

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	print(("OK    " if condition else "FALLO ") + message)
	if not condition:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func verify_actors(player: PlayerController, count: int) -> bool:
	if not player.global_transform.is_finite() or not player.velocity.is_finite() or player.health < 0.0 or player.health > player.MAX_HEALTH:
		return false
	var animals := get_nodes_in_group("dinosaurs")
	if animals.size() != count:
		return false
	for dino: Dinosaur in animals:
		if not dino.global_transform.is_finite() or not dino.model.global_transform.is_finite() or not dino.velocity.is_finite():
			return false
		if dino.health < 0.0 or dino.health > dino.max_health or dino.hunger < 0.0 or dino.hunger > 100.0 or dino.stamina < 0.0 or dino.stamina > 100.0:
			return false
		if dino.state == Dinosaur.State.DEAD and (dino.is_targetable() or dino.is_in_group("listeners") or dino.collision_layer != 0):
			return false
		for foot in dino.locomotion.feet:
			if not foot.point.is_finite() or not foot.normal.is_finite():
				return false
	return true

func _run() -> void:
	var lab := (load("res://tests/fixtures/ecosystem_swimming.tscn") as PackedScene).instantiate() as Fase9Lab
	root.add_child(lab)
	await frames(20)
	var valid := true
	var started := Time.get_ticks_msec()
	for i in FRAMES_PER_SCENE:
		if i % 300 == 0:
			lab.player.global_position = Vector3(0, 0.1, 3) if i % 600 == 0 else Vector3(0, -1, -17)
			lab.player.velocity = Vector3.ZERO
			call_group("dinosaurs", "set_debug", i % 600 == 0)
		if i in [600, 1200, 1800]:
			lab._reset_test_species()
		await physics_frame
		if i % 30 == 0:
			valid = verify_actors(lab.player, 10) and valid
	check(valid, "40 s simulados en laboratorio: 10 animales, agua, F3 y reinicios sin estados inválidos")
	print("Laboratorio: ", Time.get_ticks_msec() - started, " ms de pared (sin render)")
	lab.queue_free()
	await frames(5)
	check(get_nodes_in_group("dinosaurs").is_empty() and get_nodes_in_group("player").is_empty(), "al cerrar laboratorio no quedan actores registrados")
	var island := (load("res://tests/fixtures/island_base.tscn") as PackedScene).instantiate() as IslandWorld
	root.add_child(island)
	await frames(20)
	started = Time.get_ticks_msec()
	valid = true
	var spots: Array[Vector2] = [IslandTerrain.CAMP, IslandTerrain.LAGOON, IslandTerrain.NORTH, IslandTerrain.FOREST]
	for i in FRAMES_PER_SCENE:
		if i % 400 == 0:
			var spot := spots[int(float(i) / 400.0) % spots.size()]
			island.player.global_position = island.terrain.ground_point(spot, 0.1)
			island.player.velocity = Vector3.ZERO
			call_group("dinosaurs", "set_debug", i % 800 == 0)
		if i == 800:
			island.player.take_damage(30)
		if i == 1600:
			island.lab.clock = 0.8
		await physics_frame
		if i % 30 == 0:
			valid = verify_actors(island.player, 18) and valid
	check(valid, "40 s simulados en isla: 18 animales, lesiones, agua, día/noche y poses válidas")
	print("Isla: ", Time.get_ticks_msec() - started, " ms de pared (sin render)")
	island.queue_free()
	await frames(5)
	check(get_nodes_in_group("dinosaurs").is_empty() and get_nodes_in_group("player").is_empty(), "al cerrar la isla no quedan actores registrados")
	print("Fallos de estabilidad: ", failures)
	quit(1 if failures else 0)
