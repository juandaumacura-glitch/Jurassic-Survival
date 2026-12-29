extends SceneTree

const S := Dinosaur.State
const I := DinosaurTargetUtility.Intent
var failures := 0
var checks := 0
var lab: DynamicAILab

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for _i in count:
		await physics_frame

func reset() -> void:
	lab._set_scenario(1)
	for actor in lab.test_dinosaurs:
		actor.set_physics_process(false)
		actor.balance_enabled = false
	lab.player.set_physics_process(false)
	lab.hunter.data.hunger_rate = 0.0
	lab.hunter.data.pack = &""
	lab.hunter.hunger = 90.0
	await frames(4)

func _run() -> void:
	lab = (load("res://scenes/fase10_ai_lab.tscn") as PackedScene).instantiate() as DynamicAILab
	root.add_child(lab)
	await frames(20)
	await reset()
	var hunter := lab.hunter
	var player := lab.player
	var prey := lab.alternate
	prey.global_position = Vector3(10, 0.08, -2)
	hunter._ai_track(player, 80.0, "Prueba")
	hunter._change(S.ATTACK)
	hunter.ai_pursuit_time = 9.0
	var origin := hunter.ai_hunt_origin
	hunter.global_position += Vector3.RIGHT * 2.0
	hunter._ai_track(prey, 95.0, "Otra presa")
	check(hunter.ai_intent == I.HUNT and hunter._target == prey, "Cambiar de presa mantiene intención de caza")
	check(hunter.ai_pursuit_time >= 9.0 and hunter.ai_hunt_origin == origin, "Cambiar de presa no reinicia presupuesto ni origen")
	hunter._change(S.STALK)
	hunter._start_search(prey.global_position)
	var elapsed := hunter.ai_pursuit_time
	hunter._tick_dynamic(1.0)
	check(hunter.ai_pursuit_time >= elapsed + 1.0, "La búsqueda forma parte del presupuesto de caza")
	hunter.data.pursuit_budget = 5.0
	hunter.ai_pursuit_time = 10.0
	check(hunter._ai_guard() and hunter.state == S.REST and hunter._target == null, "Agotar presupuesto en búsqueda termina la caza")

	await reset()
	hunter = lab.hunter
	prey = lab.alternate
	prey.global_position = Vector3(10, 0.08, -2)
	hunter.ai_attacker = lab.rival
	hunter.ai_defense_time = 8.0
	hunter.ai_retaliation_radius = 10.0
	hunter._ai_track(prey, 90.0, "Presa visible")
	check(hunter.ai_attacker == lab.rival and hunter.ai_defense_time == 8.0, "Cambiar de presa no borra un agresor aún confirmado")
	hunter._change(S.ATTACK)
	hunter._target = null
	hunter._think(0.1)
	check(hunter.state == S.WANDER and hunter.ai_intent == I.NONE and hunter._windup < 0.0, "Objetivo perdido cancela ataque y preparación")
	hunter._ai_track(prey, 90.0, "Presa pendiente")
	prey.queue_free()
	check(hunter._ai_guard() and hunter._target == null and hunter.ai_intent == I.NONE, "Presa retirada antes de iniciar ataque limpia referencia e intención")

	await reset()
	hunter = lab.hunter
	hunter._change(S.REST)
	hunter.ai_recover_time = 4.0
	hunter._calm_time = 0.0
	hunter.hear_noise(hunter.global_position + Vector3.RIGHT * 5.0, 25.0)
	check(hunter.state == S.REST, "Ruido ordinario no interrumpe recuperación obligatoria")
	hunter._change(S.REST)
	hunter.hear_weapon_noise(hunter.global_position + Vector3.RIGHT * 5.0, 36.0)
	check(hunter.state == S.REST, "Ruido fuerte no interrumpe recuperación obligatoria")
	hunter.health = hunter.max_health * 0.8
	hunter.data.heal_rate = 0.0
	hunter.stamina = 100.0
	hunter.ai_recover_time = 0.0
	hunter._state_time = 25.0
	hunter._think(0.1)
	check(hunter.state == S.WANDER and hunter.health < hunter.max_health, "Reposo sin curación no deja al actor inmóvil ni cura instantáneamente")

	await reset()
	hunter = lab.hunter
	prey = lab.alternate
	prey.apply_damage(prey.max_health + 1.0, prey.global_position, Vector3.ZERO)
	hunter._food = prey
	hunter._change(S.EAT)
	hunter.nav_failures = 3
	check(hunter._ai_guard() and hunter.state == S.WANDER and hunter._food == null, "Ruta de carroña bloqueada abandona alimentación")
	check(hunter._food_ignore_id == prey.get_instance_id() and hunter._food_ignore_time > 0.0, "Carroña inaccesible recibe pausa antes de reintentarse")

	await reset()
	hunter = lab.hunter
	hunter._ai_track(lab.player, 90.0, "Presa")
	hunter._change(S.THREATEN)
	hunter.perception.sees_target = false
	hunter.perception.time_unseen = hunter.data.lost_sight_grace + 0.1
	hunter._state_time = 2.0
	hunter._think(0.1)
	check(hunter.state == S.SEARCH and hunter.ai_search_active, "Amenaza de caza sin visión pasa a búsqueda, no investigación suelta")
	await reset()
	hunter = lab.hunter
	player = lab.player
	hunter._ai_track(player, 90.0, "Presa")
	hunter._change(S.ATTACK)
	hunter.perception.sees_target = false
	hunter.perception.time_unseen = hunter.data.lost_sight_grace + 0.1
	hunter.ai_decision_left = 0.0
	hunter.walk_speed = 0.0
	hunter.run_speed = 0.0
	hunter._physics_process(1.0 / 60.0)
	check(hunter.state == S.ATTACK and hunter.perception.sees_target, "Visión recuperada en el paso real evita búsqueda obsoleta")

	await reset()
	hunter = lab.hunter
	hunter.nav_failures = 3
	hunter._rest_time = 0.0
	check(hunter._ai_guard() and hunter.ai_route_retry_time > 0.0, "Ruta bloqueada al explorar activa pausa antes de reintento")
	hunter._think(0.1)
	check(not hunter._has_destination, "La pausa no inicia inmediatamente otra ruta")
	hunter._tick_dynamic(2.1)
	check(is_zero_approx(hunter.ai_route_retry_time), "Pausa de ruta termina sin quedar bloqueada")

	await reset()
	hunter = lab.hunter
	prey = lab.alternate
	prey.global_position = Vector3(8, 0.08, -2)
	await frames(3)
	check(not hunter._ai_retreat_from_risk(prey), "Una presa visible y un cazador sano no disparan retirada por riesgo")
	hunter.health = hunter.max_health * 0.22
	hunter.flee_health = hunter.max_health * 0.1
	hunter.leg_injury = Vector2.ONE
	hunter.caution = 0.95
	prey.max_health = hunter.max_health * 3.0
	prey.global_position = Vector3(-8, 0.08, -5)
	await frames(3)
	check(not hunter._ai_retreat_from_risk(prey), "No se retira por un blanco de riesgo detrás de una pared")
	prey.global_position = Vector3(8, 0.08, -2)
	await frames(3)
	hunter._ai_track(prey, 85.0, "Presa arriesgada")
	check(hunter._ai_retreat_from_risk(prey) and hunter.state == S.FLEE and hunter._target == null, "Riesgo alto visible retira al cazador y limpia objetivo")
	check(hunter._ai_ignores(prey) and hunter.ai_reason.begins_with("Riesgo alto"), "Retirada por riesgo conserva motivo y pausa")

	await reset()
	hunter = lab.hunter
	prey = lab.alternate
	hunter._ai_track(lab.player, 90.0, "Presa original")
	hunter._start_search(lab.player.global_position)
	hunter.pack_alert(prey, prey.global_position)
	check(hunter._target == lab.player and hunter.state == S.SEARCH, "Aviso de manada no borra búsqueda activa")
	hunter._ai_track(prey, 95.0, "Presa retirada")
	prey.queue_free()
	await frames(2)
	check(hunter._ai_guard() and hunter._target == null, "Objetivo ya liberado no produce referencia inválida")

	lab.queue_free()
	await frames(4)
	print("Estabilidad de transiciones: ", checks, " comprobaciones; fallos: ", failures)
	quit(1 if failures else 0)
