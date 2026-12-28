extends "res://scripts/world/fase9_lab_core.gd"

## Entorno, terreno y agua del laboratorio.

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.13, 0.28, 0.38)
	sky_material.sky_horizon_color = Color(0.57, 0.66, 0.63)
	sky_material.ground_horizon_color = Color(0.37, 0.43, 0.37)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.65, 0.72, 0.66)
	environment.ambient_light_energy = 0.75
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation = Vector3(-0.92, -0.48, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material

func _add_static_box(node_name: String, box_position: Vector3, box_size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 1
	body.position = box_position
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	collision.shape = shape
	body.add_child(collision)
	var mesh_node := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = box_size
	box_mesh.material = _make_material(color)
	mesh_node.mesh = box_mesh
	body.add_child(mesh_node)
	add_child(body)
	return body

func _build_ground_and_pool() -> void:
	# Suelo seco en cuatro paños, dejando el hueco del tanque de natación.
	_add_static_box("SouthTestYard", Vector3(0, -0.5, 8), Vector3(50, 1, 24), Color(0.25, 0.31, 0.24))
	_add_static_box("NorthTestYard", Vector3(0, -0.5, -31), Vector3(50, 1, 14), Color(0.25, 0.31, 0.24))
	_add_static_box("WestPoolBank", Vector3(-15.5, -0.5, -16), Vector3(19, 1, 20), Color(0.29, 0.34, 0.27))
	_add_static_box("EastPoolBank", Vector3(15.5, -0.5, -16), Vector3(19, 1, 20), Color(0.29, 0.34, 0.27))

	# Fondo, paredes y acceso inclinado del tanque.
	_add_static_box("PoolBottom", Vector3(0, -3.35, -16), Vector3(12, 0.7, 16), Color(0.13, 0.22, 0.22))
	_add_static_box("PoolWallWest", Vector3(-6.2, -1.45, -16), Vector3(0.5, 3.8, 16.5), Color(0.31, 0.35, 0.32))
	_add_static_box("PoolWallEast", Vector3(6.2, -1.45, -16), Vector3(0.5, 3.8, 16.5), Color(0.31, 0.35, 0.32))
	_add_static_box("PoolWallNorth", Vector3(0, -1.45, -24.2), Vector3(12.5, 3.8, 0.5), Color(0.31, 0.35, 0.32))
	_add_static_box("PoolWallSouthLeft", Vector3(-4.85, -1.45, -8.0), Vector3(2.7, 3.8, 0.5), Color(0.31, 0.35, 0.32))
	_add_static_box("PoolWallSouthRight", Vector3(4.85, -1.45, -8.0), Vector3(2.7, 3.8, 0.5), Color(0.31, 0.35, 0.32))

	var ramp := _add_static_box("PoolEntryRamp", Vector3(0, -1.5, -8.7), Vector3(5.6, 0.36, 11.0), Color(0.37, 0.39, 0.31))
	ramp.rotation.x = -atan(3.0 / 11.0)

	# Paso estrecho: el jugador cabe, el radio de navegación de los dinosaurios no.
	_add_static_box("PoolAccessBarrierLeft", Vector3(-1.45, 1.1, -4.1), Vector3(0.8, 2.2, 0.7), Color(0.34, 0.27, 0.17))
	_add_static_box("PoolAccessBarrierRight", Vector3(1.45, 1.1, -4.1), Vector3(0.8, 2.2, 0.7), Color(0.34, 0.27, 0.17))

	_add_lab_sign("ZONA DE AGUA", "Baja por la rampa · WASD nada · Espacio sube · Ctrl bucea", Vector3(0, 2.1, -3.0))
	_add_lab_sign("CAMPO DE OBSERVACION", "Nueve especies · F3 depuración · F12 reiniciar animales", Vector3(0, 2.1, 21.0))

func _build_water_volume() -> void:
	var water_mesh_node := MeshInstance3D.new()
	water_mesh_node.name = "WaterSurface"
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(12.0, 16.0)
	var water_material := ShaderMaterial.new()
	water_material.shader = preload("res://shaders/island_water.gdshader")
	water_mesh.material = water_material
	water_mesh_node.mesh = water_mesh
	water_mesh_node.position = Vector3(0, WATER_SURFACE, -16)
	water_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mesh_node)

	var area := Area3D.new()
	area.name = "WaterArea"
	area.set_script(WATER_AREA_SCRIPT)
	area.position = Vector3(0, -1.05, -16)
	var volume_shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(12.0, 4.3, 16.0)
	volume_shape.shape = volume
	area.add_child(volume_shape)
	add_child(area)
	water_area = area as LabWaterArea
	water_area.surface_y = WATER_SURFACE
	water_area.bottom_y = WATER_BOTTOM

func _add_lab_sign(title_text: String, subtitle_text: String, label_position: Vector3) -> void:
	var label := Label3D.new()
	label.text = title_text + "\n" + subtitle_text
	label.position = label_position
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 36
	label.outline_size = 8
	label.modulate = Color(0.96, 0.94, 0.81)
	label.pixel_size = 0.008
	add_child(label)
