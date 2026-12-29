extends SceneTree

## Prueba de humo para Godot 4.8:
## godot --headless --path . --script res://tests/runtime_smoke_test.gd

func _initialize() -> void:
    call_deferred("_run_tests")


func _run_tests() -> void:
    var scene_resource := load("res://tests/fixtures/player_physics.tscn") as PackedScene
    assert(scene_resource != null, "No se pudo cargar tests/fixtures/player_physics.tscn")

    var main := scene_resource.instantiate()
    assert(main != null, "No se pudo instanciar la escena principal")
    root.add_child(main)
    await process_frame
    await physics_frame

    var player := main.get_node_or_null("Player") as CharacterBody3D
    assert(player != null, "No se encontró Player en Main")

    var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
    assert(camera != null, "No se encontró la cámara del jugador")
    assert(camera.current, "La cámara del jugador no está activa")

    var arm_rig := player.get_node_or_null("Head/Camera3D/ArmRig") as PlayerArmInteraction
    assert(arm_rig != null, "No se encontró el sistema de brazo/interacción")
    assert(arm_rig.get_node_or_null("ProceduralForearm") is MeshInstance3D,
            "No se generó el antebrazo procedural")
    assert(arm_rig.get_node_or_null("ProceduralHand") is MeshInstance3D,
            "No se generó la mano procedural")

    var ray := player.get_node_or_null("Head/Camera3D/InteractionRay") as RayCast3D
    assert(ray != null, "No se encontró el rayo de interacción")
    assert(ray.enabled, "El rayo de interacción está desactivado")
    assert(ray.target_position.z < -1.0, "El rayo no apunta hacia delante")

    var test_cube := main.get_node_or_null("TestObjects/TestCube") as RigidBody3D
    assert(test_cube != null, "No se encontró el objeto físico de prueba")
    assert(not test_cube.freeze, "El objeto de prueba debe conservar la física activa")

    var collider := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
    assert(collider != null, "Falta la colisión del jugador")
    assert(collider.shape is CapsuleShape3D, "La colisión del jugador no es una cápsula")

    for action in [
        "move_forward", "move_back", "move_left", "move_right", "sprint",
        "pause_game", "jump", "crouch", "interact", "throw_object"
    ]:
        assert(InputMap.has_action(action), "Falta acción InputMap: " + action)

    var controller := player as PlayerController
    assert(controller != null, "Player no utiliza PlayerController")
    assert(controller.walk_speed > 0.0, "Velocidad de caminata inválida")
    assert(controller.sprint_speed >= controller.walk_speed,
            "La carrera no supera la caminata")
    assert(controller.crouching_height < controller.standing_height,
            "La altura agachado debe ser menor que de pie")

    # Crea un cuerpo de prueba delante de la cámara para comprobar el ciclo
    # de agarre, suelta y lanzamiento sin depender de la posición del cubo del mapa.
    var pickup := RigidBody3D.new()
    pickup.name = "RuntimePickupTest"
    pickup.mass = 1.0
    pickup.gravity_scale = 0.0
    pickup.position = camera.global_position + (-camera.global_transform.basis.z * 1.4)
    var pickup_shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 0.18
    pickup_shape.shape = sphere
    pickup.add_child(pickup_shape)
    main.add_child(pickup)

    await physics_frame
    await physics_frame
    ray.force_raycast_update()
    assert(ray.is_colliding(), "El rayo no detectó el cuerpo de prueba delante de la cámara")
    assert(arm_rig.try_grab_object(), "El sistema no pudo agarrar el cuerpo de prueba")
    assert(arm_rig.held_body == pickup, "El cuerpo sujetado no coincide con el objetivo")

    arm_rig.release_object()
    assert(arm_rig.held_body == null, "E no liberó el objeto")

    assert(arm_rig.try_grab_object(), "No se pudo volver a agarrar el cuerpo de prueba")
    arm_rig.throw_object()
    assert(arm_rig.held_body == null, "G no liberó el objeto después de lanzarlo")
    await physics_frame
    assert(pickup.linear_velocity.length() > 0.1,
            "El impulso de lanzamiento no modificó la velocidad del objeto")

    print("OK: prueba de humo de Fase 3 superada: escena, brazo, rayo, agarre, suelta y lanzamiento.")
    main.queue_free()
    await process_frame
    quit(0)
