extends Node3D
class_name IslandFoliage
## Instancias agrupadas espacialmente (MultiMesh), colisión solo para obstáculos
## físicos y volúmenes independientes de ocultación para arbustos.
const CHUNK := 24.0
const COVER_LAYER := 4
var terrain: IslandTerrain
var rng := RandomNumberGenerator.new()
var meshes: Dictionary = {}
var batches: Dictionary = {}
var obstacles: Array[Dictionary] = []
var tree_points: Array[Vector2] = []
var cover_points: Array[Vector3] = []
var counts := {"trees":0,"rocks":0,"bushes":0,"ferns":0,"grass":0,"instances":0,"batches":0}
var reserved: Array[Vector2] = []

func _mat(c: Color, double_side := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.94
	if double_side:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _sphere(color: Color) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 8
	s.rings = 4
	s.material = _mat(color)
	return s

func _trunk() -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.5
	mesh.bottom_radius = 0.78
	mesh.height = 1.0
	mesh.radial_segments = 7
	mesh.rings = 1
	mesh.material = _mat(Color(0.43,0.30,0.17))
	return mesh

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	for p in [a,b,c]:
		st.set_color(tint)
		st.add_vertex(p)

func _fronds(is_palm: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 9 if is_palm else 7
	var length := 2.3 if is_palm else 0.95
	for i in n:
		var angle := float(i)*TAU/n
		var dir := Vector3(cos(angle),0,sin(angle))
		var side := Vector3(-dir.z,0,dir.x)
		var old_center := Vector3.ZERO
		var old_left := Vector3.ZERO
		var old_right := Vector3.ZERO
		for j in range(1,9):
			var t := float(j)/8.0
			var y := sin(t*PI)* (0.72 if is_palm else 0.71) - (t*t*0.60 if is_palm else t*0.10)
			var center := dir*length*t + Vector3.UP*y
			var width := sin(PI*t)* (0.37 if is_palm else 0.23)
			var left := center + side*width - Vector3.UP*width*0.18
			var right := center - side*width - Vector3.UP*width*0.18
			var green := Color(0.35+0.17*t,0.69+0.14*t,0.20+0.12*t)
			_tri(st,old_center,center,left,green)
			_tri(st,old_center,left,old_left,green)
			_tri(st,old_center,old_right,right,green.darkened(0.15))
			_tri(st,old_center,right,center,green.darkened(0.15))
			old_center=center
			old_left=left
			old_right=right
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0,_mat(Color(0.62,0.85,0.44),true))
	return mesh

func _grass() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := float(i)*TAU/6
		var dir := Vector3(cos(a),0,sin(a))
		var side := Vector3(-dir.z,0,dir.x)*0.065
		var root := dir*0.06
		var middle := root+dir*0.13+Vector3.UP*(0.24+0.035*i)
		var tip := root+dir*0.27+Vector3.UP*(0.52+0.035*i)
		_tri(st,root-side,root+side,middle+side*0.55,Color(0.50,0.72,0.28))
		_tri(st,root-side,middle+side*0.55,middle-side*0.55,Color(0.44,0.65,0.25))
		_tri(st,middle-side*0.55,middle+side*0.55,tip,Color(0.80,0.91,0.41))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0,_mat(Color(0.68,0.80,0.36),true))
	return mesh

func _put(kind: String, pos: Vector3, orientation: Basis, instance_scale: Vector3, tint := Color.WHITE) -> void:
	var cell := Vector2i(floori(pos.x/CHUNK),floori(pos.z/CHUNK))
	var key := "%s:%d:%d" % [kind,cell.x,cell.y]
	if not batches.has(key):
		batches[key] = {"type":kind,"transforms":[],"colors":[]}
	batches[key].transforms.append(Transform3D(orientation.scaled_local(instance_scale),pos))
	batches[key].colors.append(tint)
	counts.instances += 1

func _yaw(a: float) -> Basis:
	return Basis(Vector3.UP,a)

func _tint() -> Color:
	return Color(rng.randf_range(0.80,1.0),rng.randf_range(0.84,1.0),rng.randf_range(0.76,1.0))

func _clear(p: Vector2, radius: float) -> bool:
	for spot in reserved:
		if spot.distance_to(p) < radius:
			return false
	return true

func _physical(pos: Vector3,radius: float,height: float,is_rock := false) -> void:
	var body := StaticBody3D.new()
	body.name = "RockCollider" if is_rock else "TrunkCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	if is_rock:
		var sphere := SphereShape3D.new()
		sphere.radius = radius
		col.shape = sphere
		col.position.y = radius*0.48
	else:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = radius
		cylinder.height = height
		col.shape = cylinder
		col.position.y = height*0.5
	body.position = pos
	body.add_child(col)
	add_child(body)
	obstacles.append({"position":pos,"radius":radius,"height":maxf(height,1.3)})

func _cover(pos: Vector3, radius: float, height: float) -> void:
	var area := Area3D.new()
	area.name = "FoliageCover"
	area.collision_layer = COVER_LAYER
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.add_to_group("foliage_cover")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(radius*1.65,height,radius*1.65)
	shape.shape = box
	area.position = pos+Vector3.UP*height*0.5
	area.add_child(shape)
	add_child(area)
	cover_points.append(area.position)

func _tree(p: Vector2, palm: bool) -> void:
	var base := terrain.ground_point(p,-0.04)
	var height := rng.randf_range(4.0,6.5) if palm else rng.randf_range(4.2,7.3)
	var radius := rng.randf_range(0.22,0.34) if palm else rng.randf_range(0.35,0.56)
	var yaw := rng.randf()*TAU
	var tilt := Vector3(cos(yaw)*0.12,1,sin(yaw)*0.12).normalized() if palm else Vector3.UP
	var trunk_basis := Basis(Quaternion(Vector3.UP,tilt))
	var crown := base+tilt*height
	_put("trunk",base+tilt*height*0.5,trunk_basis,Vector3(radius*1.35,height,radius*1.35),_tint())
	if palm:
		var s := rng.randf_range(0.90,1.25)
		_put("palm",crown,_yaw(yaw),Vector3(s,s,s),_tint())
	else:
		for i in 4:
			var a := yaw+i*TAU/4.0
			var canopy_scale := rng.randf_range(2.4,3.9)
			var offset := Vector3(cos(a)*1.0,rng.randf_range(-0.3,0.75),sin(a)*1.0)
			_put("canopy",crown+offset,_yaw(a),Vector3(canopy_scale,canopy_scale*0.67,canopy_scale),_tint())
		_put("canopy",crown+Vector3.UP*1.0,_yaw(yaw),Vector3(3.0,2.1,3.0),_tint())
	_physical(base,radius,height)
	tree_points.append(p)
	counts.trees += 1

func _rock(p: Vector2) -> void:
	var base := terrain.ground_point(p)
	var r := rng.randf_range(0.65,1.65)
	var a := rng.randf()*TAU
	_put("rock",base+Vector3.UP*r*0.48,_yaw(a),Vector3(r*2.0,r*1.55,r*1.75),_tint())
	_physical(base,r,r*1.5,true)
	counts.rocks += 1

func _bush(p: Vector2) -> void:
	var base := terrain.ground_point(p)
	var r := rng.randf_range(0.78,1.42)
	var height := rng.randf_range(1.05,1.85)
	for i in 3:
		var a := i*TAU/3.0+rng.randf()*0.25
		var offset := Vector3(cos(a)*r*0.42,height*0.47,sin(a)*r*0.42)
		_put("bush",base+offset,_yaw(a),Vector3(r*1.5,height,r*1.45),_tint())
	_cover(base,r,height*0.88)
	counts.bushes += 1

func build(ground: IslandTerrain, map_seed: int, protected_points: Array[Vector2], density: float = 1.0) -> void:
	terrain = ground
	reserved = protected_points
	rng.seed = map_seed + 142
	density=clampf(density,0.45,1.0)
	meshes = {"trunk":_trunk(),"palm":_fronds(true),"fern":_fronds(false),
		"canopy":_sphere(Color(0.17,0.39,0.11)),"bush":_sphere(Color(0.24,0.47,0.15)),
		"rock":_sphere(Color(0.42,0.43,0.38)),"grass":_grass()}
	for i in roundi(1150*density):
		var p := Vector2(rng.randf_range(-88,88),rng.randf_range(-89,89))
		var h := terrain.height_at(p.x,p.y)
		if h < 1.1 or terrain.slope_at(p)>0.76 or terrain.path_distance(p)<3.8 or not _clear(p,8.5):
			continue
		var crowded := false
		for q in tree_points:
			if q.distance_squared_to(p)<18.0:
				crowded=true
				break
		if crowded:
			continue
		_tree(p,h<3.2 or rng.randf()<0.38)
		if counts.trees>=roundi(330*density):
			break
	# Refuerza el bosque occidental con un grupo denso y más cerrado,
	# manteniendo libre el corredor de senderos y los puntos de aparición.
	var added_grove := 0
	for i in roundi(420*density):
		var p := Vector2(rng.randf_range(-62,-6),rng.randf_range(-21,46))
		var h := terrain.height_at(p.x,p.y)
		if h < 1.25 or terrain.slope_at(p)>0.70 or terrain.path_distance(p)<3.5 or not _clear(p,7.5):
			continue
		var crowded := false
		for q in tree_points:
			if q.distance_squared_to(p)<15.2:
				crowded=true
				break
		if crowded:
			continue
		_tree(p,rng.randf()<0.30)
		added_grove += 1
		if added_grove>=roundi(75*density):
			break
	for i in roundi(200*density):
		var p := Vector2(rng.randf_range(-85,85),rng.randf_range(-85,85))
		if terrain.height_at(p.x,p.y)<0.55 or terrain.path_distance(p)<3.2 or not _clear(p,7.0):
			continue
		if tree_points.any(func(q): return q.distance_squared_to(p)<6.0):
			continue
		_rock(p)
		if counts.rocks>=roundi(80*density):
			break
	for i in roundi(650*density):
		var p := Vector2(rng.randf_range(-86,86),rng.randf_range(-87,87))
		if terrain.height_at(p.x,p.y)<1.0 or terrain.slope_at(p)>0.7 or terrain.path_distance(p)<2.8 or not _clear(p,6.3):
			continue
		_bush(p)
		if counts.bushes>=roundi(220*density):
			break
	for i in roundi(2700*density):
		var p := Vector2(rng.randf_range(-86,86),rng.randf_range(-87,87))
		if terrain.height_at(p.x,p.y)<0.8 or terrain.slope_at(p)>0.8 or terrain.path_distance(p)<1.6 or not _clear(p,4.5):
			continue
		var grass_scale := rng.randf_range(0.60,1.30)
		var fern := rng.randf()<0.23
		_put("fern" if fern else "grass",terrain.ground_point(p,0.035),_yaw(rng.randf()*TAU),Vector3.ONE * grass_scale,_tint())
		counts.ferns += 1 if fern else 0
		counts.grass += 0 if fern else 1
	_finalize_batches()

func _finalize_batches() -> void:
	for key in batches:
		var batch: Dictionary = batches[key]
		var kind: String = batch.type
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[kind]
		mm.instance_count=batch.transforms.size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batch.transforms[i])
			mm.set_instance_color(i,batch.colors[i])
		var v := MultiMeshInstance3D.new()
		v.name = "Batch_"+key.replace(":","_")
		v.multimesh=mm
		v.visibility_range_end = 54.0 if kind in ["grass","fern"] else (88.0 if kind=="bush" else 145.0)
		v.visibility_range_end_margin = 9.0
		if kind in ["grass","fern","bush"]:
			v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(v)
		counts.batches += 1
	# El MultiMesh ya conserva sus matrices; libera estructuras auxiliares.
	batches.clear()
