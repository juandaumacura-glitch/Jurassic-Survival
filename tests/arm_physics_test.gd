extends SceneTree

## Comprueba sujeción de objetos pesados y ruptura del agarre.
## godot --headless --path . --script res://tests/arm_physics_test.gd

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _make_body(mass: float, pos: Vector3) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = mass
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.18
	shape.shape = sphere
	body.add_child(shape)
	body.position = pos
	return body


func _run() -> void:
	var main := (load("res://tests/fixtures/player_physics.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(60)

	var camera := main.get_node("Player/Head/Camera3D") as Camera3D
	var arm := camera.get_node("ArmRig")

	for mass in [2.0, 10.0, 20.0, 35.0]:
		var basis := camera.global_transform.basis
		var target: Vector3 = camera.global_position - basis.z * arm.hold_distance \
				+ basis.x * 0.22 - basis.y * 0.18
		var start := camera.global_position - basis.z * 1.6
		var sample_body := _make_body(mass, start)
		main.add_child(sample_body)
		await physics_frame
		await physics_frame
		_check(arm.try_grab_object(), "%d kg: agarrar" % mass)
		await _frames(180)
		var error := sample_body.global_position.distance_to(target)
		_check(arm.held_body == sample_body and error < 0.1,
				"%d kg: sostenido a %.2f m del punto de sujeción" % [mass, error])
		arm.release_object()
		sample_body.free()

	# Una pared entre el jugador y el objeto: al alejarse el punto, debe soltarse.
	var player := main.get_node("Player") as CharacterBody3D
	var body := _make_body(2.0, camera.global_position - camera.global_transform.basis.z * 1.4)
	main.add_child(body)
	await physics_frame
	await physics_frame
	arm.try_grab_object()
	await _frames(60)
	var wall := StaticBody3D.new()
	var wall_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 4, 0.2)
	wall_shape.shape = box
	wall.add_child(wall_shape)
	wall.position = body.global_position + Vector3(0, 0, 0.4)
	main.add_child(wall)
	player.global_position.z += 3.0
	await _frames(90)
	_check(arm.held_body == null, "objeto atrapado tras una pared: se suelta")

	print("Fallos: ", failures)
	quit(1 if failures > 0 else 0)
