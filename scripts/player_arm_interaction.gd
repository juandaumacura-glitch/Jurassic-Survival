extends "res://scripts/player_arm_visuals.gd"
class_name PlayerArmInteraction

func _ready() -> void:
    _create_arm_visuals()

    # El rayo nace dentro de la cápsula del jugador: excluir el CharacterBody3D
    # evita que la primera colisión sea el propio personaje.
    var player_body := camera.get_parent().get_parent() as CollisionObject3D
    _player = player_body as PlayerController
    if player_body != null:
        interaction_ray.add_exception(player_body)

    _create_back_rig.call_deferred()
    interaction_ray.collision_mask = 0xFFFFFFFF
    interaction_ray.target_position = Vector3(0.0, 0.0, -max_grab_distance)
    interaction_ray.enabled = true

func _unhandled_input(event: InputEvent) -> void:
    if not is_active_node(_player):
        return
    if event.is_action_pressed("inspect_back") and not event.is_echo():
        toggle_inspection()
        get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("swap_equipment") and not event.is_echo():
        swap_equipment()
        get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("drop_back") and not event.is_echo():
        drop_back_weapon()
        get_viewport().set_input_as_handled()
        return
    if inspection_active:
        return
    if event.is_action_pressed("interact"):
        if has_held_body():
            release_object()
        else:
            try_grab_object()
        get_viewport().set_input_as_handled()
    elif event.is_action_pressed("throw_object") and has_held_body():
        throw_object()
        get_viewport().set_input_as_handled()
    elif event.is_action_pressed("use_weapon") and _player.mouse_captured:
        # Sin ratón capturado, el clic solo sirve para volver a capturarlo.
        if has_held_body() and held_body is PhysicalConsumable:
            use_consumable()
            get_viewport().set_input_as_handled()
        else:
            use_weapon()

func _physics_process(delta: float) -> void:
    if not is_active_node(_player):
        return
    _update_back_mount()
    _restore_player_collisions()
    if not has_held_body():
        release_object()
        return

    # Si el objeto se congela o deja de ser dinámico por otro sistema, soltarlo.
    if held_body.freeze or held_body.mass > max_grab_mass:
        release_object()
        return

    _apply_hold_spring(delta)

func _process(delta: float) -> void:
    _update_arm_pose(delta)


func use_consumable() -> bool:
    # Solo el objeto actualmente en la mano, sin ranuras ni duplicación.
    var item := held_body as PhysicalConsumable if has_held_body() else null
    if item == null or not item.has_portion() or inspection_active or not _player.can_move:
        return false
    if not _player.can_apply_consumable(item.data):
        return false
    var data := item.data
    if not item.take_portion():
        return false
    if item.is_queued_for_deletion():
        release_object()
    return _player.apply_consumable(data)
