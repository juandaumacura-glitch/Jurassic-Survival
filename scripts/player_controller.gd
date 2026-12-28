extends "res://scripts/player_movement.gd"
class_name PlayerController

func _ready() -> void:
    # Duplica la forma para no modificar accidentalmente un recurso compartido.
    _capsule = body_collision.shape.duplicate() as CapsuleShape3D
    body_collision.shape = _capsule
    standing_height = maxf(standing_height, _capsule.radius * 2.0)
    crouching_height = clampf(crouching_height, _capsule.radius * 2.0, standing_height)
    _capsule.height = standing_height
    body_collision.position.y = standing_height * 0.5

    _standing_head_y = head.position.y
    _crouching_head_y = _standing_head_y - (standing_height - crouching_height)
    _camera_base_position = camera.position
    _camera_base_fov = camera.fov

    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    mouse_captured = true

    add_to_group("player")
    _spawn = global_transform
    if survival_settings == null:
        survival_settings = SurvivalSettings.new()
    vitals.settings = survival_settings

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("pause_game"):
        _toggle_mouse_capture()
        get_viewport().set_input_as_handled()
        return

    if event is InputEventMouseButton and event.pressed and not mouse_captured:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        mouse_captured = true

    if event is InputEventMouseMotion and can_move and mouse_captured:
        rotate_y(-event.relative.x * mouse_sensitivity)
        var limit := deg_to_rad(vertical_limit_degrees)
        _target_pitch = clampf(
            _target_pitch - event.relative.y * mouse_sensitivity,
            -limit,
            limit
        )

func _physics_process(delta: float) -> void:
    # Red de seguridad ante una caída fuera del escenario sin suelo.
    if global_position.y < -20.0:
        _respawn()
        return
    survival_exerting = false
    if is_swimming:
        _update_swimming(delta)
    else:
        _update_crouch(delta)
        _update_movement(delta)
    _update_camera(delta)
    if is_swimming:
        _emit_swim_noise(delta)
        respawn_protection = maxf(respawn_protection - delta, 0.0)
    else:
        _emit_footsteps(delta)
    _update_survival(delta)
    _update_scent(delta)

