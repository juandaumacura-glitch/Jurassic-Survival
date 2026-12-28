extends Weapon
class_name Firearm

## Rifle semiautomático. El disparo sale del cañón, no de la cámara.

@export_range(0, 100) var ammo: int = 12
@export_range(0.1, 2.0, 0.05) var fire_interval: float = 0.45
@export var damage: float = 40.0
@export var shot_range: float = 80.0
@export var impact_impulse: float = 6.0
@export var muzzle_point := Vector3(0.0, 0.02, -0.5)

const DEFAULT_SOUND := preload("res://audio/sfx/pulse.wav")
const EMPTY_SOUND := preload("res://audio/sfx/empty.wav")
var _cooldown: float = 0.0
var _empty_cooldown := 0.0
var _recoil: float = 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_empty_cooldown = maxf(_empty_cooldown - delta, 0.0)
	_recoil = move_toward(_recoil, 0.0, delta * 0.6)


func use(camera: Camera3D, wielder: CollisionObject3D) -> void:
	if is_stowed or _cooldown > 0.0:
		return
	if ammo <= 0:
		if _empty_cooldown <= 0.0:
			play_event(EMPTY_SOUND, global_position, wielder, 2.0, -16.0)
			_empty_cooldown = 0.35
		return
	ammo -= 1
	_cooldown = fire_interval
	_recoil = 0.14

	var muzzle := global_transform * muzzle_point
	var direction := -global_transform.basis.z.normalized()
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid(), wielder.get_rid()]

	# Primero cámara-cañón: impide disparar a través de una pared.
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, muzzle, 0xFFFFFFFF, exclude)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		query = PhysicsRayQueryParameters3D.create(
				muzzle, muzzle + direction * shot_range, 0xFFFFFFFF, exclude)
		hit = space.intersect_ray(query)

	_flash(muzzle)
	play_event(action_sound if action_sound != null else DEFAULT_SOUND, muzzle, wielder, event_radius)
	if hit.is_empty():
		return

	var target: Object = hit.collider
	dispatch_damage(target, damage, hit.position, direction, wielder)
	if target is RigidBody3D:
		target.apply_impulse(direction * impact_impulse, hit.position - target.global_position)


func get_hold_transform(camera: Camera3D, aiming: bool, wielder: CollisionObject3D) -> Transform3D:
	var held := super.get_hold_transform(camera, aiming, wielder)

	# El cañón apunta a lo que está bajo la mira.
	var forward := -camera.global_transform.basis.z
	var exclude: Array[RID] = [get_rid(), wielder.get_rid()]
	var query := PhysicsRayQueryParameters3D.create(camera.global_position,
			camera.global_position + forward * shot_range, 0xFFFFFFFF, exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var distance := shot_range
	if not hit.is_empty():
		distance = maxf(camera.global_position.distance_to(hit.position), 2.0)

	var direction := (camera.global_position + forward * distance - held.origin).normalized()
	held.basis = Basis.looking_at(direction, camera.global_transform.basis.y)
	# El retroceso levanta el cañón.
	held.basis = held.basis * Basis(Vector3.RIGHT, _recoil)
	return held


func get_status() -> String:
	if ammo <= 0:
		return "%s: sin munición" % weapon_name
	return "%s: %d balas" % [weapon_name, ammo]


func _flash(where: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.35)
	light.light_energy = 3.0
	light.omni_range = 4.0
	get_parent().add_child(light)
	light.global_position = where
	get_tree().create_timer(0.06).timeout.connect(light.queue_free)
