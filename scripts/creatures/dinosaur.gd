extends "res://scripts/creatures/dinosaur_debug.gd"
class_name Dinosaur

func _ready() -> void:
	if data == null:
		data = DinosaurData.new()
	else:
		data.apply_to(self)
	add_to_group("dinosaurs")
	health = max_health
	home = global_position
	territory_center = global_position
	_stuck_origin = global_position
	add_to_group("listeners")
	locomotion = DinosaurLocomotion.new()
	locomotion.name = "Locomotion"
	add_child(locomotion)
	locomotion.setup(self)
	caution = 0.25 + float(abs(str(name).hash()) % 65) / 100.0
	if dynamic_ai:
		perception.close_range = maxf(perception.close_range, bite_range + 0.4)
		var variation := (caution - 0.5) * 0.4
		caution = clampf(1.0 - data.boldness + variation, 0.05, 0.95)
		ai_curiosity = clampf(data.curiosity + variation, 0.05, 1.0)
		ai_persistence = clampf(data.persistence - variation, 0.05, 1.0)
		ai_cooperation = clampf(data.cooperation - variation, 0.0, 1.0)
	ai_decision_left = caution * data.decision_interval

func _physics_process(delta: float) -> void:
	_turned_this_tick = false
	balance_cooldown = maxf(0.0, balance_cooldown - delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	if state == State.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		move_and_slide()
		_animate(delta)
		_update_debug()
		return

	if global_position.y < -10.0:
		global_position = home
		velocity = Vector3.ZERO

	if not is_instance_valid(_player) or not _player.is_inside_tree() or _player.is_queued_for_deletion():
		_player = null
		for node in get_tree().get_nodes_in_group("player"):
			if node is PlayerController and node.is_inside_tree() and not node.is_queued_for_deletion():
				_player = node
				break
	# Las referencias tipadas a nodos liberados se normalizan antes de
	# pasarlas a percepción o a módulos con contratos Node3D.
	if not is_instance_valid(_target):
		_target = null
	if not is_instance_valid(_food):
		_food = null
	_state_time += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_calm_time = maxf(_calm_time - delta, 0.0)
	weapon_alert_time = maxf(0.0, weapon_alert_time - delta)
	_distress_cooldown = maxf(0.0, _distress_cooldown - delta)

	hunger = minf(hunger + data.hunger_rate * delta, 100.0)
	if advanced_ecology:
		_update_ecology(delta)
	if dynamic_ai:
		_tick_dynamic(delta)
	if balance != Balance.STABLE:
		_update_balance(delta)
		_animate(delta)
		_update_debug()
		return
	_select_target()
	perception.update(delta, self, get_eye_position(), _target)
	if dynamic_ai and perception.sees_target:
		ai_seen = true
	if perception.sees_target and _target is CharacterBody3D:
		var v: Vector3 = _target.velocity
		if Vector2(v.x, v.z).length() > 0.5:
			_last_dir = Vector3(v.x, 0.0, v.z).normalized()
	_think(delta)
	_move(delta)
	_animate(delta)
	_update_debug()


# --- Decisiones -------------------------------------------------------------


# El comportamiento especializado vive en las capas heredadas de scripts/creatures/.
