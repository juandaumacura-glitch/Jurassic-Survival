extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func _run() -> void:
	var stats := SurvivalVitals.new()
	stats.settings = preload("res://resources/survival/default.tres")
	var change := stats.advance(60.0, true, false, false, false)
	check(stats.nutrition < 100.0 and stats.hydration < 100.0 and stats.energy < 100.0, "necesidades disminuyen gradualmente")
	check(is_zero_approx(change), "necesidades normales no quitan vida caminando")
	for i in 10:
		stats.advance(1.0, true, true, false, false)
	check(is_zero_approx(stats.stamina) and not stats.can_sprint(), "resistencia agotada bloquea sprint")
	stats.advance(1.0, false, false, false, false)
	check(not stats.can_sprint(), "histéresis evita alternar sprint cada frame")
	stats.advance(3.0, false, false, false, false)
	check(stats.can_sprint(), "descanso recupera sprint")
	check(stats.pay_jump(), "saltar consume resistencia disponible")
	stats.stamina = 0.0
	check(not stats.pay_jump(), "sin resistencia no inicia salto")
	stats.record_injury(&"left_leg", 32.5)
	stats.record_injury(&"right_leg", 13.0)
	stats.record_injury(&"arm", 20.0)
	check(is_equal_approx(stats.left_leg, 0.5) and stats.right_leg > 0.0 and stats.arm_injury > 0.0 and stats.speed_factor() < 1.0, "lesiones reducen movilidad de forma acumulada")
	stats.severe_bleeding = true
	change = stats.advance(1.0, false, false, false, true)
	check(is_equal_approx(change, -stats.settings.bleed_severe), "hemorragia reduce vida sin curación simultánea")
	var injury := stats.left_leg
	change = stats.advance(10.0, false, false, false, false)
	check(change > 0.0 and stats.left_leg < injury, "descanso posterior recupera vida y lesiones gradualmente")
	stats.hydration = 0.0
	change = stats.advance(1.0, false, false, false, false)
	check(change < 0.0 and stats.hydration >= 0.0, "deshidratación crítica del juego causa daño limitado")
	stats.reset()
	check(stats.stamina == 100.0 and stats.hydration == 100.0 and stats.left_leg == 0.0 and stats.arm_injury == 0.0, "reinicio de vitals")
	print("Fallos supervivencia: ", failures)
	quit(1 if failures else 0)
