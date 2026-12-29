extends SceneTree

## Integración de daño, percepción y decisión usando un objeto del propio juego.
const S := Dinosaur.State
const I := DinosaurTargetUtility.Intent
const Defense := preload("res://scripts/creatures/ai/defensive_policy.gd")
var lab: DynamicAILab
var failures := 0
var item: Firearm

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func until(condition: Callable, limit: int) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	return condition.call()

func setup(number: int, distance: float) -> Dinosaur:
	lab._set_scenario(number)
	var actor := lab.defender if number == 5 else (lab.rival if number == 7 else lab.hunter)
	for animal in lab.test_dinosaurs:
		animal.set_physics_process(false)
		if animal != actor:
			animal.global_position = Vector3(-25, 0.08, 20 - 6 * lab.test_dinosaurs.find(animal))
	actor.global_position = Vector3(8, 0.08, 9)
	actor.rotation.y = 0.0
	actor.home = actor.global_position
	actor.territory_center = actor.global_position
	actor.data.pack = &""
	actor.data.hunger_rate = 0.0
	actor.hunger = 0.0
	actor.stamina = 100.0
	actor._rest_time = 999.0
	var player := lab.player
	player.global_position = actor.global_position - Vector3.BACK * distance
	player.velocity = Vector3.ZERO
	player.rotation.y = PI
	player.respawn_protection = 0.0
	await frames(8)
	var camera := player.camera
	var offset := actor.global_position + Vector3.UP * actor.get_sight_height() * 0.65 - camera.global_position
	player._target_pitch = atan2(offset.y, Vector2(offset.x, offset.z).length())
	await frames(30)
	return actor

func gameplay_hit(actor: Dinosaur) -> bool:
	# Usar el circuito del equipo virtual, no llamar directamente al receptor de daño.
	var player := lab.player
	var camera := player.camera
	var arm := camera.get_node("ArmRig")
	item = (load("res://scenes/weapons/pulse_compact.tscn") as PackedScene).instantiate() as Firearm
	lab.add_child(item)
	item.global_transform = Transform3D(camera.global_basis,
			camera.global_position - camera.global_basis.z * 1.3)
	await frames(2)
	if not arm.try_grab_object() or arm.held_body != item:
		item.queue_free()
		return false
	await frames(60)
	var hp := actor.health
	arm.use_weapon()
	await frames(1)
	var damage_registered := actor.health < hp
	return damage_registered

func _run() -> void:
	lab = (load("res://scenes/fase10_ai_lab.tscn") as PackedScene).instantiate() as DynamicAILab
	root.add_child(lab)
	await frames(20)
	for trial in [[4, 4.8], [4, 11.0], [5, 13.0], [7, 15.0]]:
		var number: int = trial[0]
		var distance: float = trial[1]
		var actor := await setup(number, distance)
		var label := "%s (%.1fm)" % [actor.data.species, distance]
		if distance <= Defense.release(actor):
			actor.set_physics_process(true)
			check(await until(func(): return actor.state == S.THREATEN and actor.ai_intent == I.DEFEND, 120), label + ": advertencia pasiva antes del daño")
			check(actor.ai_attacker == null, label + ": no confunde presencia con agresión")
		else:
			check(distance > Defense.release(actor), label + ": agresión fuera del radio pasivo pero visible")
		check(await gameplay_hit(actor), label + ": daño por objeto virtual llega a la vida")
		check(actor.ai_attacker == lab.player and actor.ai_defense_time > 0.0, label + ": autor del daño confirmado")
		check(actor.ai_retaliation_radius <= Defense.retaliation_limit(actor) and actor.ai_retaliation_radius >= distance, label + ": rango registrado y acotado")
		actor.set_physics_process(true)
		check(await until(func(): return actor.state == S.ATTACK and actor.ai_intent == I.DEFEND, 180), label + ": responde activamente al daño visible")
		var hp := lab.player.health
		check(await until(func(): return lab.player.health < hp, 480), label + ": aproximación y ataque defensivo físico")
		check(actor.hunger == 0.0 and actor.ai_intent == I.DEFEND, label + ": defensa no se convierte en caza")
		lab.player.global_position = actor.global_position - actor.global_basis.z * 25.0
		lab.player.velocity = Vector3.ZERO
		check(await until(func(): return actor.ai_intent == I.NONE and actor._target == null, 120), label + ": termina el conflicto a distancia segura")
		check(actor.ai_attacker == null and actor.ai_retaliation_radius == 0.0, label + ": limpia radio y agresor")
		lab.player.camera.get_node("ArmRig").release_object()
		if is_instance_valid(item):
			item.queue_free()
		await frames(3)
	lab.free()
	await frames(10)
	print("Fallos: ", failures)
	quit(1 if failures else 0)
