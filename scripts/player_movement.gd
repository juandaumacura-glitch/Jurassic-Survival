extends "res://scripts/player_swimming.gd"

## Movimiento terrestre, agacharse y cámara.

var _capsule: CapsuleShape3D
var _standing_head_y: float
var _crouching_head_y: float
var _target_pitch: float = 0.0
var _bob_phase: float = 0.0
var _camera_base_position: Vector3
var _camera_base_fov: float

func _update_movement(delta: float) -> void:
    if not can_move:
        _apply_gravity(delta)
        _move_horizontal(Vector2.ZERO, delta)
        move_and_slide()
        return

    _apply_gravity(delta)

    var input_dir := Input.get_vector(
        "move_left", "move_right", "move_forward", "move_back"
    )
    var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

    var wants_sprint := Input.is_action_pressed("sprint") and not is_crouching and input_dir.length() > 0.1 and can_sprint()
    var current_speed := walk_speed
    if is_crouching:
        current_speed = crouch_speed
    elif wants_sprint:
        current_speed = sprint_speed

    survival_exerting = wants_sprint
    _move_horizontal(Vector2(direction.x, direction.z) * current_speed * terrain_speed_factor * survival_speed_factor(), delta)

    if Input.is_action_just_pressed("jump") and is_on_floor() and not is_crouching and pay_jump():
        velocity.y = sqrt(2.0 * gravity * jump_height)

    var was_grounded := is_on_floor()
    var impact_speed := -velocity.y
    move_and_slide()
    if survival_enabled and not was_grounded and is_on_floor() and impact_speed > survival_settings.fall_threshold:
        var zone: StringName = &"left_leg" if velocity.dot(global_basis.x) < 0.0 else &"right_leg"
        take_damage(clampf((impact_speed - survival_settings.fall_threshold) * 4.0, 0.0, 60.0), zone)

func _apply_gravity(delta: float) -> void:
    if is_on_floor():
        if velocity.y < 0.0:
            velocity.y = 0.0
    else:
        velocity.y -= gravity * delta

func _move_horizontal(target: Vector2, delta: float) -> void:
    var current := Vector2(velocity.x, velocity.z)
    var has_input := target.length() > 0.05
    var rate := ground_acceleration if has_input else ground_deceleration
    if not is_on_floor():
        rate = air_control

    current = current.move_toward(target, rate * delta)
    velocity.x = current.x
    velocity.z = current.y

func _update_crouch(delta: float) -> void:
    var wants_crouch := can_move and Input.is_action_pressed("crouch")

    if wants_crouch:
        is_crouching = true
    elif is_crouching and _can_stand_up():
        is_crouching = false

    var target_height := crouching_height if is_crouching else standing_height
    var next_height := move_toward(_capsule.height, target_height, crouch_transition_speed * delta)
    _capsule.height = maxf(next_height, _capsule.radius * 2.0)
    body_collision.position.y = _capsule.height * 0.5

    var target_head_y := _crouching_head_y if is_crouching else _standing_head_y
    head.position.y = move_toward(head.position.y, target_head_y, crouch_transition_speed * delta)

func _can_stand_up() -> bool:
    if _capsule.height >= standing_height - 0.01:
        return true

    # Prueba el espacio superior antes de extender la cápsula.
    var height_to_gain := standing_height - _capsule.height
    return not test_move(global_transform, Vector3.UP * height_to_gain, null, safe_margin)

func _update_camera(delta: float) -> void:
    var smoothing := 1.0 - exp(-camera_smoothing * delta)
    head.rotation.x = lerp_angle(head.rotation.x, _target_pitch, smoothing)
    if is_swimming:
        head.position.y = move_toward(head.position.y, _standing_head_y - 0.24, 3.5 * delta)
    else:
        var head_height := _crouching_head_y if is_crouching else _standing_head_y
        head.position.y = move_toward(head.position.y, head_height, crouch_transition_speed * delta)

    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    var moving_on_ground := is_on_floor() and horizontal_speed > 0.25 and can_move

    var target_bob := 0.0
    var target_roll := 0.0
    var target_fov := _camera_base_fov

    if is_swimming:
        _swim_phase += delta * (1.9 + horizontal_speed * 1.1)
        target_bob = 0.012
        target_roll = -Input.get_axis("move_left", "move_right") * 0.025
        if survival_exerting and horizontal_speed > 0.6:
            target_fov = 81.0
    elif moving_on_ground:
        var sprinting := survival_exerting
        var frequency := walk_bob_frequency
        if is_crouching:
            frequency *= 0.75
            target_bob = crouch_bob_amount
        elif sprinting:
            frequency = sprint_bob_frequency
            target_bob = sprint_bob_amount
            target_fov = sprint_fov
        else:
            target_bob = walk_bob_amount

        _bob_phase += delta * frequency * (horizontal_speed / maxf(walk_speed, 0.01))
        target_roll = -Input.get_axis("move_left", "move_right") * 0.012
    else:
        _bob_phase = lerpf(_bob_phase, 0.0, smoothing)

    if survival_enabled and moving_on_ground and not is_swimming:
        target_roll += sin(_bob_phase) * (vitals.left_leg - vitals.right_leg) * 0.035
    var bob_y := sin(_bob_phase * 2.0) * target_bob
    var bob_x := cos(_bob_phase) * target_bob * 0.45
    camera.position = camera.position.lerp(
        _camera_base_position + Vector3(bob_x, bob_y, 0.0),
        smoothing
    )
    camera.rotation.z = lerpf(camera.rotation.z, target_roll, smoothing)
    camera.fov = lerpf(camera.fov, target_fov, smoothing)

func _toggle_mouse_capture() -> void:
    mouse_captured = not mouse_captured
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mouse_captured else Input.MOUSE_MODE_VISIBLE

func set_movement_enabled(enabled: bool) -> void:
    can_move = enabled
    if not enabled:
        velocity.x = 0.0
        velocity.z = 0.0

