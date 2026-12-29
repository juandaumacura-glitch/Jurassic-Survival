extends SceneTree

## Caza, rastreo y supervivencia.
## godot --headless --fixed-fps 60 --path . --script res://tests/ai_test.gd

const S := Dinosaur.State
var failures := 0
var main: Node3D
var player: PlayerController
var r1: Dinosaur
var r2: Dinosaur
var herb: Dinosaur


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _until(condition: Callable, limit: int) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	return condition.call()


## Coloca a todos; lo que no se usa queda lejos.
func _setup(player_pos: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
	if main != null:
		main.free()
	main = (load("res://tests/fixtures/basic_ai.tscn") as PackedScene).instantiate()
	main.get_node("Dinosaur").free()
	player = main.get_node("Player")
	r1 = main.get_node("Raptor1")
	r2 = main.get_node("Raptor2")
	herb = main.get_node("Herbivoro")
	player.position = player_pos
	r1.position = a
	r2.position = b
	herb.position = c
	for d in [r1, r2, herb]:
		d.rng.seed = 3
	root.add_child(main)
	await _frames(5)


func _run() -> void:
	var far := Vector3(-35, 0, 35)
	var away_b := Vector3(35, 0.05, 35)
	var away_h := Vector3(-35, 0.05, -35)

	await _setup(Vector3(0, 0, -8), Vector3(14, 0.05, -8), away_b, away_h)
	r1.rotation.y = PI / 2.0
	player.rotation.y = PI / 2.0
	_check(await _until(func(): return r1.state == S.STALK, 90), "el raptor acecha primero")
	_check(await _until(func(): return r1.state == S.ATTACK, 700), "y después ataca")
	r1.bite_damage = 0.0
	player.global_position = far
	_check(await _until(func(): return r1.state == S.SEARCH, 420), "si te pierde, busca")
	_check(await _until(func(): return r1.state == S.WANDER, 1400), "y termina rindiéndose")

	await _setup(far, Vector3(0, 0.05, -20), away_b, away_h)
	player.scent.append({"position": Vector3(8, 0, -20), "time": 1.0})
	_check(await _until(func(): return r1.state == S.SEARCH, 30), "huele la sangre")
	_check(await _until(func(): return r1._distance_to(Vector3(8, 0, -20)) < 1.5, 600), "sigue el rastro")

	await _setup(Vector3(0, 0, -8), Vector3(12, 0.05, -8), Vector3(12, 0.05, 14), away_h)
	r1.rotation.y = PI / 2.0
	_check(await _until(func(): return r2.state != S.WANDER, 120), "la manada se avisa")

	await _setup(far, Vector3(10, 0.05, -25), away_b, Vector3(-2, 0.05, -25))
	r1.rotation.y = PI / 2.0
	r1.hunger = 90.0
	_check(await _until(func(): return herb.state == S.FLEE, 600), "el herbívoro huye del raptor")
	_check(await _until(func(): return herb.state == S.DEAD, 3600), "el raptor hambriento lo caza")
	_check(await _until(func(): return r1.state == S.EAT, 900), "y se lo come")
	var before := r1.hunger
	await _frames(400)
	_check(r1.hunger < before - 20.0, "comer quita el hambre (%d -> %d)" % [before, r1.hunger])

	await _setup(far, Vector3(0, 0.05, -20), away_b, away_h)
	var meat := main.get_node("Meat") as RigidBody3D
	meat.global_position = Vector3(6, 0.2, -20)
	r1.hunger = 90.0
	_check(await _until(func(): return main.get_node_or_null("Meat") == null, 1200), "come la carne que dejas")

	r1.apply_damage(50.0, r1.global_position, Vector3.FORWARD)
	r1.hunger = 0.0
	_check(await _until(func(): return r1.state == S.REST, 2400), "herido y en calma, descansa")
	_check(await _until(func(): return r1.health >= r1.max_health, 2400), "y se recupera")

	await _setup(far, Vector3(24, 0.05, -24), Vector3(28, 0.05, -18), Vector3(-22, 0.05, -25))
	var bad := false
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 18000:
		if i % 600 == 0:
			player.global_position = Vector3(rng.randf_range(-25, 25), 0.1, rng.randf_range(-30, 8))
			r1.hunger = 90.0
		await physics_frame
		for d: Dinosaur in [r1, r2, herb]:
			bad = bad or not d.global_position.is_finite() or absf(d.global_position.y) > 1.0
	_check(not bad, "cinco minutos con todos a la vez sin errores de posición")

	print("Fallos: ", failures)
	quit(1 if failures > 0 else 0)
