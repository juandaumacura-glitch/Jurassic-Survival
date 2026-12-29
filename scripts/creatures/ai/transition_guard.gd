extends "res://scripts/creatures/ai/dynamic_targeting.gd"

## Guardia de transiciones: se evalúa con la percepción del paso físico actual.
func _ai_guard() -> bool:
	if not dynamic_ai:
		return false
	if nav_failures >= 3:
		if state == State.EAT:
			# No olvidar qué cadáver falló al volver a seleccionar comida.
			_abandon_food("Ruta bloqueada: carroña inaccesible")
		elif state == State.WANDER:
			_reset_navigation()
			_rest_time = 2.0
			ai_route_retry_time = 2.0
			ai_reason = "Ruta bloqueada: cambia recorrido"
		else:
			ai_route_retry_time = 2.0
			var remembered := _ai_remember_blocked()
			_ai_abandon("Ruta bloqueada: abandona acción", state == State.FLEE, not remembered)
		return true
	# La huida tiene su propia salida y limpia cualquier intención residual.
	if state in [State.FLEE, State.DEAD]:
		return false
	if _ai_engaged() or ai_intent != Utility.Intent.NONE:
		if not _valid(_target):
			_ai_abandon("Objetivo perdido o muerto")
			return true
		if DinosaurRelations.same_pack(self, _target):
			_ai_abandon("Objetivo ahora es aliado")
			return true
		if perception.sees_target and not _can_approach_elevation(_target):
			var remembered := _ai_remember_blocked()
			_ai_abandon("Objetivo fuera de altura navegable", false, not remembered)
			return true
	if ai_intent == Utility.Intent.HUNT:
		if hunger < data.hungry_at * 0.65:
			if perception.sees_target and Defense.intrudes(self, _target):
				_ai_track(_target, Utility.score(self, _target, Utility.Intent.DEFEND), "Saciado: defensa personal")
			else:
				_ai_abandon("Saciado", true)
			return true
		if ai_pursuit_time >= data.pursuit_budget * lerpf(0.8, 1.2, ai_persistence) or _distance_to(ai_hunt_origin) > data.hunt_leash:
			_ai_abandon("Límite de persecución", true)
			return true
		if perception.sees_target and not Utility.hunt_eligible(self, _target):
			if Defense.intrudes(self, _target):
				_ai_track(_target, Utility.score(self, _target, Utility.Intent.DEFEND), "Defensa sin caza")
			else:
				_ai_abandon("Objetivo de caza fuera de alcance")
			return true
	if state == State.INVESTIGATE and _state_time >= data.search_duration:
		_ai_abandon("Investigación agotada")
		return true
	if state == State.SEARCH and ai_search_elapsed >= data.search_duration * lerpf(0.85, 1.15, ai_persistence):
		_ai_abandon("Búsqueda agotada")
		return true
	return false
