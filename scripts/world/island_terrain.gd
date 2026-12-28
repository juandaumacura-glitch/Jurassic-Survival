extends Node3D
class_name IslandTerrain
## Altura determinista, misma malla para visual, física y fuente de navegación.
const HALF_SIZE := 110.0
const CELLS := 176
const WATER_Y := 0.0
const CAMP := Vector2(0, 63)
const LAGOON := Vector2(34, -5)
const LOOKOUT := Vector2(-46, -36)
const FOREST := Vector2(-21, 16)
const NORTH := Vector2(4, -65)
var hills := FastNoiseLite.new()
var fine := FastNoiseLite.new()
var land_faces := PackedVector3Array()
var _paths_rounded := false
var ground_mesh: ArrayMesh
var terrain_body: StaticBody3D
var paths: Array[PackedVector2Array] = [
	PackedVector2Array([CAMP, Vector2(-5, 48), Vector2(-14, 32), FOREST, Vector2(-12, -6), Vector2(-5, -28), NORTH]),
	PackedVector2Array([Vector2(-12, -6), Vector2(8, -2), Vector2(21, 7), Vector2(34, 12), Vector2(53, 4), Vector2(53, -14)]),
	PackedVector2Array([FOREST, Vector2(-34, 4), Vector2(-48, -12), LOOKOUT, Vector2(-30, -55), NORTH])
]

func configure(map_seed: int) -> void:
	hills.seed = map_seed
	hills.frequency = 0.026
	hills.fractal_octaves = 3
	fine.seed = map_seed + 101
	fine.frequency = 0.095
	fine.fractal_octaves = 2
	if not _paths_rounded:
		# Chaikin: esquinas redondeadas en lugar de un trazado rígido.
		# Conserva los extremos de cada sendero y los puntos de exploración.
		for k in paths.size():
			var original := paths[k]
			var rounded := PackedVector2Array([original[0]])
			for i in range(original.size()-1):
				rounded.append(original[i].lerp(original[i+1],0.16))
				rounded.append(original[i].lerp(original[i+1],0.84))
			rounded.append(original[original.size()-1])
			paths[k]=rounded
		_paths_rounded=true

func path_distance(p: Vector2) -> float:
	var best := INF
	for line in paths:
		for i in range(line.size() - 1):
			var a := line[i]
			var b := line[i + 1]
			var along := clampf((p-a).dot(b-a) / (b-a).length_squared(), 0, 1)
			best = minf(best, p.distance_to(a.lerp(b, along)))
	return best

func _hill(p: Vector2, center: Vector2, spread: float, amplitude: float) -> float:
	return exp(-p.distance_squared_to(center) / (spread*spread)) * amplitude

func height_at(x: float, z: float) -> float:
	var p := Vector2(x,z)
	var edge := Vector2(x / 88.0, z / 92.0).length() + hills.get_noise_2d(x,z) * 0.065
	var base := 4.2 - maxf(0, edge - 0.55) * 11.5
	var interior := 1.0 - smoothstep(0.63, 1.06, edge)
	var relief := hills.get_noise_2d(x,z) * 4.6 + fine.get_noise_2d(x,z) * 0.45
	var peaks := _hill(p, LOOKOUT, 24.0, 12.0) + _hill(p, NORTH + Vector2(11,8), 20.0, 7.0) + _hill(p, Vector2(51,35), 22.0, 4.5)
	var trail := 1.0 - smoothstep(1.5, 4.5, path_distance(p))
	var h := base + interior * (relief * (1.0 - trail*0.55) + peaks)
	# Claro de inicio plano con transición gradual; laguna con orillas suaves.
	h = lerpf(h, 3.5, 1.0-smoothstep(6.5, 13.5, p.distance_to(CAMP)))
	var lagoon_r := Vector2((x-LAGOON.x)/17.0, (z-LAGOON.y)/12.5).length()
	h = lerpf(h, -2.1 + fine.get_noise_2d(x,z)*0.16, 1.0-smoothstep(0.52,1.12,lagoon_r))
	return h

func slope_at(p: Vector2) -> float:
	var dx := height_at(p.x+0.7,p.y)-height_at(p.x-0.7,p.y)
	var dz := height_at(p.x,p.y+0.7)-height_at(p.x,p.y-0.7)
	return Vector2(dx,dz).length()/1.4

func ground_point(p: Vector2, offset: float = 0.0) -> Vector3:
	return Vector3(p.x,height_at(p.x,p.y)+offset,p.y)

func color_at(p: Vector2, h: float) -> Color:
	var n := fine.get_noise_2d(p.x,p.y)*0.5+0.5
	var sand := Color(0.64,0.54,0.34).lerp(Color(0.86,0.75,0.50),n)
	var grass := Color(0.15,0.26,0.11).lerp(Color(0.36,0.46,0.19),n)
	var tint := sand.lerp(grass,smoothstep(0.55,2.8,h))
	var stone := Color(0.34,0.37,0.29).lerp(Color(0.49,0.45,0.35),n)
	tint = tint.lerp(stone,smoothstep(0.46,0.92,slope_at(p))*0.8)
	var trail := (1.0-smoothstep(1.15,2.45,path_distance(p)+(n-0.5)*0.8)) * smoothstep(0.2,1.0,h)
	var clay := Color(0.46,0.32,0.18).lerp(Color(0.62,0.49,0.28),n)
	return tint.lerp(clay,trail*0.87)

func build(map_seed: int) -> void:
	configure(map_seed)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var spacing := HALF_SIZE*2.0/CELLS
	for z in range(CELLS+1):
		for x in range(CELLS+1):
			var p := Vector2(-HALF_SIZE+x*spacing,-HALF_SIZE+z*spacing)
			var h := height_at(p.x,p.y)
			points.append(Vector3(p.x,h,p.y))
			var dx := (height_at(p.x+0.45,p.y)-height_at(p.x-0.45,p.y))/0.9
			var dz := (height_at(p.x,p.y+0.45)-height_at(p.x,p.y-0.45))/0.9
			normals.append(Vector3(-dx,1,-dz).normalized())
			colors.append(color_at(p,h))
			uvs.append(p)
	var row := CELLS+1
	for z in CELLS:
		for x in CELLS:
			var a := z*row+x
			var b := a+1
			var c := a+row
			var d := c+1
			for face in [[a,b,c],[b,d,c]]:
				for id in face:
					indices.append(id)
				# Los triángulos sumergidos no se ofrecen al navegador.
				if minf(points[face[0]].y,minf(points[face[1]].y,points[face[2]].y)) > 0.28:
					for id in face:
						land_faces.append(points[id])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	ground_mesh = ArrayMesh.new()
	ground_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/island_ground.gdshader")
	ground_mesh.surface_set_material(0,material)
	var surface := MeshInstance3D.new()
	surface.name = "TerrainMesh"
	surface.mesh = ground_mesh
	add_child(surface)
	terrain_body = StaticBody3D.new()
	terrain_body.name = "TerrainCollision"
	terrain_body.collision_layer = 1
	terrain_body.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = ground_mesh.create_trimesh_shape()
	terrain_body.add_child(col)
	add_child(terrain_body)

func map_image(size: int = 200) -> Image:
	var image := Image.create(size,size,false,Image.FORMAT_RGB8)
	for z in size:
		for x in size:
			var p := Vector2(lerpf(-HALF_SIZE,HALF_SIZE,float(x)/(size-1)),lerpf(-HALF_SIZE,HALF_SIZE,float(z)/(size-1)))
			var h := height_at(p.x,p.y)
			var c := Color(0.09,0.23,0.30).lerp(Color(0.21,0.48,0.48),smoothstep(-5,0,h))
			if h > 0.0:
				c = color_at(p,h).lightened(clampf(h/35.0,0,0.42))
			image.set_pixel(x,z,c)
	return image
