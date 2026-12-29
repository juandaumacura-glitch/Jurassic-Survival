extends SceneTree

var failures := 0
var main: Node3D
var player: PlayerController
var dino: Dinosaur

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _run() -> void:
	main = (load("res://tests/fixtures/player_physics.tscn") as PackedScene).instantiate()
	player = main.get_node("Player")
	dino = main.get_node("Dinosaur")
	player.position = Vector3(35, 0.05, 35)
	dino.position = Vector3(-20, 0.05, 15)
	dino.rng.seed = 8
	root.add_child(main)
	await frames(10)
	# La navegación se sincroniza en otro hilo: esperar una ruta real, no un número fijo de fotogramas.
	var map := dino.get_world_3d().navigation_map
	var waited := 0
	while NavigationServer3D.map_get_path(map, dino.global_position, Vector3(-20, 0, -5), true).is_empty() and waited < 600:
		await frames(1)
		waited += 1
	print("espera navegación: ", waited, " fotogramas")
	var rig := dino.locomotion as DinosaurLocomotion
	check(rig.feet[0].hurtboxes.size() == 2 and rig.feet[1].hurtboxes.size() == 2, "dos zonas animadas por pata")
	dino.investigate(Vector3(-20, 0, -5))
	await frames(100)
	var before_speed := Vector2(dino.velocity.x, dino.velocity.z).length()
	check(before_speed > 1.0, "dinosaurio sano camina")
	# Intersección en la capa de daño para comprobar los hitboxes de la malla.
	dino.set_physics_process(false)
	var left_box := rig.feet[0].hurtboxes[1]
	var point := left_box.global_position
	var hit := dino.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(point - dino.global_basis.x * 0.8, point, 2))
	check(not hit.is_empty() and hit.collider == left_box, "rayo alcanza zona de pierna izquierda animada")
	if not hit.is_empty() and hit.collider.has_method("apply_damage"):
		hit.collider.apply_damage(30.0, hit.position, dino.global_basis.x)
	else:
		left_box.apply_damage(30.0, point, dino.global_basis.x)
	check(dino.leg_injury.x > 0.50 and dino.leg_injury.y == 0.0, "daño localizado solo en la izquierda")
	check(dino.health == dino.max_health - 30.0, "daño general contado una sola vez")
	check(dino.injury_speed_factor() < 0.78, "lesión reduce capacidad de marcha")
	dino.set_physics_process(true)
	dino.investigate(Vector3(-20, 0, -8))
	await frames(150)
	var after_speed := Vector2(dino.velocity.x, dino.velocity.z).length()
	check(after_speed < before_speed * 0.82 and after_speed > 0.3, "marcha herida realmente más lenta (%.2f -> %.2f)" % [before_speed, after_speed])
	check(rig.feet[0].stride_scale < rig.feet[1].stride_scale and rig.feet[0].duration > rig.feet[1].duration, "cojera asimétrica: paso lesionado corto y lento")
	var right_before := dino.leg_injury.y
	dino.apply_damage(4.0, dino.global_position + Vector3.UP * 1.2, Vector3.FORWARD)
	check(dino.leg_injury.y == right_before, "un golpe corporal no daña automáticamente la otra pata")
	var old_factor := dino.injury_speed_factor()
	var right_point := rig.feet[1].hurtboxes[1].global_position
	# Consulta normal, incluyendo la cápsula de movimiento y las zonas de daño.
	var normal_hit := dino.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(right_point + dino.global_basis.x * 0.95, right_point, 0xFFFFFFFF))
	check(not normal_hit.is_empty() and normal_hit.collider.has_method("apply_damage"), "rayo normal del juego detecta miembro derecho")
	if not normal_hit.is_empty() and normal_hit.collider.has_method("apply_damage"):
		normal_hit.collider.apply_damage(10.0, normal_hit.position, -dino.global_basis.x)
	check(dino.leg_injury.y > 0.0 and dino.injury_speed_factor() < old_factor, "lesiones en ambas patas se acumulan")
	dino._change(Dinosaur.State.REST)
	var old_injury := dino.leg_injury.x
	await frames(120)
	check(dino.leg_injury.x < old_injury, "descanso recupera lentamente el miembro")
	dino.set_debug(true)
	await frames(3)
	check(dino._debug.text.contains("Pata I"), "F3 informa las lesiones individuales")
	dino.apply_damage(999.0, dino.global_position + Vector3.UP, Vector3.FORWARD)
	await frames(5)
	check(dino.state == Dinosaur.State.DEAD and rig.feet[0].hurtboxes[0].collision_layer == 0, "cadáver desactiva zonas de daño de patas")
	print("Fallos: ", failures)
	quit(1 if failures > 0 else 0)
