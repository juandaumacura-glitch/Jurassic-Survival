extends "res://scripts/player_arm_grab.gd"

## Equipo, intercambio y soporte de espalda.

func _create_back_rig() -> void:
    back_mount = Node3D.new()
    back_mount.name = "BackMount"
    _player.add_child(back_mount)
    back_mount.basis = Basis(Vector3.BACK, -0.38) * Basis(Vector3.RIGHT, PI * 0.5)
    inspection_body = Node3D.new()
    inspection_body.name = "BackInspectionBody"
    _player.add_child(inspection_body)
    _proxy_box("Torso", Vector3(0, 1.08, 0), Vector3(0.48, 0.65, 0.31), arm_color)
    _proxy_box("Head", Vector3(0, 1.59, 0), Vector3(0.28, 0.30, 0.27), hand_color)
    _proxy_box("LeftLeg", Vector3(-0.13, 0.39, 0), Vector3(0.22, 0.68, 0.24), Color(0.17, 0.21, 0.19))
    _proxy_box("RightLeg", Vector3(0.13, 0.39, 0), Vector3(0.22, 0.68, 0.24), Color(0.17, 0.21, 0.19))
    var strap := _proxy_box("BackStrap", Vector3(0, 1.08, 0.18), Vector3(0.10, 0.67, 0.055), Color(0.08, 0.09, 0.08))
    strap.rotation.z = -0.38
    inspection_body.hide()
    inspection_camera = Camera3D.new()
    inspection_camera.name = "BackInspectionCamera"
    _player.add_child(inspection_camera)
    inspection_camera.position = Vector3(0.85, 1.58, 2.75)
    inspection_camera.rotation = Vector3(-0.15, 0.30, 0)
    inspection_camera.fov = 66.0
    _update_back_mount()

func _proxy_box(node_name: String, pos: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
    var m := MeshInstance3D.new()
    m.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = size
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    m.mesh = mesh
    m.material_override = mat
    inspection_body.add_child(m)
    m.position = pos
    return m

func toggle_inspection() -> void:
    if not is_active_node(inspection_body) or not is_active_node(inspection_camera):
        return
    inspection_active = not inspection_active
    inspection_body.visible = inspection_active
    if inspection_active:
        inspection_camera.make_current()
    else:
        camera.make_current()

func _update_back_mount() -> void:
    if not is_active_node(_player) or not is_active_node(back_mount):
        return
    var capsule := _player.get_node("CollisionShape3D").shape as CapsuleShape3D
    var height := capsule.height
    var ratio := clampf(height / maxf(_player.standing_height, 0.1), 0.6, 1.0)
    back_mount.position = Vector3(0.09, 1.07 * ratio, 0.28)
    inspection_body.scale.y = ratio
    if is_active_node(back_weapon):
        back_weapon.global_transform = back_mount.global_transform
    else:
        _forget_inactive_back_weapon()

func _forget_inactive_back_weapon() -> void:
    # Si se separó sin destruirse, no dejarlo congelado de forma permanente.
    if is_instance_valid(back_weapon) and not back_weapon.is_queued_for_deletion():
        back_weapon.restore_from_back()
    back_weapon = null


## Q: mano -> espalda, espalda -> mano o intercambio de ambos.
## Nunca intercambia un objeto que no sea equipo.

func swap_equipment() -> bool:
    if not is_active_node(_player) or not is_active_node(back_mount):
        return false
    if not is_active_node(back_weapon):
        _forget_inactive_back_weapon()
    if not has_held_body():
        release_object()
    var incoming := back_weapon
    if has_held_body() and not held_body is Weapon:
        return false
    var outgoing := held_body as Weapon
    if outgoing == null and incoming == null:
        return false
    if outgoing != null:
        if not outgoing.store_on_back():
            return false
        _leaving.erase(outgoing)
        outgoing.remove_collision_exception_with(_player)
        var callback := _on_thrown_impact.bind(outgoing)
        if outgoing.body_entered.is_connected(callback):
            outgoing.body_entered.disconnect(callback)
    held_body = null
    back_weapon = outgoing
    if incoming != null:
        var target := incoming.get_hold_transform(camera, false, _player)
        incoming.global_transform = target
        incoming.restore_from_back()
        incoming.add_collision_exception_with(_player)
        in_hand_reset(incoming)
    _update_back_mount()
    var sound_source := outgoing if outgoing != null else incoming
    sound_source.play_event(EQUIP_SOUND, _player.global_position + Vector3.UP, _player, 0.0, -16.0)
    return true

func in_hand_reset(item: Weapon) -> void:
    held_body = item
    _stretch_time = 0.0
    _leaving.erase(item)
    item.sleeping = false


## X: deja el equipo de la espalda como objeto físico sin tocar el de la mano.

func drop_back_weapon() -> bool:
    if not is_active_node(back_weapon):
        _forget_inactive_back_weapon()
        return false
    if not is_active_node(back_mount) or not is_active_node(_player):
        return false
    var item := back_weapon
    back_weapon = null
    item.global_position = back_mount.global_position + _player.global_basis.x * 0.45
    item.restore_from_back()
    item.add_collision_exception_with(_player)
    _leaving.append(item)
    item.linear_velocity = _player.velocity + _player.global_basis.x * 0.6
    item.play_event(EQUIP_SOUND, item.global_position, _player, 0.0, -16.0)
    return true

func use_weapon() -> void:
    if has_held_body() and held_body is Weapon:
        held_body.use(camera, _player)

