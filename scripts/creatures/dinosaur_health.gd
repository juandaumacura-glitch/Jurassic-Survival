extends "res://scripts/creatures/dinosaur_movement.gd"

## Vida, daño localizado y muerte.

var _player: PlayerController
var _calm_time := 0.0
var _distress_cooldown := 0.0

func apply_leg_damage(index: int, amount: float, point: Vector3, direction: Vector3, attacker: Node3D = null) -> void:
	if index not in [0, 1]:
		apply_damage(amount, point, direction, attacker, false)
		return
	if state == State.DEAD or amount <= 0.0 or not is_finite(amount):
		return
	leg_injury[index] = clampf(leg_injury[index] + amount / 55.0, 0.0, 1.0)
	apply_damage(amount, point, direction, attacker, false)

func _apply_damage_impl(amount: float, point: Vector3, direction: Vector3,
		attacker: Node3D = null, classify_leg: bool = true) -> void:
	if state == State.DEAD or amount <= 0.0 or not is_finite(amount):
		return
	# La cápsula de movimiento puede quedar delante del collider de una pata;
	# solo se clasifica un impacto bajo y lateral que esté cerca del miembro.
	if classify_leg and is_instance_valid(locomotion) and amount > 0.0:
		var leg: int = locomotion.leg_at_point(point)
		if leg >= 0:
			leg_injury[leg] = clampf(leg_injury[leg] + amount / 55.0, 0.0, 1.0)
	health = maxf(health - amount, 0.0)
	if advanced_ecology and amount > 0.0:
		memory_time = 45.0
		memory_position = attacker.global_position if not dynamic_ai and is_instance_valid(attacker) and attacker.is_inside_tree() else point - direction.normalized() * 3.0
	if health <= 0.0:
		_die()
		return
	if balance_enabled and amount >= 28.0 and Vector2(velocity.x, velocity.z).length() > 3.8:
		request_stumble(0.8, direction.dot(global_basis.x))
	if attacker == null and not dynamic_ai:
		attacker = _player
	if dynamic_ai and (not _valid(attacker) or attacker == self or DinosaurRelations.same_pack(self, attacker)):
		attacker = null
	if data.diet == DinosaurData.Diet.HERBIVORE and _distress_cooldown <= 0.0:
		_broadcast_distress()
	var source := point - direction.normalized() * 8.0
	if dynamic_ai:
		# El golpe informa su origen; solo se mantiene un atacante confirmado.
		if health <= flee_health or data.timid:
			_flee_from_point(source)
			return
		# El radio de aviso NO limita la identificación de un daño real.
		# Guardar el alcance acotado de la respuesta; la visión se verifica
		# por separado antes de seleccionar o alcanzar al agresor.
		if attacker != null:
			var distance := global_position.distance_to(attacker.global_position)
			var recognition := maxf(8.0, maxf(data.sight_range, DinosaurDefensePolicy.release(self)))
			if distance <= recognition:
				var radius := DinosaurDefensePolicy.damage_radius(self, distance)
				if attacker == ai_attacker and ai_defense_time > 0.0:
					radius = maxf(radius, ai_retaliation_radius)
				ai_attacker = attacker
				ai_defense_time = 12.0
				ai_retaliation_radius = radius
				_calm_time = 0.0
		# Una advertencia activa conserva su presupuesto; no cambia a
		# investigación por cada impacto ni olvida la intención defensiva.
		if state not in [State.ATTACK, State.STALK, State.FLEE, State.THREATEN]:
			investigate(source)
		return
	if data.territorial and data.diet == DinosaurData.Diet.HERBIVORE \
			and health > flee_health * 0.45 \
			and attacker is DinosaurCore and attacker.data.diet == DinosaurData.Diet.CARNIVORE:
		_target = attacker
		perception.last_seen = attacker.global_position
		perception.time_unseen = 0.0
		_change(State.ATTACK)
		return
	if health <= flee_health or data.timid:
		if attacker != null and _distance_to(attacker.global_position) < 20.0:
			source = attacker.global_position
		_flee_from_point(source)
		return
	_calm_time = 0.0
	if attacker != null and attacker != _target and _distance_to(attacker.global_position) < 8.0:
		_target = attacker
		perception.last_seen = attacker.global_position
		perception.time_unseen = 0.0
		_change(State.ATTACK)
	elif perception.sees_target:
		_change(State.ATTACK)
	elif state != State.ATTACK:
		investigate(source)


## Un herbívoro herido alerta a los vecinos: los huidizos escapan y los depredadores investigan.

func _broadcast_distress() -> void:
	_distress_cooldown = 4.0
	for other: DinosaurCore in living_dinosaurs():
		if other == self or not other.is_targetable():
			continue
		if _distance_to(other.global_position) <= 34.0:
			other.hear_noise(global_position, 34.0)

func _die() -> void:
	if dynamic_ai:
		call("_ai_clear_tracking")
	_change(State.DEAD)
	remove_from_group("listeners")
	add_to_group("food")
	collision_layer = 0
	var hitbox := get_node_or_null("Hitbox") as CollisionObject3D
	if hitbox != null:
		hitbox.collision_layer = 0
	if is_instance_valid(locomotion):
		locomotion.disable_leg_hitboxes()
	fall_side = 1.0 if fall_side >= 0.0 else -1.0
	balance = Balance.FALL
	velocity.x = 0.0
	velocity.z = 0.0


# --- Movimiento -------------------------------------------------------------

func _flee_from_point(point: Vector3, announce: bool = true) -> void:
	if dynamic_ai and state != State.FLEE:
		call("_ai_prepare_flee")
	if announce and data.diet == DinosaurData.Diet.HERBIVORE and _distress_cooldown <= 0.0:
		_broadcast_distress()
	_flee_from = point
	if state != State.FLEE:
		_change(State.FLEE)
		_pick_flee_point()
	else:
		# Alarmas repetidas no prolongan indefinidamente una huida dinámica.
		if not dynamic_ai:
			_state_time = 0.0
