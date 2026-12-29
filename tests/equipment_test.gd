extends SceneTree
var failures := 0
var main: Node3D
var player: PlayerController
var arm: PlayerArmInteraction
var camera: Camera3D

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func grab(item: RigidBody3D) -> bool:
	item.global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0),
		camera.global_position - camera.global_basis.z * 1.4)
	item.linear_velocity = Vector3.ZERO
	item.angular_velocity = Vector3.ZERO
	await frames(2)
	return arm.try_grab_object() and arm.held_body == item

func _run() -> void:
	main = (load("res://tests/fixtures/ecology_equipment.tscn") as PackedScene).instantiate()
	player = main.get_node("Player")
	var a: Dinosaur = main.get_node("Raptor1")
	var b: Dinosaur = main.get_node("Raptor2")
	var herb: Dinosaur = main.get_node("Herbivoro")
	player.position = Vector3(0, 0.05, 15)
	a.position = Vector3(8, 0.05, 4)
	b.position = Vector3(34, 0.05, -35)
	herb.position = Vector3(-8, 0.05, 4)
	main.get_node("PracticeRaptor").free()
	main.get_node("Dinosaur").free()
	root.add_child(main)
	camera = player.camera
	arm = camera.get_node("ArmRig")
	await frames(15)
	for dino in [a, b, herb]:
		dino.set_physics_process(false)
		dino._change(Dinosaur.State.WANDER)
		dino._calm_time = 12.0
	var lab := main.get_node("Lab")
	var f7 := InputEventKey.new()
	f7.keycode = KEY_F7
	f7.pressed = true
	lab._unhandled_key_input(f7)
	var demo := a if a.leg_injury.x > 0.0 else herb
	check(is_equal_approx(demo.leg_injury.x, 0.65), "F7 activa demostración de cojera sin dañar vida")
	lab._unhandled_key_input(f7)
	check(demo.leg_injury.x == 0.0, "F7 desactiva cojera de demostración")
	var first: Firearm = main.get_node("PulseCompact")
	var second: Firearm = main.get_node("ImpactProjector")
	var third: MeleeWeapon = main.get_node("RescueBar")
	check(first.action_sound != null and second.action_sound != null and first.action_sound != second.action_sound, "efectos distintos en los dos equipos de pulsos")
	check(third.weapon_name == "Barra de rescate", "tercer objeto nuevo disponible")
	check(await grab(first), "agarra el pulsor usando el rayo de interacción")
	await frames(35)
	var first_id := first.get_instance_id()
	var ammo_before := first.ammo
	arm.use_weapon()
	check(first.ammo == ammo_before - 1 and first.audio_events == 1, "uso del pulsor emite audio 3D y consume recurso de juego")
	var emitters := main.find_children("WeaponSFX*", "AudioStreamPlayer3D", true, false)
	check(not emitters.is_empty() and emitters[0].stream != null, "nodo de audio espacial con recurso válido")
	check(a.weapon_alert_time > 9 and a.state == Dinosaur.State.INVESTIGATE, "carnívoro cercano investiga incluso si estaba calmado")
	check(b.weapon_alert_time == 0 and b.state == Dinosaur.State.WANDER, "carnívoro fuera del radio no reacciona")
	check(herb.state == Dinosaur.State.FLEE, "herbívoro cercano huye del sonido fuerte")
	var saved_ammo := first.ammo
	var expected_layer := first.collision_layer
	var expected_mask := first.collision_mask
	var key_q := InputEventKey.new()
	key_q.physical_keycode = KEY_Q
	key_q.pressed = true
	check(key_q.is_action_pressed("swap_equipment"), "tecla Q vinculada al intercambio")
	Input.parse_input_event(key_q)
	await frames(2)
	check(arm.back_weapon == first and arm.held_body == null, "Q guarda el arma real en la espalda")
	key_q.pressed = false
	Input.parse_input_event(key_q)
	check(first.freeze and first.is_stowed and first.collision_layer == 0 and first.collision_mask == 0, "guardada sin colisiones ni física activa")
	await frames(45)
	first.use(camera, player)
	check(first.ammo == saved_ammo, "arma guardada no se usa")
	check(first.global_position.distance_to(arm.back_mount.global_position) < 0.01, "arma física visible sigue al soporte")
	check(await grab(second), "puede recoger otra sin perder la de la espalda")
	var second_ammo := second.ammo
	check(arm.held_body == second and arm.back_weapon == first, "una en mano y otra en espalda simultáneamente")
	check(arm.swap_equipment() and arm.held_body == first and arm.back_weapon == second, "Q intercambia ambas posiciones")
	check(first.get_instance_id() == first_id and first.ammo == saved_ammo and second.ammo == second_ammo, "intercambio conserva identidad y recursos")
	check(not first.freeze and first.collision_layer == expected_layer and first.collision_mask == expected_mask, "recuperar restaura la física original")
	for i in 12:
		check(arm.swap_equipment(), "intercambio consecutivo %d" % (i + 1))
		await frames(2)
	check(arm.held_body == first and arm.back_weapon == second and first.ammo == saved_ammo, "ningún arma duplicada o perdida")
	var key_f10 := InputEventKey.new()
	key_f10.keycode = KEY_F10
	key_f10.pressed = true
	check(key_f10.is_action_pressed("inspect_back"), "tecla F10 vinculada a inspección")
	Input.parse_input_event(key_f10)
	await frames(2)
	key_f10.pressed = false
	Input.parse_input_event(key_f10)
	check(root.get_camera_3d() == arm.inspection_camera and arm.inspection_body.visible, "F10 cámara de inspección")
	player.rotation.y += 0.7
	player.position.x += 0.4
	Input.action_press("crouch")
	await frames(35)
	check(second.global_position.distance_to(arm.back_mount.global_position) < 0.01, "equipo sigue al cuerpo al girar y agacharse")
	Input.action_release("crouch")
	arm.toggle_inspection()
	check(root.get_camera_3d() == camera and not arm.inspection_body.visible, "F10 vuelve a primera persona")
	var key_x := InputEventKey.new()
	key_x.physical_keycode = KEY_X
	key_x.pressed = true
	check(key_x.is_action_pressed("drop_back"), "tecla X vinculada a soltar espalda")
	Input.parse_input_event(key_x)
	await frames(2)
	key_x.pressed = false
	Input.parse_input_event(key_x)
	check(arm.back_weapon == null and arm.held_body == first, "X suelta espalda sin afectar mano")
	check(not second.freeze and not second.is_stowed and second.collision_layer != 0, "objeto de espalda devuelve física al mundo")
	await frames(30)
	arm.release_object()
	check(await grab(third), "recoge la nueva barra")
	var sfx_before := third.audio_events
	arm.use_weapon()
	check(third.audio_events > sfx_before, "objeto de golpe reproduce su sonido")
	await frames(50)
	print("Fallos: ", failures)
	quit(1 if failures > 0 else 0)
