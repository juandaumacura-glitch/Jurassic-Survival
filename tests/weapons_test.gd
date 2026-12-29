extends SceneTree

## Prueba de la Fase 4.
## godot --headless --path . --script res://tests/weapons_test.gd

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


func _grab(arm: Node, camera: Camera3D, item: RigidBody3D) -> bool:
	# Coloca el objeto delante de la cámara y lo agarra con el rayo real.
	item.global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0),
			camera.global_position - camera.global_transform.basis.z * 1.4)
	item.linear_velocity = Vector3.ZERO
	item.angular_velocity = Vector3.ZERO
	await _frames(2)
	return arm.try_grab_object() and arm.held_body == item


func _run() -> void:
	var main := (load("res://tests/fixtures/player_physics.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(90)

	var player := main.get_node("Player") as PlayerController
	var camera := player.get_node("Head/Camera3D") as Camera3D
	var arm := camera.get_node("ArmRig")
	var rifle := main.get_node("Rifle") as Firearm
	var club := main.get_node("Club") as MeleeWeapon
	var target := main.get_node("Target2") as PracticeTarget
	var label := player.get_node("HUD/Status") as Label
	_check(rifle.global_position.y > 0.9 and club.global_position.y > 0.9, "armas apoyadas en la mesa")

	# Agarre desde la mesa mirando hacia abajo, como lo haría el jugador.
	var to_rifle := rifle.global_position - camera.global_position
	player.rotation.y = atan2(-to_rifle.x, -to_rifle.z)
	player._target_pitch = atan2(to_rifle.y, Vector2(to_rifle.x, to_rifle.z).length())
	await _frames(60)
	to_rifle = rifle.global_position - camera.global_position
	_check(to_rifle.length() <= arm.max_grab_distance and arm.try_grab_object() and arm.held_body == rifle,
			"agarrar el rifle desde la mesa")
	arm.release_object()
	player.rotation.y = 0.0
	player._target_pitch = 0.0
	await _frames(60)

	_check(await _grab(arm, camera, rifle), "agarrar el rifle")
	await _frames(90)
	var aim := (target.global_position - rifle.global_position).normalized()
	var angle := rad_to_deg((-rifle.global_transform.basis.z).angle_to(aim))
	_check(angle < 12.0, "cañón orientado al frente (%.1f grados)" % angle)
	_check(label.text == "Rifle: 12 balas", "HUD: " + label.text)

	arm.use_weapon()
	arm.use_weapon()
	_check(rifle.ammo == 11, "cadencia: dos clics seguidos gastan una bala")
	_check(target.health == 60.0, "disparo daña el blanco (vida %d)" % target.health)
	await _frames(60)
	Input.action_press("aim")
	await _frames(60)
	arm.use_weapon()
	Input.action_release("aim")
	_check(target.health == 20.0, "disparo apuntando (vida %d)" % target.health)

	rifle.ammo = 0
	await _frames(40)
	arm.use_weapon()
	_check(rifle.ammo == 0 and target.health == 20.0, "sin munición no dispara")

	var before := player.global_position
	arm.release_object()
	await _frames(60)
	_check(player.global_position.distance_to(before) < 0.02, "soltar el rifle no empuja al jugador")

	_check(await _grab(arm, camera, rifle), "volver a agarrar el rifle")
	arm.throw_object()
	_check(arm.held_body == null, "lanzar libera el arma")
	await _frames(90)
	_check(rifle.get_collision_exceptions().is_empty(), "lejos del jugador vuelve a chocar")
	rifle.global_position = Vector3(10, 1, 10)

	# Garrote: blanco a distancia de golpe, en terreno despejado.
	player.global_position.x = 8.0
	await _frames(30)
	_check(await _grab(arm, camera, club), "agarrar el garrote")
	target.health = 100.0
	target.global_position = Vector3(player.global_position.x, 0.9, player.global_position.z - 1.5)
	await _frames(90)
	_check(target.health == 100.0, "sostenerlo en reposo no hace daño")
	arm.use_weapon()
	await _frames(60)
	_check(target.health == 65.0, "un golpe daña una sola vez (vida %d)" % target.health)
	_check(arm.held_body == club, "el garrote sigue en la mano tras golpear")

	target.global_position.z = player.global_position.z - 4.0
	await _frames(30)
	arm.use_weapon()
	await _frames(60)
	_check(target.health == 65.0, "fuera de alcance no golpea")

	arm.release_object()
	_check(arm.held_body == null and label.get_parent() != null, "soltar")
	await _frames(2)
	_check(label.text == "", "HUD vacío sin arma")

	print("Fallos: ", failures)
	quit(1 if failures > 0 else 0)
