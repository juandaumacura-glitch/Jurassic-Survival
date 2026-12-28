extends "res://scripts/creatures/dinosaur_rig_base.gd"
class_name DinosaurLocomotion

## Animación, IK, hitboxes y actualización del rig.

func start_bite() -> void:
	if dino.data.attack_style == DinosaurData.AttackStyle.TAIL_SWING:
		tail_swing_time = 0.48
	else:
		bite_time = 0.24

func tick(delta: float, falling: float, stumble: float, down_side: float) -> void:
	if feet.is_empty():
		return
	var origin := dino.global_position
	var movement := origin - last_origin
	if movement.length() > 2.0:
		ready_feet = false
	var horizontal := Vector3(movement.x, 0, movement.z) / maxf(delta, 0.001)
	speed = lerpf(speed, horizontal.length(), 1.0 - exp(-14.0 * delta))
	var turn := angle_difference(last_yaw, dino.rotation.y) / maxf(delta, 0.001)
	yaw_rate = lerpf(yaw_rate, clampf(turn, -6.0, 6.0), 1.0 - exp(-7.0 * delta))
	var accel := clampf((speed - previous_speed) / maxf(delta, 0.001), -10.0, 10.0)
	previous_speed = speed
	last_origin = origin
	last_yaw = dino.rotation.y
	cycle += delta * (2.0 + speed * 2.8)
	bite_time = maxf(0.0, bite_time - delta)
	tail_swing_time = maxf(0.0, tail_swing_time - delta)
	var is_dead := dino.state == DinosaurCore.State.DEAD
	fall_amount = move_toward(fall_amount, 1.0 if is_dead else falling, delta * (3.0 if falling > fall_amount or is_dead else 2.2))
	var low := -0.22 if dino.state in [DinosaurCore.State.STALK, DinosaurCore.State.REST] else -minf(0.075, speed * 0.012)
	var slope_pitch := 0.0
	var slope_roll := 0.0
	if dino.is_on_floor():
		var n := dino.global_basis.inverse() * dino.get_floor_normal()
		slope_pitch = clampf(atan2(n.z, n.y) * 0.55, -0.15, 0.15)
		slope_roll = clampf(-atan2(n.x, n.y) * 0.55, -0.15, 0.15)
	var left_injury := dino.leg_injury.x
	var right_injury := dino.leg_injury.y
	var limp := left_injury - right_injury
	var weight_shift := 0.0
	if speed > 0.15:
		var support := (1.0 if feet[0].grounded else -1.0) if feet[0].grounded != feet[1].grounded else 0.0
		weight_shift = -limp * 0.09 + support * absf(limp) * 0.07
	var bob := sin(cycle * 2.0) * minf(0.065, speed * 0.018)
	bob -= absf(limp) * minf(speed * 0.025, 0.09) * (0.5 + 0.5 * sin(cycle))
	model.position.y = lerpf(model.position.y, lerpf(low + bob, 0.56, fall_amount), 1.0 - exp(-9.0 * delta))
	model.rotation.z = lerpf(model.rotation.z, lerpf(clampf(-yaw_rate * speed * 0.027, -0.28, 0.28) + stumble * 0.18 * down_side + slope_roll + weight_shift, down_side * 1.48, fall_amount), 1.0 - exp(-8.0 * delta))
	model.rotation.x = lerpf(model.rotation.x, lerpf(clampf(accel * 0.014, -0.14, 0.14) - stumble * 0.28 + slope_pitch, -0.08, fall_amount), 1.0 - exp(-9.0 * delta))
	var pitch := -0.75 if dino.state in [DinosaurCore.State.EAT, DinosaurCore.State.GRAZE] else (0.32 if dino.state == DinosaurCore.State.THREATEN else 0.0)
	var gape := 0.0
	if dino._windup >= 0.0:
		gape = 0.82
		pitch = 0.22
	elif bite_time > 0.0:
		gape = 0.08 + sin((1.0 - bite_time / 0.24) * PI) * 0.15
		pitch = -0.40 * bite_time / 0.24
	elif dino.state == DinosaurCore.State.EAT:
		gape = 0.17 + sin(cycle * 3.0) * 0.12
	elif dino.state == DinosaurCore.State.THREATEN:
		gape = 0.35
	dino.head_pivot.rotation.x = lerpf(dino.head_pivot.rotation.x, pitch, 1.0 - exp(-12.0 * delta))
	jaw.rotation.x = lerpf(jaw.rotation.x, -gape * (1.0 - fall_amount), 1.0 - exp(-22.0 * delta))
	for i in tail.size():
		var wave := sin(cycle - i * 0.85) * minf(0.17, speed * 0.045)
		var swing := sin((0.48 - tail_swing_time) / 0.48 * PI) * 0.85 if tail_swing_time > 0.0 else 0.0
		var target := clampf(-yaw_rate * (0.11 + i * 0.025) + wave + swing * (1.0 if i > 0 else 0.45), -0.90, 0.90)
		tail[i].rotation.y = lerpf(tail[i].rotation.y, target * (1.0 - fall_amount), 1.0 - exp(-(8.0 - i * 1.5) * delta))
		tail[i].rotation.x = lerpf(tail[i].rotation.x, -model.rotation.x * 0.45 + fall_amount * 0.10, 1.0 - exp(-7.0 * delta))
	for i in front_legs.size():
		var phase := 0.0 if i == 0 else PI
		var fore_swing := sin(cycle + phase) * minf(0.24, speed * 0.055)
		front_legs[i].rotation.x = lerpf(front_legs[i].rotation.x, fore_swing * (1.0 - fall_amount), 1.0 - exp(-10.0 * delta))
	if not ready_feet:
		_init_feet()
	if not dino.is_on_floor() or fall_amount > 0.10:
		for i in 2:
			var f := feet[i]
			f.grounded = false
			f.progress = 1.0
			var tucked := model.to_global(Vector3(-0.34 if i == 0 else 0.34, 0.32, 0.22))
			f.point = f.point.lerp(tucked, 1.0 - exp(-14.0 * delta))
			_pose_leg(i, f.point, model.global_basis.y, -model.global_basis.z)
		ready_feet = false
		return
	# Un apoyo permanece fijo hasta que el otro pie termina el paso.
	var other := feet[1 - next_foot]
	var active := feet[next_foot]
	if active.progress >= 1.0 and other.progress >= 1.0:
		var candidate := next_foot
		var base := _nominal(candidate)
		var drift := Vector2(base.x - active.planted.x, base.z - active.planted.z).length()
		var other_base := _nominal(1 - candidate)
		var other_drift := Vector2(other_base.x - other.planted.x, other_base.z - other.planted.z).length()
		if other_drift > drift + 0.16:
			candidate = 1 - candidate
			base = other_base
			drift = other_drift
		if drift > (0.18 if speed < 0.20 else 0.29) or not feet[candidate].grounded:
			var injury := dino.leg_injury[candidate]
			var duration := clampf(0.34 - speed * 0.040, 0.11, 0.34) * (1.0 + injury * 0.42)
			var stride_factor := 1.0 - injury * 0.52
			var lead := horizontal * duration * 0.72 * stride_factor
			lead = lead.limit_length(0.62)
			var dest := sample_floor(base + lead)
			if not dest.is_empty():
				var f := feet[candidate]
				f.start = f.point
				f.goal = dest.point
				f.goal_normal = dest.normal
				f.goal_facing = -dino.global_basis.z
				f.duration = duration
				f.stride_scale = stride_factor
				f.progress = 0.0
				f.grounded = false
				next_foot = candidate
	for i in 2:
		var f := feet[i]
		if f.progress < 1.0:
			f.progress = minf(1.0, f.progress + delta / f.duration)
			var t := smoothstep(0.0, 1.0, f.progress)
			f.point = f.start.lerp(f.goal, t) + Vector3.UP * sin(PI * t) * (STEP_HEIGHT + speed * 0.015) * (1.0 - dino.leg_injury[i] * 0.65)
			f.normal = f.normal.lerp(f.goal_normal, t).normalized()
			f.facing = f.facing.slerp(f.goal_facing, t).normalized()
			if f.progress >= 1.0:
				f.planted = f.goal
				f.point = f.goal
				f.grounded = true
				f.facing = f.goal_facing
				step_count += 1
				leg_landings[i] += 1
				next_foot = 1 - i
		else:
			f.point = f.planted
		_pose_leg(i, f.point, f.normal, f.facing)

func _pose_leg(i: int, target: Vector3, normal: Vector3, facing: Vector3) -> void:
	var f := feet[i]
	var hip := model.to_global(Vector3(-0.32 if i == 0 else 0.32, 1.01, 0.13))
	var axis := target - hip
	var distance := clampf(axis.length(), 0.10, UPPER + LOWER - 0.005)
	axis = axis.normalized() if axis.length() > 0.001 else Vector3.DOWN
	var pole := -model.global_basis.z
	pole = (pole - axis * pole.dot(axis)).normalized()
	if pole.length_squared() < 0.01:
		pole = model.global_basis.x
	var along := (UPPER * UPPER - LOWER * LOWER + distance * distance) / (2.0 * distance)
	var bend := sqrt(maxf(0.0, UPPER * UPPER - along * along))
	var knee := hip + axis * along + pole * bend
	# El pie de apoyo conserva el punto del suelo aun durante giros ajustados.
	_link(f.upper, hip, knee, 0.31 * dino.data.leg_scale.x, 0.29 * dino.data.leg_scale.z)
	_link(f.lower, knee, target, 0.19 * dino.data.leg_scale.x, 0.20 * dino.data.leg_scale.z)
	f.hip = hip
	f.knee = knee
	_update_leg_hitbox(f.hurtboxes[0], hip, knee)
	_update_leg_hitbox(f.hurtboxes[1], knee, target)
	var forward := (facing - normal * facing.dot(normal)).normalized()
	if forward.length_squared() < 0.01:
		forward = normal.cross(Vector3.RIGHT).normalized()
	var right := forward.cross(normal).normalized()
	f.shoe.global_transform = Transform3D(Basis(right, normal, -forward).orthonormalized(), target)

func _link(mesh: MeshInstance3D, a: Vector3, b: Vector3, width: float, depth: float) -> void:
	var up := (a - b).normalized()
	if up.is_zero_approx():
		up = Vector3.UP
	var right := up.cross(Vector3.FORWARD).normalized()
	if right.is_zero_approx():
		right = up.cross(Vector3.RIGHT).normalized()
	var forward := right.cross(up).normalized()
	var basis := Basis(right, up, forward).scaled_local(Vector3(width, a.distance_to(b) + 0.08, depth))
	mesh.global_transform = Transform3D(basis, (a + b) * 0.5)

func _update_leg_hitbox(body: AnimatableBody3D, a: Vector3, b: Vector3) -> void:
	var axis := a - b
	if axis.length_squared() < 0.001:
		return
	var rotation_basis := Basis(Quaternion(Vector3.UP, axis.normalized()))
	body.global_transform = Transform3D(rotation_basis, (a + b) * 0.5)
	var collider := body.get_child(0) as CollisionShape3D
	var capsule := collider.shape as CapsuleShape3D
	capsule.height = maxf(axis.length() + 0.10, 2.0 * capsule.radius)

func leg_at_point(point: Vector3) -> int:
	var local := dino.to_local(point)
	if local.y < 0.08 or local.y > 0.85 or absf(local.x) < 0.13:
		return -1
	var best := 0.39
	var index := -1
	for i in feet.size():
		var f := feet[i]
		for segment in [[f.hip, f.knee], [f.knee, f.point]]:
			var near := Geometry3D.get_closest_point_to_segment(point, segment[0], segment[1])
			var distance := near.distance_to(point)
			if distance < best:
				best = distance
				index = i
	return index

func disable_leg_hitboxes() -> void:
	for f in feet:
		for body in f.hurtboxes:
			body.collision_layer = 0

