extends "res://scripts/player_arm_core.gd"

## Agarre, lanzamiento y simulación física.

var _stretch_time: float = 0.0
var _player: PlayerController
## Objetos recién soltados que todavía no pueden chocar con el jugador.
var _leaving: Array[RigidBody3D] = []
var _target_hand_position := Vector3(0.36, -0.43, -0.62)

## Una referencia puede seguir existiendo tras remove_child() o queue_free().
## Solo los nodos activos tienen transformaciones globales y mundo físico.
func is_active_node(node: Variant) -> bool:
    return is_instance_valid(node) and node.is_inside_tree() and not node.is_queued_for_deletion()

func has_held_body() -> bool:
    return is_active_node(held_body)

func _exit_tree() -> void:
    # Si el jugador sale de escena y un cuerpo permanece, no dejarlo
    # marcado como sostenido ni con una excepción de colisión permanente.
    release_object()
    for body in _leaving:
        if is_instance_valid(body):
            _clear_player_exception(body)
    _leaving.clear()

func _get_candidate() -> RigidBody3D:
    interaction_ray.force_raycast_update()
    if not interaction_ray.is_colliding():
        return null

    var body := interaction_ray.get_collider() as RigidBody3D
    if not is_active_node(body) or body.freeze or body.mass > max_grab_mass:
        return null

    var distance := camera.global_position.distance_to(
        interaction_ray.get_collision_point()
    )
    if distance > max_grab_distance:
        return null

    return body

func try_grab_object() -> bool:
    if has_held_body() or not is_active_node(_player):
        return false
    release_object()  # Limpia una referencia retirada antes de agarrar otra.

    var candidate := _get_candidate()
    if candidate == null:
        return false

    held_body = candidate
    _stretch_time = 0.0
    # Evita que lo sujetado empuje al propio jugador.
    _leaving.erase(held_body)
    held_body.add_collision_exception_with(_player)
    if held_body is PhysicalConsumable:
        held_body.begin_hold()
    held_body.sleeping = false
    _target_hand_position = Vector3(0.22, -0.18, -hold_distance)
    print("Objeto agarrado: ", held_body.name)
    return true

func release_object() -> void:
    if is_instance_valid(held_body):
        if held_body is PhysicalConsumable:
            held_body.end_hold()
        if has_held_body() and is_active_node(_player):
            _leaving.append(held_body)
        else:
            _clear_player_exception(held_body)
        if held_body is Weapon and not held_body.is_queued_for_deletion():
            held_body.on_released()
    held_body = null
    _stretch_time = 0.0

func _clear_player_exception(body: RigidBody3D) -> void:
    # Los RID de los cuerpos siguen siendo válidos mientras existan,
    # incluso fuera del árbol. No consultar posiciones ni mundo físico aquí.
    if is_instance_valid(body) and is_instance_valid(_player):
        body.remove_collision_exception_with(_player)

func _on_thrown_impact(_other: Node, body: RigidBody3D) -> void:
    if is_active_node(_player) and is_active_node(body):
        _player.make_noise(body.global_position, 18.0)

func _restore_player_collisions() -> void:
    if not is_active_node(_player):
        return
    var center := _player.global_position + Vector3.UP * 0.9
    for i in range(_leaving.size() - 1, -1, -1):
        var body := _leaving[i]
        if not is_instance_valid(body):
            _leaving.remove_at(i)
        elif not is_active_node(body) or body.global_position.distance_to(center) > 1.4:
            _clear_player_exception(body)
            _leaving.remove_at(i)

func throw_object() -> void:
    if not has_held_body():
        release_object()
        return

    var body := held_body
    release_object()
    body.sleeping = false
    # El golpe al caer hace ruido: sirve para distraer.
    body.contact_monitor = true
    body.max_contacts_reported = maxi(body.max_contacts_reported, 1)
    var impact := _on_thrown_impact.bind(body)
    if not body.body_entered.is_connected(impact):
        body.body_entered.connect(impact, CONNECT_ONE_SHOT)
    var throw_direction := -camera.global_transform.basis.z
    body.apply_central_impulse(
        throw_direction * throw_impulse + Vector3.UP * throw_up_impulse
    )

func _apply_hold_spring(delta: float) -> void:
    if not has_held_body():
        release_object()
        return

    var target := (
        camera.global_position
        + (-camera.global_transform.basis.z * hold_distance)
        + (camera.global_transform.basis.x * 0.22)
        + (camera.global_transform.basis.y * -0.18)
    )

    var weapon := held_body as Weapon
    var frequency := hold_frequency
    var target_basis := Basis.IDENTITY
    if weapon != null:
        var held := weapon.get_hold_transform(camera, Input.is_action_pressed("aim"), _player)
        target = held.origin
        target_basis = held.basis.orthonormalized()
        frequency *= 2.0 if weapon.is_busy() else 1.6

    var displacement := target - held_body.global_position

    # Romper el agarre si el objeto queda atascado lejos de la mano.
    if displacement.length() > break_distance:
        _stretch_time += delta
        if _stretch_time >= break_time:
            release_object()
            return
    else:
        _stretch_time = 0.0

    var player_body := camera.get_parent().get_parent() as CharacterBody3D
    var player_velocity := Vector3.ZERO
    if player_body != null:
        player_velocity = player_body.velocity

    var relative_velocity := held_body.linear_velocity - player_velocity
    # Resorte con amortiguación crítica, proporcional a la masa.
    var force := held_body.mass * (
        displacement * frequency * frequency
        - relative_velocity * 2.0 * frequency
    )
    # La compensación del peso va aparte para que el objeto no cuelgue.
    var weight := held_body.get_gravity() * held_body.gravity_scale * held_body.mass
    var strength := 1.0
    if _player.survival_enabled:
        strength -= _player.vitals.arm_injury * 0.40
    held_body.apply_central_force(force.limit_length(max_hold_force * strength) - weight)

    if weapon != null:
        # Las armas se orientan girando el cuerpo, sin teletransportarlo.
        var turn := (target_basis * weapon.global_transform.basis.orthonormalized().inverse()).get_rotation_quaternion()
        var angle := wrapf(turn.get_angle(), -PI, PI)
        if absf(angle) > 0.001:
            weapon.angular_velocity = turn.get_axis() * angle * 18.0
        else:
            weapon.angular_velocity = Vector3.ZERO
        return

    # Amortigua el giro sin bloquear la física ni congelar el objeto.
    var damping_torque := -held_body.angular_velocity * angular_damping
    held_body.apply_torque(damping_torque.limit_length(18.0))

