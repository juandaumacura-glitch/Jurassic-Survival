extends Node
class_name DinosaurRigBase

## Rig original de mallas articuladas: dos cadenas IK analíticas, apoyos
## bloqueados en coordenadas del mundo, mandíbula y cola de tres segmentos.
const UPPER := 0.60
const LOWER := 0.64
const SOLE := 0.095
const STEP_HEIGHT := 0.20

class Foot:
	var planted := Vector3.ZERO
	var start := Vector3.ZERO
	var goal := Vector3.ZERO
	var normal := Vector3.UP
	var goal_normal := Vector3.UP
	var facing := Vector3.FORWARD
	var goal_facing := Vector3.FORWARD
	var point := Vector3.ZERO
	var progress := 1.0
	var duration := 0.3
	var grounded := false
	var upper: MeshInstance3D
	var lower: MeshInstance3D
	var shoe: Node3D
	var hurtboxes: Array[AnimatableBody3D] = []
	var hip := Vector3.ZERO
	var knee := Vector3.ZERO
	var stride_scale := 1.0

var dino: DinosaurCore
var model: Node3D
var feet: Array[Foot] = []
var jaw: Node3D
var skull: Node3D
var tail: Array[Node3D] = []
var front_legs: Array[Node3D] = []
var skin: StandardMaterial3D
var dark: StandardMaterial3D
var pale: StandardMaterial3D
var eye: StandardMaterial3D
var mouth: StandardMaterial3D
var ready_feet := false
var last_origin := Vector3.ZERO
var last_yaw := 0.0
var yaw_rate := 0.0
var speed := 0.0
var previous_speed := 0.0
var cycle := 0.0
var next_foot := 0
var bite_time := 0.0
var tail_swing_time := 0.0
var fall_amount := 0.0
var step_count := 0
var leg_landings := Vector2i.ZERO
const LEG_HITBOX := preload("res://scripts/creatures/hitbox.gd")

## Construcción del rig procedural y sus materiales por especie.

func setup(owner_dino: DinosaurCore) -> void:
	dino = owner_dino
	model = dino.model
	var color := dino.data.color
	skin = _material(color)
	dark = _material(color.darkened(0.33))
	pale = _material(Color(0.68, 0.65, 0.48))
	eye = _material(Color(0.98, 0.66, 0.14))
	mouth = _material(Color(0.16, 0.045, 0.035))
	for child in model.find_children("*", "MeshInstance3D", true, false):
		child.visible = false
	var herb := dino.data.diet == DinosaurData.Diet.HERBIVORE
	var torso := _ellipsoid(model, "Torso", Vector3(0, 1.14, 0.1), Vector3(0.90 if herb else 0.70, 0.84, 1.55), skin)
	torso.scale *= dino.data.body_scale
	var chest := _ellipsoid(model, "Chest", Vector3(0, 1.22, -0.48), Vector3(0.65, 0.73, 0.77), skin)
	chest.scale *= Vector3(dino.data.body_scale.x, dino.data.body_scale.y, dino.data.body_scale.z * 0.88)
	_ellipsoid(model, "Belly", Vector3(0, 0.98, -0.05), Vector3(0.63, 0.48, 1.13), pale)
	for s in [-1.0, 1.0]:
		_ellipsoid(model, "Arm", Vector3(s * 0.30, 1.16, -0.65), Vector3(0.16, 0.40, 0.20), dark)
		_ellipsoid(model, "Hand", Vector3(s * 0.32, 0.99, -0.78), Vector3(0.14, 0.14, 0.26), skin)
	var head := dino.head_pivot
	_ellipsoid(head, "NeckMesh", Vector3(0, 0.24, -0.06), Vector3(0.38, 0.70, 0.48), skin)
	skull = Node3D.new()
	skull.name = "SkullJoint"
	head.add_child(skull)
	skull.position = Vector3(0, 0.52, -0.22)
	skull.scale = dino.data.head_scale
	_ellipsoid(skull, "Cranium", Vector3(0, 0.06, -0.12), Vector3(0.47, 0.43, 0.56), skin)
	_ellipsoid(skull, "Snout", Vector3(0, -0.04, -0.43), Vector3(0.36, 0.23, 0.55 if not herb else 0.39), skin)
	jaw = Node3D.new()
	jaw.name = "Jaw"
	skull.add_child(jaw)
	jaw.position = Vector3(0, -0.12, -0.07)
	_ellipsoid(jaw, "LowerJaw", Vector3(0, -0.02, -0.31), Vector3(0.31, 0.14, 0.66 if not herb else 0.45), dark)
	_ellipsoid(jaw, "Mouth", Vector3(0, 0.03, -0.30), Vector3(0.25, 0.035, 0.51), mouth)
	for s in [-1.0, 1.0]:
		_ellipsoid(skull, "Eye", Vector3(s * 0.205, 0.12, -0.13), Vector3(0.085, 0.10, 0.10), eye)
		_ellipsoid(skull, "Pupil", Vector3(s * 0.246, 0.12, -0.135), Vector3(0.024, 0.074, 0.028), mouth)
		if not herb:
			for i in 4:
				_ellipsoid(skull, "Tooth", Vector3(s * 0.124, -0.145, -0.27 - i * 0.095), Vector3(0.049, 0.13, 0.054), pale)
	var parent: Node3D = model
	for i in 3:
		var joint := Node3D.new()
		joint.name = "TailJoint%d" % i
		parent.add_child(joint)
		joint.position = Vector3(0, 1.23, 0.70) if i == 0 else Vector3(0, 0, 0.55)
		var width := 0.34 - i * 0.087
		var tail_mesh := _ellipsoid(joint, "TailSegment", Vector3(0, 0, 0.29), Vector3(width, width * 0.91, 0.72), skin)
		tail_mesh.scale *= dino.data.tail_scale
		tail.append(joint)
		parent = joint
	for i in 2:
		var f := Foot.new()
		f.upper = _ellipsoid(model, "ThighIK%d" % i, Vector3.ZERO, Vector3(0.31, UPPER, 0.29), skin)
		f.lower = _ellipsoid(model, "ShinIK%d" % i, Vector3.ZERO, Vector3(0.19, LOWER, 0.20), dark)
		f.upper.scale *= dino.data.leg_scale
		f.lower.scale *= dino.data.leg_scale
		f.shoe = Node3D.new()
		f.shoe.name = "FootIK%d" % i
		model.add_child(f.shoe)
		_ellipsoid(f.shoe, "Foot", Vector3(0, 0.015, -0.08), Vector3(0.23, 0.16, 0.43), skin)
		for toe in 3:
			var x := (toe - 1) * 0.085
			_ellipsoid(f.shoe, "Toe", Vector3(x, -0.025, -0.25), Vector3(0.085, 0.095, 0.25), dark)
		for j in 2:
			var body := AnimatableBody3D.new()
			body.name = "LegHit%d_%d" % [i, j]
			body.set_script(LEG_HITBOX)
			body.set("leg_index", i)
			body.collision_layer = 2
			body.collision_mask = 0
			body.sync_to_physics = false
			var shape := CollisionShape3D.new()
			var capsule := CapsuleShape3D.new()
			capsule.radius = 0.16 if j == 0 else 0.115
			capsule.height = 0.70
			shape.shape = capsule
			body.add_child(shape)
			dino.add_child(body)
			f.hurtboxes.append(body)
		feet.append(f)
	if dino.data.quadruped:
		for side in [-1.0, 1.0]:
			var foreleg := Node3D.new()
			foreleg.name = "ForelegLeft" if side < 0.0 else "ForelegRight"
			foreleg.position = Vector3(side * 0.43, 0.94, -0.60)
			model.add_child(foreleg)
			var upper_fore := _ellipsoid(foreleg, "ForelegUpper", Vector3(0, -0.27, 0.02), Vector3(0.27, 0.62, 0.30), skin)
			var lower_fore := _ellipsoid(foreleg, "ForelegLower", Vector3(0, -0.66, -0.02), Vector3(0.20, 0.36, 0.22), dark)
			_ellipsoid(foreleg, "Forefoot", Vector3(0, -0.84, -0.12), Vector3(0.28, 0.15, 0.42), skin)
			upper_fore.scale *= dino.data.leg_scale
			lower_fore.scale *= dino.data.leg_scale
			front_legs.append(foreleg)
	_add_species_features()
	last_origin = dino.global_position
	last_yaw = dino.rotation.y

func _add_species_features() -> void:
	var species := dino.data.species
	match species:
		&"triceratops":
			_ellipsoid(skull, "Frill", Vector3(0, 0.12, 0.23), Vector3(0.86, 0.78, 0.22), dark)
			_cone(skull, "HornLeft", Vector3(-0.28, 0.22, -0.35), 0.12, 0.58, pale, Vector3(0.0, 0.0, -0.34))
			_cone(skull, "HornRight", Vector3(0.28, 0.22, -0.35), 0.12, 0.58, pale, Vector3(0.0, 0.0, 0.34))
			_cone(skull, "NoseHorn", Vector3(0, 0.02, -0.60), 0.10, 0.35, pale, Vector3(-0.42, 0, 0))
		&"stegosaurus":
			for i in 6:
				var z := -0.95 + float(i) * 0.39
				var plate_side := -1.0 if i % 2 == 0 else 1.0
				var plate := _ellipsoid(model, "DorsalPlate%d" % i, Vector3(0, 1.76, z), Vector3(0.22, 0.50, 0.34), dark)
				plate.rotation.z = plate_side * 0.16
			for spike_side in [-1.0, 1.0]:
				_cone(tail.back(), "TailSpike", Vector3(spike_side * 0.16, 0, 0.48), 0.10, 0.62, pale, Vector3(-0.9, 0, spike_side * 0.12))
		&"parasaurolophus":
			var crest := _ellipsoid(skull, "CranialCrest", Vector3(0, 0.31, 0.07), Vector3(0.16, 0.23, 0.72), dark)
			crest.rotation.x = -0.32
		&"dilophosaurus":
			for crest_side in [-1.0, 1.0]:
				var dilo_crest := _ellipsoid(skull, "HeadCrest", Vector3(crest_side * 0.15, 0.34, -0.10), Vector3(0.10, 0.25, 0.39), pale)
				dilo_crest.rotation.z = crest_side * 0.42
				var neck_frill := _ellipsoid(skull, "NeckFrill", Vector3(crest_side * 0.34, -0.02, 0.10), Vector3(0.22, 0.36, 0.12), dark)
				neck_frill.rotation.z = crest_side * 0.55
		&"ankylosaurus":
			for armor_side in [-1.0, 1.0]:
				for i in 4:
					var armor_z := -0.78 + float(i) * 0.48
					_ellipsoid(model, "ArmorScute", Vector3(armor_side * 0.47, 1.68, armor_z), Vector3(0.20, 0.26, 0.24), dark)
				_cone(model, "ShoulderSpike", Vector3(armor_side * 0.62, 1.43, -0.55), 0.13, 0.42, pale, Vector3(0.0, 0.0, armor_side * 0.30))
			_ellipsoid(tail.back(), "TailClub", Vector3(0, 0.02, 0.68), Vector3(0.38, 0.34, 0.43), dark)
		&"gallimimus":
			var long_neck := _ellipsoid(skull, "LongNeck", Vector3(0, 0.20, 0.18), Vector3(0.22, 0.38, 0.56), skin)
			long_neck.rotation.x = -0.16
		&"allosaurus":
			for brow_side in [-1.0, 1.0]:
				var brow := _ellipsoid(skull, "BrowRidge", Vector3(brow_side * 0.20, 0.22, -0.26), Vector3(0.12, 0.12, 0.32), dark)
				brow.rotation.z = brow_side * 0.08

func _cone(parent: Node3D, node_name: String, local_pos: Vector3, radius: float,
		height: float, material: Material, local_rotation: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var cone_mesh: CylinderMesh = CylinderMesh.new()
	cone_mesh.bottom_radius = radius
	cone_mesh.top_radius = 0.008
	cone_mesh.height = height
	cone_mesh.radial_segments = 8
	instance.mesh = cone_mesh
	instance.material_override = material
	parent.add_child(instance)
	instance.position = local_pos
	instance.rotation = local_rotation
	return instance

func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m

func _ellipsoid(parent: Node3D, name_hint: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = name_hint
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 8
	sphere.rings = 4
	instance.mesh = sphere
	instance.material_override = mat
	parent.add_child(instance)
	instance.position = pos
	instance.scale = size
	return instance

## Devuelve solo suelo estático transitable, nunca otro dinosaurio ni el jugador.

func sample_floor(point: Vector3) -> Dictionary:
	var excluded: Array[RID] = [dino.get_rid(), dino.get_node("Hitbox").get_rid()]
	var space := dino.get_world_3d().direct_space_state
	for i in 5:
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.85,
			point - Vector3.UP * 1.35, 1, excluded)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return {}
		if hit.collider is StaticBody3D and hit.normal.y > 0.58:
			return {"point": hit.position + hit.normal * SOLE, "normal": hit.normal}
		excluded.append(hit.rid)
	return {}

func _nominal(i: int) -> Vector3:
	return dino.to_global(Vector3(-0.34 if i == 0 else 0.34, 0.02, 0.13))

func _init_feet() -> void:
	for i in 2:
		var f := feet[i]
		var base := _nominal(i)
		var sample := sample_floor(base)
		f.point = sample.get("point", base + Vector3.UP * SOLE)
		f.planted = f.point
		f.normal = sample.get("normal", Vector3.UP)
		f.facing = -dino.global_basis.z
		f.goal_facing = f.facing
		f.progress = 1.0
		f.grounded = not sample.is_empty()
	ready_feet = true

