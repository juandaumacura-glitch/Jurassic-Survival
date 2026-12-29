extends "res://scripts/creatures/dinosaur_health.gd"

## Necesidades, alimentación y ecología.

var _graze_goal := Vector3.ZERO
var _cover_time := 0.0
var _cover_goal := Vector3.ZERO
var _cover_found := false

var _food: Node3D
var _food_goal := Vector3.ZERO
var _food_visibility_left := 0.0
var _food_seen := false
var _food_unseen := 0.0
var _food_ignore_id := 0
var _food_ignore_time := 0.0
var pack_refresh := 0.0
var pack_flank_side := 1.0

func _try_eat() -> bool:
	if hunger < data.hungry_at:
		return false
	if data.diet == DinosaurData.Diet.HERBIVORE:
		if data.graze_rate <= 0.0 or NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map) == 0:
			return false
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(2.0, 6.0)
		_graze_goal = home + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		_graze_goal = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, _graze_goal)
		if dynamic_ai:
			ai_reason = "Pastorea por hambre"
		_change(State.GRAZE)
		_go_to(_graze_goal)
		return true
	if not data.eats_meat:
		return false
	var best: Node3D = null
	var best_distance := 25.0
	for node in get_tree().get_nodes_in_group("food"):
		var food := node as Node3D
		if not is_instance_valid(food) or food == self or food.is_queued_for_deletion() or not food.has_method("eat"):
			continue
		var distance := _distance_to(food.global_position)
		if distance >= best_distance:
			continue
		if dynamic_ai:
			if not DinosaurRelations.can_scavenge(self, food) or (_food_ignore_time > 0.0 and food.get_instance_id() == _food_ignore_id):
				continue
			if not perception.can_see_corpse(self, get_eye_position(), food):
				continue
		best = food
		best_distance = distance
	if best == null:
		return false
	if dynamic_ai:
		call("_ai_clear_tracking")
		ai_reason = "Carroña visible: se alimenta por hambre"
	_food = best
	_food_goal = best.global_position
	_food_visibility_left = 0.0
	_food_seen = true
	_food_unseen = 0.0
	_change(State.EAT)
	return true

func _clear_food_tracking() -> void:
	_food = null
	_food_seen = false
	_food_unseen = 0.0
	_food_visibility_left = 0.0
	_food_goal = Vector3.ZERO

func _abandon_food(reason: String) -> void:
	if is_instance_valid(_food):
		_food_ignore_id = _food.get_instance_id()
		_food_ignore_time = 8.0
	_clear_food_tracking()
	ai_reason = reason
	_change(State.WANDER)
	_calm_time = maxf(_calm_time, 2.0)

func _think_eat(delta: float) -> void:
	if not is_instance_valid(_food) or not _food.is_inside_tree() or _food.is_queued_for_deletion() \
			or not _food.is_in_group("food") or hunger <= 0.0:
		_clear_food_tracking()
		_change(State.WANDER)
		return
	if dynamic_ai:
		if not DinosaurRelations.can_scavenge(self, _food):
			_abandon_food("Carroña no apta")
			return
		_food_visibility_left -= delta
		if _food_visibility_left <= 0.0:
			_food_visibility_left = 0.25
			_food_seen = perception.can_see_corpse(self, get_eye_position(), _food)
			if _food_seen:
				_food_goal = _food.global_position
				_food_unseen = 0.0
		if not _food_seen:
			_food_unseen += delta
			if _food_unseen > 3.0:
				_abandon_food("Carroña: perdió contacto")
				return
	else:
		_food_goal = _food.global_position
	if _distance_to(_food_goal) > 1.8:
		_go_to(_food_goal)
		if _state_time > 15.0:
			if dynamic_ai:
				_abandon_food("Carroña fuera de alcance")
			else:
				_calm_time = 6.0
				_change(State.WANDER)
		return
	_has_destination = false
	_face(_food_goal, delta)
	if dynamic_ai and (not perception.can_see_corpse(self, get_eye_position(), _food) \
			or global_position.distance_to(_food.global_position) > 2.0):
		# Nunca consumir a través de un muro ni desde una plataforma.
		if _state_time > 15.0:
			_abandon_food("Carroña inaccesible")
		return
	var eaten: float = _food.eat(delta * 8.0)
	hunger = maxf(hunger - eaten * 3.0, 0.0)
	health = minf(health + eaten, max_health)


## Comida para otros: solo cuando está muerto.

func _eat_impl(amount: float) -> float:
	# El contrato también protege llamadas directas, no solo la selección de IA.
	if state != State.DEAD or not is_inside_tree() or is_queued_for_deletion() or not is_in_group("food"):
		return 0.0
	if not is_finite(amount) or amount <= 0.0:
		return 0.0
	if not is_finite(meat) or meat <= 0.0:
		meat = 0.0
		remove_from_group("food")
		return 0.0
	var taken := minf(amount, meat)
	meat -= taken
	if meat <= 0.0:
		remove_from_group("food")
	return taken

func _think_graze(delta: float) -> void:
	if advanced_ecology and _pack_is_separated(15.0):
		_change(State.WANDER)
		return
	if hunger <= data.hungry_at * 0.30:
		_change(State.WANDER)
		return
	if _distance_to(_graze_goal) > 1.35:
		_go_to(_graze_goal)
		if _state_time > 18.0:
			_change(State.WANDER)
		return
	_has_destination = false
	_face(_graze_goal + Vector3(cos(_state_time * 0.7), 0.0, sin(_state_time * 0.7)), delta)
	hunger = maxf(hunger - data.graze_rate * delta, 0.0)
	if _state_time > 12.0 and hunger > data.hungry_at * 0.30:
		_change(State.WANDER)


# --- Objetivos --------------------------------------------------------------

func _clear_cover() -> void:
	_cover_time = 0.0
	_cover_goal = Vector3.ZERO
	_cover_found = false

func _flank_with_cover(flank: Vector3) -> Vector3:
	if _cover_time <= 0.0:
		_cover_time = 1.0
		_cover_goal = _find_cover(flank)
		_cover_found = _cover_goal != Vector3.ZERO
	return _cover_goal if _cover_found and _distance_to(_cover_goal) > 1.3 else flank

func _find_cover(flank: Vector3) -> Vector3:
	if not _valid(_target):
		return Vector3.ZERO
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return Vector3.ZERO
	var space := get_world_3d().direct_space_state
	var eye := _target.global_position + Vector3.UP * 1.4
	var best := Vector3.ZERO
	var score := INF
	for offset in [Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
		var point := NavigationServer3D.map_get_closest_point(map, flank + offset)
		var distance := _distance_to(point)
		if distance < 1.3 or distance > 12.0:
			continue
		var excluded: Array[RID] = [get_rid()]
		if _target is CollisionObject3D:
			excluded.append(_target.get_rid())
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, point + Vector3.UP, 1, excluded))
		var obscured := (not hit.is_empty() and hit.collider is StaticBody3D) or Perception.line_has_foliage(space,eye,point+Vector3.UP)
		if obscured and distance < score:
			best = point
			score = distance
	return best

func _update_ecology(delta: float) -> void:
	_cover_time = maxf(0.0, _cover_time - delta)
	_food_ignore_time = maxf(0.0, _food_ignore_time - delta)
	var moving_fast := Vector2(velocity.x, velocity.z).length() > walk_speed * 1.5
	stamina = clampf(stamina + (-8.0 if moving_fast else 12.0) * delta, 0.0, 100.0)
	memory_time = maxf(0.0, memory_time - delta)
	pack_refresh -= delta
	if dynamic_ai and pack_refresh > 0.0 and (data.pack.is_empty() or _valid(pack_leader)):
		return
	pack_refresh = 0.65
	pack_leader = null
	pack_flank_side = 1.0
	if not data.pack.is_empty():
		pack_leader = self
		var earlier := 0
		for member: DinosaurCore in living_dinosaurs():
			if shares_pack_with(member) and _valid(member):
				if dynamic_ai and member != self and String(member.name) < String(name):
					earlier += 1
				if member.health > pack_leader.health + 0.1 or (absf(member.health - pack_leader.health) <= 0.1 and member.get_index() < pack_leader.get_index()):
					pack_leader = member
		if dynamic_ai and pack_leader != self and String(pack_leader.name) < String(name):
			earlier -= 1
		pack_flank_side = 1.0 if earlier % 2 == 0 else -1.0


# --- Depuración -------------------------------------------------------------

