extends "res://scripts/world/island_core.gd"

## Atmósfera, campamento y utilidades de construcción.

func _build_atmosphere() -> void:
	var env_node := WorldEnvironment.new()
	env_node.name="WorldEnvironment"
	var env := Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky := Sky.new()
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky_material=ProceduralSkyMaterial.new()
	sky_material.sky_top_color=Color(0.20,0.43,0.58)
	sky_material.sky_horizon_color=Color(0.73,0.81,0.75)
	sky_material.ground_horizon_color=Color(0.61,0.70,0.64)
	sky_material.ground_bottom_color=Color(0.15,0.24,0.23)
	sky_material.sun_angle_max=15.0
	sky.sky_material=sky_material
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(0.67,0.76,0.70)
	env.ambient_light_energy=0.7
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=28.0
	env.fog_depth_end=180.0
	env.fog_density=0.36
	env.fog_light_color=Color(0.56,0.65,0.61)
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env_node.environment=env
	add_child(env_node)
	var sun:=DirectionalLight3D.new()
	sun.name="Sun"
	sun.rotation=Vector3(-0.95,-0.4,0)
	sun.light_color=Color(1.0,0.92,0.75)
	sun.light_energy=1.2
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=90.0
	add_child(sun)
	var water:=MeshInstance3D.new()
	water.name="OceanAndLagoon"
	var plane:=PlaneMesh.new()
	plane.size=Vector2(700,700)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/island_water.gdshader")
	plane.material=mat
	water.mesh=plane
	water.position.y=IslandTerrain.WATER_Y
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func _box(name_hint: String,p: Vector3,size: Vector3,tint: Color,collision := true) -> Node3D:
	var root_node: Node3D
	if collision:
		var body:=StaticBody3D.new()
		body.collision_layer=1
		body.collision_mask=0
		root_node=body
		var col:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=size
		col.shape=shape
		body.add_child(col)
		var radius:=Vector2(size.x,size.z).length()*0.5
		foliage.obstacles.append({"position":p-Vector3.UP*size.y*0.5,"radius":radius,"height":size.y})
	else:
		root_node=Node3D.new()
	root_node.name=name_hint
	root_node.position=p
	var v:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=0.91
	mesh.material=mat
	v.mesh=mesh
	root_node.add_child(v)
	add_child(root_node)
	return root_node

func _sign(where: Vector2,title: String,subtitle: String) -> void:
	var p:=terrain.ground_point(where)
	_box("Signpost",p+Vector3.UP*0.65,Vector3(0.14,1.3,0.14),Color(0.32,0.23,0.13))
	var label:=Label3D.new()
	label.text=title+"\n"+subtitle
	label.position=p+Vector3.UP*1.7
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=54
	label.outline_size=9
	label.modulate=Color(0.97,0.92,0.76)
	label.pixel_size=0.006
	add_child(label)

func _build_camp() -> void:
	var p:=terrain.ground_point(IslandTerrain.CAMP)
	# Pequeño refugio original, banco bajo con equipo, y señales.
	var bench:=p+Vector3(-3.1,0.48,-3.0)
	_box("SupplyBench",bench,Vector3(3.0,0.88,1.2),Color(0.38,0.31,0.21))
	var second:=p+Vector3(3.0,0.48,-3.0)
	_box("SupplyBenchEast",second,Vector3(3.0,0.88,1.2),Color(0.30,0.34,0.28))
	for x in [-5.3,-1.5]:
		for z in [-4.3,-1.7]:
			_box("ShelterPost",p+Vector3(x,1.4,z),Vector3(0.16,2.8,0.16),Color(0.34,0.27,0.18))
	var roof:=_box("ShelterRoof",p+Vector3(-3.4,2.83,-3.0),Vector3(4.3,0.17,3.2),Color(0.28,0.38,0.28),false)
	roof.rotation.z=0.09
	_spawn_prop(preload("res://scenes/weapons/rifle.tscn"),bench+Vector3(-0.88,0.61,0),PI*0.5,"Rifle")
	_spawn_prop(preload("res://scenes/weapons/club.tscn"),bench+Vector3(0.69,0.61,0),PI*0.5,"Club")
	_spawn_prop(preload("res://scenes/weapons/pulse_compact.tscn"),second+Vector3(-0.88,0.61,0),0,"PulseCompact")
	_spawn_prop(preload("res://scenes/weapons/impact_projector.tscn"),second+Vector3(0.0,0.61,0),0,"ImpactProjector")
	_spawn_prop(preload("res://scenes/weapons/rescue_bar.tscn"),second+Vector3(0.88,0.61,0),0,"RescueBar")
	_sign(IslandTerrain.CAMP+Vector2(2.7,-5),"ISLA BRUMA","Norte: bosque · Laguna al este")
	_sign(IslandTerrain.FOREST+Vector2(3,0),"Bosque de Palmas","Este: laguna · Oeste: mirador")
	_sign(Vector2(34,13),"Laguna del Silencio","Orillas poco profundas")
	_sign(IslandTerrain.LOOKOUT+Vector2(2,0),"Mirador de Piedra","Cabo norte por el sendero")
	_sign(IslandTerrain.NORTH+Vector2(2,0),"Cabo norte","Fin del sendero")
	_spawn_prop(preload("res://scenes/objects/meat.tscn"),terrain.ground_point(Vector2(26,-16),0.65),0,"MeatLagoon")

func _spawn_prop(scene: PackedScene,p: Vector3,yaw:float,node_name:String) -> void:
	var item:=scene.instantiate() as Node3D
	item.name=node_name
	item.position=p
	item.rotation.y=yaw
	add_child(item)

