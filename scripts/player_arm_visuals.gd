extends "res://scripts/player_arm_equipment.gd"

## Malla procedural del brazo y postura de la mano.

var _hand_position := Vector3(0.36, -0.43, -0.62)
var _arm_origin := Vector3(0.28, -0.34, -0.42)

func _create_arm_visuals() -> void:
    arm_material = StandardMaterial3D.new()
    arm_material.albedo_color = arm_color
    arm_material.roughness = 0.92

    hand_material = StandardMaterial3D.new()
    hand_material.albedo_color = hand_color
    hand_material.roughness = 0.9

    var capsule := CapsuleMesh.new()
    capsule.radius = 0.075
    capsule.height = 0.48
    forearm = MeshInstance3D.new()
    forearm.name = "ProceduralForearm"
    forearm.mesh = capsule
    forearm.material_override = arm_material
    add_child(forearm)

    var palm := SphereMesh.new()
    palm.radius = 0.105
    palm.height = 0.19
    hand = MeshInstance3D.new()
    hand.name = "ProceduralHand"
    hand.mesh = palm
    hand.material_override = hand_material
    hand.scale = Vector3(1.0, 0.78, 0.65)
    add_child(hand)

    # Un pulgar sencillo ayuda a leer la silueta de la mano en primera persona.
    var thumb_mesh := SphereMesh.new()
    thumb_mesh.radius = 0.06
    thumb_mesh.height = 0.12
    var thumb := MeshInstance3D.new()
    thumb.name = "Thumb"
    thumb.mesh = thumb_mesh
    thumb.material_override = hand_material
    thumb.position = Vector3(-0.075, -0.015, 0.045)
    thumb.rotation.z = deg_to_rad(-35.0)
    thumb.scale = Vector3(0.55, 0.9, 0.8)
    hand.add_child(thumb)

func _update_arm_pose(delta: float) -> void:
    if is_active_node(_player) and _player.is_swimming and not has_held_body():
        var swim_phase := _player.get_swim_phase()
        _target_hand_position = Vector3(0.34 + sin(swim_phase) * 0.18,
            -0.32 + cos(swim_phase * 2.0) * 0.08, -0.55 - maxf(cos(swim_phase), 0.0) * 0.18)
    elif has_held_body() and held_body is Weapon:
        _target_hand_position = camera.to_local(held_body.global_transform * held_body.grip_point)
        _hand_position = _target_hand_position  # La mano no se retrasa.
    elif has_held_body():
        _target_hand_position = Vector3(0.22, -0.18, -hold_distance)
    else:
        var candidate := _get_candidate()
        if candidate != null:
            var hit_point: Vector3 = interaction_ray.get_collision_point()
            var local_hit := camera.to_local(hit_point)
            var reach_vector := local_hit - _arm_origin
            var reach_distance := minf(reach_vector.length(), max_reach)
            if reach_vector.length() > 0.001:
                _target_hand_position = _arm_origin + reach_vector.normalized() * reach_distance
        else:
            _target_hand_position = Vector3(0.36, -0.43, -0.62)

    var blend := 1.0 - exp(-arm_smoothing * delta)
    _hand_position = _hand_position.lerp(_target_hand_position, blend)
    hand.position = _hand_position

    var segment := _hand_position - _arm_origin
    forearm.position = _arm_origin + segment * 0.48
    if segment.length() > 0.001:
        forearm.quaternion = Quaternion(Vector3.UP, segment.normalized())
        forearm.scale = Vector3(1.0, maxf(segment.length() / 0.48, 0.2), 1.0)

