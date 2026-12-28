extends Weapon
class_name MeleeWeapon

## Arma de golpe. Daña solo con la punta física y durante el barrido.

@export var damage: float = 35.0
@export var impact_impulse: float = 9.0
@export var swing_time: float = 0.55
@export var tip_point := Vector3(0.0, 0.0, -0.45)
@export var tip_radius: float = 0.28

const SWING_SOUND := preload("res://audio/sfx/swing.wav")
const IMPACT_SOUND := preload("res://audio/sfx/impact.wav")
var _swing: float = -1.0
var _already_hit: Array[int] = []
var _camera: Camera3D
var _wielder: CollisionObject3D


func use(camera: Camera3D, wielder: CollisionObject3D) -> void:
	if is_stowed or is_busy():
		return
	_camera = camera
	_wielder = wielder
	_swing = 0.0
	_already_hit.clear()
	play_event(action_sound if action_sound != null else SWING_SOUND, global_position, wielder, 5.0, -14.0)


func is_busy() -> bool:
	return _swing >= 0.0


func _physics_process(delta: float) -> void:
	if _swing < 0.0:
		return
	_swing += delta / swing_time
	if _swing >= 1.0:
		_swing = -1.0
		return
	if _swing > 0.2 and _swing < 0.85:
		_detect_hits()


func get_hold_transform(camera: Camera3D, aiming: bool, wielder: CollisionObject3D) -> Transform3D:
	var held := super.get_hold_transform(camera, aiming, wielder)
	var pitch := 0.9  # En reposo, la punta hacia arriba.
	var yaw := 0.0
	if _swing >= 0.0:
		var sweep := smoothstep(0.2, 0.75, _swing)
		pitch = lerpf(1.1, -0.35, sweep)
		yaw = lerpf(-0.6, 0.6, sweep)
		var offset := Vector3(lerpf(0.4, -0.2, sweep), -0.15, lerpf(-0.65, -1.05, sweep))
		held.origin = camera.global_transform * offset
	held.basis = camera.global_transform.basis * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	return held


func on_released() -> void:
	_swing = -1.0


func _detect_hits() -> void:
	if not is_instance_valid(_camera) or not _camera.is_inside_tree() or not is_instance_valid(_wielder) or not _wielder.is_inside_tree():
		_swing = -1.0
		return
	var sphere := SphereShape3D.new()
	sphere.radius = tip_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, global_transform * tip_point)
	query.collision_mask = 0xFFFFFFFF
	query.exclude = [get_rid(), _wielder.get_rid()]
	var space := get_world_3d().direct_space_state

	for result in space.intersect_shape(query, 8):
		var target: Object = result.collider
		if target is StaticBody3D and not target.has_method("apply_damage"):
			continue
		# Cuerpo y cabeza del mismo animal cuentan como un solo golpe.
		var victim: Object = target.get_damage_owner() if target.has_method("get_damage_owner") else target
		if _already_hit.has(victim.get_instance_id()):
			continue
		# No golpear a través de paredes.
		var sight := PhysicsRayQueryParameters3D.create(_camera.global_position,
				global_transform * tip_point, 0xFFFFFFFF, [get_rid(), _wielder.get_rid()])
		var block := space.intersect_ray(sight)
		if not block.is_empty() and block.collider != target and block.collider is StaticBody3D:
			continue
		_already_hit.append(victim.get_instance_id())
		play_event(IMPACT_SOUND, global_transform * tip_point, _wielder, 12.0, -10.0)
		var direction := -_camera.global_transform.basis.z
		dispatch_damage(target, damage, global_transform * tip_point, direction, _wielder)
		if target is RigidBody3D:
			target.apply_central_impulse(direction * impact_impulse)
