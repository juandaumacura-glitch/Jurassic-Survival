extends RigidBody3D
class_name Weapon

## Base de las armas. Siguen siendo cuerpos físicos: se agarran, caen y se lanzan.

@export var weapon_name: String = "Arma"
@export var hold_offset := Vector3(0.2, -0.22, -0.75)
@export var aim_offset := Vector3(0.0, -0.13, -0.7)
## Punto del arma donde se dibuja la mano.
@export var grip_point := Vector3(0.0, -0.06, 0.2)
@export var action_sound: AudioStream
@export var event_radius := 40.0
var is_stowed := false
var audio_events := 0
var _saved_collision_layer := 1
var _saved_collision_mask := 1
var _saved_freeze_mode := RigidBody3D.FREEZE_MODE_STATIC


## Guarda el mismo nodo: no duplica el objeto ni sus recursos.
func store_on_back() -> bool:
	if is_stowed or freeze:
		return false
	on_released()
	_saved_collision_layer = collision_layer
	_saved_collision_mask = collision_mask
	_saved_freeze_mode = freeze_mode
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	is_stowed = true
	return true


func restore_from_back() -> void:
	if not is_stowed:
		return
	collision_layer = _saved_collision_layer
	collision_mask = _saved_collision_mask
	freeze_mode = _saved_freeze_mode
	freeze = false
	is_stowed = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false


## Reproduce un efecto 3D desacoplado del nodo móvil y notifica a la IA.
func play_event(stream: AudioStream, where: Vector3, wielder: CollisionObject3D, radius: float, volume: float = -8.0) -> void:
	if stream != null:
		var emitter := AudioStreamPlayer3D.new()
		emitter.name = "WeaponSFX"
		emitter.stream = stream
		emitter.volume_db = volume
		emitter.unit_size = 5.0
		emitter.max_distance = maxf(radius, 10.0)
		var scene_root := get_tree().current_scene
		if scene_root == null:
			scene_root = get_parent()
		scene_root.add_child(emitter)
		emitter.global_position = where
		# En un servidor headless no hay reproducción audible. Se conserva el nodo
		# y el evento para validar la lógica sin dejar voces del mezclador dummy.
		if DisplayServer.get_name() != "headless":
			emitter.play()
		audio_events += 1
		# La conexión apunta al propio nodo; se desconecta si la escena sale.
		emitter.finished.connect(emitter.queue_free)
		get_tree().create_timer(stream.get_length() + 0.20).timeout.connect(emitter.queue_free)
	if radius > 0.0 and is_instance_valid(wielder) and wielder.has_method("make_weapon_noise"):
		wielder.make_weapon_noise(where, radius)


## Conserva el contrato de tres argumentos de los blancos antiguos.
## Si el receptor admite origen explícito, transmite al actor real.
func dispatch_damage(target: Object, amount: float, point: Vector3, direction: Vector3, source: Node3D) -> void:
	if not is_instance_valid(target):
		return
	if target.has_method("apply_damage_from"):
		target.apply_damage_from(amount, point, direction, source)
	elif target.has_method("apply_damage"):
		target.apply_damage(amount, point, direction)


## Se llama al pulsar el botón de usar.
func use(_camera: Camera3D, _wielder: CollisionObject3D) -> void:
	pass


## Posición y orientación que el brazo intenta dar al arma.
func get_hold_transform(camera: Camera3D, aiming: bool, _wielder: CollisionObject3D) -> Transform3D:
	var offset := aim_offset if aiming else hold_offset
	var cam := camera.global_transform
	return Transform3D(cam.basis, cam * offset)


func is_busy() -> bool:
	return false


func get_status() -> String:
	return weapon_name


func on_released() -> void:
	pass
