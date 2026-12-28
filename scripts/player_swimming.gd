extends "res://scripts/player_survival.gd"

## Natación y estados de agua.

var _swim_phase: float = 0.0
var _swim_noise_time: float = 0.0

func set_water_state(in_water: bool, surface_y: float, bottom_y: float) -> void:
    water_surface_y = surface_y
    water_bottom_y = bottom_y
    if in_water and not is_swimming:
        is_swimming = true
        is_crouching = false
        _step_time = 0.0
        velocity.y = clampf(velocity.y, -2.0, 1.2)
    elif not in_water and is_swimming:
        is_swimming = false
        velocity.y = minf(velocity.y, 0.0)

func get_swim_phase() -> float:
    return _swim_phase


## Gota de sangre más reciente dentro del alcance y posterior a "after".

func _update_swimming(delta: float) -> void:
    if not can_move:
        velocity.x = move_toward(velocity.x, 0.0, swim_acceleration * delta)
        velocity.z = move_toward(velocity.z, 0.0, swim_acceleration * delta)
    else:
        var swim_input := Input.get_vector(
            "move_left", "move_right", "move_forward", "move_back"
        )
        var swim_direction := (global_basis * Vector3(swim_input.x, 0.0, swim_input.y))
        swim_direction.y = 0.0
        swim_direction = swim_direction.normalized()
        var sprinting := Input.is_action_pressed("sprint") and swim_input.length() > 0.1 and can_sprint()
        survival_exerting = sprinting
        var speed_limit := (swim_sprint_speed if sprinting else swim_speed) * survival_speed_factor()
        var horizontal := Vector2(velocity.x, velocity.z)
        var target := Vector2(swim_direction.x, swim_direction.z) * speed_limit * swim_input.length()
        horizontal = horizontal.move_toward(target, swim_acceleration * delta)
        velocity.x = horizontal.x
        velocity.z = horizontal.y

    var target_depth := swim_submerge_depth
    if can_move and Input.is_action_pressed("jump"):
        target_depth = 1.12
    elif can_move and Input.is_action_pressed("crouch"):
        target_depth += max_dive_depth
    var desired_y := maxf(water_surface_y - target_depth, water_bottom_y + 0.12)
    var vertical_error := desired_y - global_position.y
    velocity.y += (vertical_error * swim_buoyancy - velocity.y * swim_drag) * delta
    velocity.y = clampf(velocity.y, -swim_vertical_speed, swim_vertical_speed)
    move_and_slide()

func _emit_swim_noise(delta: float) -> void:
    _swim_noise_time -= delta
    if _swim_noise_time <= 0.0 and Vector2(velocity.x, velocity.z).length() > 0.7:
        _swim_noise_time = 1.8
        make_noise(global_position, 3.5)

