extends "res://scripts/world/island_runtime.gd"
class_name IslandWorld

func _ready() -> void:
	var start_ms := Time.get_ticks_msec()
	_build_atmosphere()
	terrain=IslandTerrain.new()
	terrain.name="Terrain"
	add_child(terrain)
	terrain.build(island_seed)
	var protected_points: Array[Vector2] = []
	for l in landmarks:
		protected_points.append(l.point)
	for spawn in spawns:
		protected_points.append(spawn.point)
	foliage=IslandFoliage.new()
	foliage.name="Vegetation"
	add_child(foliage)
	foliage.build(terrain,island_seed,protected_points,vegetation_density)
	_build_camp()
	_build_navigation()
	_spawn_actors()
	lab=Node3D.new()
	lab.name="Lab"
	lab.set_script(LAB)
	add_child(lab)
	_build_ui()
	print("Jurassic Survival Fase 9 — Isla Bruma. ",foliage.counts," | generación ",Time.get_ticks_msec()-start_ms," ms")

