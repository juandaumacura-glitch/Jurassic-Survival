extends "res://scripts/world/island_environment.gd"

## Navegación y población de la isla.

func _build_navigation() -> void:
	var mesh:=NavigationMesh.new()
	mesh.cell_size=0.5
	mesh.cell_height=0.25
	mesh.agent_radius=1.0
	mesh.agent_height=2.0
	mesh.agent_max_climb=0.5
	mesh.agent_max_slope=40.0
	var source:=NavigationMeshSourceGeometryData3D.new()
	source.add_faces(terrain.land_faces,Transform3D.IDENTITY)
	for ob in foliage.obstacles:
		var outline:=PackedVector3Array()
		var p:Vector3=ob.position
		var radius:float=ob.radius
		for i in 8:
			var angle:=TAU*float(i)/8
			outline.append(Vector3(p.x+cos(angle)*radius,0,p.z+sin(angle)*radius))
		source.add_projected_obstruction(outline,p.y-0.4,ob.height+0.8,false)
	NavigationServer3D.bake_from_source_geometry_data(mesh,source)
	region=NavigationRegion3D.new()
	region.name="IslandNavigation"
	region.navigation_mesh=mesh
	add_child(region)

func _spawn_actors() -> void:
	var player_instance := PLAYER.instantiate() as PlayerController
	if player_instance == null:
		push_error("[JURASSIC][ISLAND_POPULATION] No se pudo instanciar scenes/player.tscn como PlayerController.")
		return
	player = player_instance
	player.name = "Player"
	player.position = terrain.ground_point(IslandTerrain.CAMP, 0.10)
	add_child(player)
	latest_dry = player.global_position

	for info: Dictionary in spawns:
		var spawn_name := str(info.get("name", "DinosaurioSinNombre"))
		var base_data := info.get("data") as DinosaurData
		if base_data == null:
			push_error("[JURASSIC][ISLAND_POPULATION] La ficha de especie falta o no es válida para '%s'." % spawn_name)
			continue

		var instance := DINO.instantiate()
		if instance == null:
			push_error("[JURASSIC][ISLAND_POPULATION] No se pudo instanciar scenes/creatures/dinosaur.tscn para '%s'. Revisa la carga del script Dinosaur." % spawn_name)
			continue
		var dino := instance as Dinosaur
		if dino == null:
			push_error("[JURASSIC][ISLAND_POPULATION] La escena de '%s' no tiene un script Dinosaur válido." % spawn_name)
			instance.queue_free()
			continue

		dino.name = spawn_name
		# Cada ejemplar recibe su propia ficha para permitir manadas y ajustes
		# individuales sin modificar el recurso compartido de toda la especie.
		var species_data := base_data.duplicate(true) as DinosaurData
		if species_data == null:
			push_error("[JURASSIC][ISLAND_POPULATION] No se pudo duplicar la ficha de especie para '%s'." % spawn_name)
			dino.queue_free()
			continue
		if info.has("pack_override"):
			species_data.pack = StringName(info["pack_override"])
		dino.data = species_data
		dino.advanced_ecology = true
		dino.dynamic_ai = dynamic_ecosystem
		if dynamic_ecosystem:
			dino.hunger = 30.0 + float(abs(spawn_name.hash()) % 55)
		dino.wander_radius = 15.0
		dino.position = terrain.ground_point(info.get("point", Vector2.ZERO), 0.10)
		dino.rotation.y = float(spawn_name.hash() % 360) * PI / 180.0
		add_child(dino)
