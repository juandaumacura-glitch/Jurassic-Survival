extends "res://scripts/player_core.gd"

## Vida, sangrado, rastros y ruido.

signal noise_made(point: Vector3, radius: float)
signal survival_changed

var _spawn: Transform3D
var _step_time: float = 0.0
var _bleed_time: float = 0.0
var _drop_time: float = 0.0
var _clock: float = 0.0

func take_damage(amount: float, zone: StringName = &"torso") -> void:
    if respawn_protection > 0.0 or amount <= 0.0 or not is_finite(amount):
        return
    health = clampf(health - amount, 0.0, MAX_HEALTH)
    if survival_enabled:
        vitals.record_injury(zone, amount)
        vitals.severe_bleeding = vitals.severe_bleeding or amount >= 30.0
        _bleed_time = maxf(_bleed_time, survival_settings.bleed_duration)
    else:
        _bleed_time = 15.0
    if health <= 0.0:
        _respawn()  # Ya emite survival_changed con el estado restaurado.
        return
    survival_changed.emit()

func take_contact_damage(amount: float, contact_point: Vector3) -> void:
    # Contacto aproximado de la mecánica del juego; no hay esqueleto humano aún.
    var local := to_local(contact_point)
    var region: StringName = &"torso"
    if local.y < 0.65:
        region = &"left_leg" if local.x < 0.0 else &"right_leg"
    elif absf(local.x) > 0.45:
        region = &"arm"
    take_damage(amount, region)

func _respawn() -> void:
    if survival_enabled:
        # El objeto de la mano queda en el mundo anterior al teletransporte.
        var arm := camera.get_node_or_null("ArmRig")
        if is_instance_valid(arm):
            arm.release_object()
    global_transform = _spawn
    velocity = Vector3.ZERO
    health = MAX_HEALTH
    respawn_protection = 4.0
    _bleed_time = 0.0
    _drop_time = 0.0
    is_swimming = false
    scent.clear()
    vitals.reset()
    survival_exerting = false
    survival_changed.emit()

func is_bleeding() -> bool:
    return _bleed_time > 0.0

func can_sprint() -> bool:
    return not survival_enabled or vitals.can_sprint()

func survival_speed_factor() -> float:
    return vitals.speed_factor() if survival_enabled else 1.0

func pay_jump() -> bool:
    return not survival_enabled or vitals.pay_jump()

func can_apply_consumable(data: ConsumableData) -> bool:
    if not survival_enabled or data == null or health <= 0.0 or is_swimming:
        return false
    return (data.health_restore > 0.0 and health < MAX_HEALTH) \
        or (data.hydration > 0.0 and vitals.hydration < 100.0) \
        or (data.nutrition > 0.0 and vitals.nutrition < 100.0) \
        or (data.energy_restore > 0.0 and vitals.energy < 100.0) \
        or (data.stops_bleeding and is_bleeding())

func apply_consumable(data: ConsumableData) -> bool:
    if not can_apply_consumable(data):
        return false
    var previous_health := health
    health = clampf(health + maxf(0.0, data.health_restore), 0.0, MAX_HEALTH)
    vitals.recover_from_health(previous_health, health, MAX_HEALTH)
    vitals.hydration = clampf(vitals.hydration + data.hydration, 0.0, 100.0)
    vitals.nutrition = clampf(vitals.nutrition + data.nutrition, 0.0, 100.0)
    vitals.energy = clampf(vitals.energy + data.energy_restore, 0.0, 100.0)
    if data.stops_bleeding:
        _bleed_time = 0.0
        vitals.severe_bleeding = false
    # Las muestras de sangre antiguas conservan su caducidad natural.
    survival_changed.emit()
    return true

func _update_survival(delta: float) -> void:
    if not survival_enabled:
        return
    # También reconcilia vida completa restaurada por otros sistemas.
    vitals.recover_from_health(health, health, MAX_HEALTH)
    var moving := Vector2(velocity.x, velocity.z).length() > 0.35
    var change := vitals.advance(delta, moving, survival_exerting, is_swimming, is_bleeding())
    if not is_bleeding():
        vitals.severe_bleeding = false
    var previous_health := health
    health = clampf(health + change, 0.0, MAX_HEALTH)
    vitals.recover_from_health(previous_health, health, MAX_HEALTH)
    if health <= 0.0:
        _respawn()

func is_targetable() -> bool:
    return health > 0.0 and respawn_protection <= 0.0

func get_sight_height() -> float:
    return 1.0 if is_crouching else 1.6

func get_scent(from: Vector3, radius: float, after: float) -> Dictionary:
    for i in range(scent.size() - 1, -1, -1):
        var drop := scent[i]
        if drop.time <= after:
            break
        if from.distance_to(drop.position) <= radius:
            return drop
    return {}

func _update_scent(delta: float) -> void:
    _clock += delta
    _bleed_time = maxf(_bleed_time - delta, 0.0)
    _drop_time -= delta
    if _bleed_time > 0.0 and _drop_time <= 0.0:
        _drop_time = 1.0
        scent.append({"position": global_position, "time": _clock})
    while not scent.is_empty() and _clock - scent[0].time > 30.0:
        scent.pop_front()

func _emit_footsteps(delta: float) -> void:
    respawn_protection = maxf(respawn_protection - delta, 0.0)
    if is_swimming:
        return
    _step_time -= delta
    var speed := Vector2(velocity.x, velocity.z).length()
    if _step_time > 0.0 or speed < 1.0 or is_crouching or not is_on_floor():
        return
    _step_time = 0.4
    make_noise(global_position, 14.0 if speed > walk_speed + 0.5 else 6.0)

func make_noise(point: Vector3, radius: float) -> void:
    noise_made.emit(point, radius)
    get_tree().call_group("listeners", "hear_noise", point, radius)

func make_weapon_noise(point: Vector3, radius: float) -> void:
    noise_made.emit(point, radius)
    get_tree().call_group("listeners", "hear_weapon_noise", point, radius)

