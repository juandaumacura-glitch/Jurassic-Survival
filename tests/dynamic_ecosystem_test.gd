extends SceneTree

var failed := 0
const S := Dinosaur.State

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func until(condition: Callable, limit: int) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	return condition.call()

func _run() -> void:
	var lab := (load("res://scenes/fase10_ai_lab.tscn") as PackedScene).instantiate() as DynamicAILab
	root.add_child(lab)
	await frames(20)
	lab._set_scenario(2)
	await frames(4)
	var r := lab.hunter
	var prey := lab.alternate
	var partner := lab.partner
	# Verificar aviso de manada, no transmitir coordenadas nuevas de la presa.
	for animal in lab.test_dinosaurs:
		animal.set_physics_process(false)
	r.data.pack = &"test_pack"
	partner.data.pack = &"test_pack"
	partner.state = S.WANDER
	partner._target = null
	partner.perception.reset()
	partner.ai_search_active = false
	var old_point := Vector3(7, 0, -1)
	prey.global_position = Vector3(-13, 0.08, -10)
	partner.pack_alert(prey, old_point)
	check(partner.state == S.SEARCH and partner._target == null and partner.ai_clue == old_point,
		"manada recibe solo posición comunicada, sin objetivo omnisciente")
	# La presa queda delante del raptor; se activa física real para la mordida.
	r.global_position = Vector3(10, 0.08, 4)
	r.rotation.y = 0.0
	r.data.hunts_player = false
	r.data.pack = &""
	r.hunger = 90.0
	r.state = S.WANDER
	r._target = null
	r.perception.reset()
	r.ai_decision_left = 0.0
	prey.global_position = Vector3(10, 0.08, -3)
	prey.health = 12.0
	prey.leg_injury.x = 0.75
	var before := prey.health
	r.set_physics_process(true)
	check(await until(func(): return prey.health < before, 1200), "IA dinámica alcanza y daña físicamente al herbívoro")
	check(await until(func(): return prey.state == S.DEAD, 1200), "el herbívoro puede morir por caza autónoma")
	check(await until(func(): return r.state == S.EAT, 900), "el carnívoro reconoce el cadáver como alimento")
	var hunger := r.hunger
	await frames(120)
	check(r.hunger < hunger, "alimentación reduce hambre en IA dinámica")
	lab.free()
	await frames(8)
	check(get_nodes_in_group("dinosaurs").is_empty(), "laboratorio se libera sin animales residuales")

	var island := (load("res://scenes/fase10.tscn") as PackedScene).instantiate() as SurvivalIsland
	root.add_child(island)
	await frames(30)
	var animals := get_nodes_in_group("dinosaurs")
	check(animals.size() == 18, "isla 10.2 contiene 18 dinosaurios")
	check(island.player.survival_enabled, "supervivencia permanece activa")
	check(animals.all(func(a: Dinosaur): return a.dynamic_ai), "todas las especies de la isla usan IA nueva")
	var failure := false
	var states := {}
	var start := Time.get_ticks_msec()
	for i in 1800:
		await physics_frame
		if i % 60 != 0:
			continue
		for animal: Dinosaur in animals:
			failure = failure or not animal.global_position.is_finite() or not animal.velocity.is_finite()
			failure = failure or animal.health < 0.0 or animal.health > animal.max_health
			failure = failure or animal.hunger < 0.0 or animal.hunger > 100.0
			states[Dinosaur.State.keys()[animal.state]] = true
	check(not failure, "30 s simulados de isla sin posiciones, velocidades o necesidades inválidas")
	print("Estados observados en isla: ", states.keys(), " | tiempo de pared (headless): ", Time.get_ticks_msec() - start, " ms")
	island.free()
	await frames(8)
	check(get_nodes_in_group("dinosaurs").is_empty(), "isla se libera sin dinosaurios residuales")
	print("Fallos: ", failed)
	quit(1 if failed else 0)
