extends "res://scripts/creatures/dinosaur_targeting.gd"

## Defensa de proximidad: observar/advertir, avanzar solo si persiste
## la invasión, liberar al intruso. Nunca deriva una defensa a SEARCH.
func _think_defense(delta: float) -> bool:
	if not dynamic_ai or not _ai_is_defensive() or not _ai_engaged():
		return false
	if not _valid(_target):
		_ai_abandon("Defensa: intruso ausente")
		return true
	if ai_pursuit_time >= data.defense_budget or _distance_to(ai_hunt_origin) >= data.defense_leash:
		_ai_abandon("Defensa: límite del conflicto")
		return true
	if not perception.sees_target:
		_windup = -1.0
		_has_destination = false
		if perception.time_unseen > minf(1.0, data.lost_sight_grace):
			_ai_abandon("Defensa: perdió contacto")
		elif ai_seen:
			_face(perception.last_seen, delta)
		return true
	var distance := global_position.distance_to(_target.global_position)
	if distance > Defense.release(self):
		_ai_abandon("Defensa: intruso se alejó")
		return true
	# Si el intruso abandona el espacio de escalada, la embestida se cancela
	# aunque aún se vea al intruso dentro de la zona de advertencia.
	if state == State.ATTACK and (distance > Defense.strike(self) + 0.65 or (_windup < 0.0 and _cooldown > 0.0)):
		ai_reason = "Defensa: mantiene advertencia"
		_change(State.THREATEN)
		return true
	if state != State.ATTACK:
		_has_destination = false
		_face(_target.global_position, delta)
		ai_reason = "Defensa: advierte al intruso" if ai_intent == Utility.Intent.DEFEND else "Disputa: advierte al rival"
		if distance <= Defense.strike(self) and _state_time >= data.defense_warning and _cooldown <= 0.0 and _facing(_target.global_position) < 0.8:
			ai_reason = "Defensa: ataque para alejar"
			_change(State.ATTACK)
		return true
	# Reutiliza la mordida/embestida real y su tiempo de preparación,
	# pero sin flanquear ni cazar más allá del conflicto defensivo.
	return false
