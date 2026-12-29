extends "res://scripts/creatures/dinosaur_targeting.gd"

## Defensa de proximidad: advertir al intruso y responder al agresor
## confirmado dentro de límites. Nunca deriva una defensa a SEARCH.
func _think_defense(delta: float) -> bool:
	if not dynamic_ai or not _ai_is_defensive() or not _ai_engaged():
		return false
	if not _valid(_target):
		_ai_abandon("Defensa: intruso ausente")
		return true
	# Tras expirar la represalia, la identidad y el perfil deben seguir
	# permitiendo defenderse; un cambio de relación no justifica morder.
	if ai_intent == Utility.Intent.DEFEND and not Defense.confirmed_aggressor(self, _target) and not Defense.can_defend(self, _target):
		_ai_abandon("Defensa: relación ya no justifica conflicto")
		return true
	if ai_intent == Utility.Intent.COMPETE and not DinosaurRelations.is_predator(_target):
		_ai_abandon("Disputa: objetivo ya no es rival")
		return true
	if ai_pursuit_time >= data.defense_budget or _distance_to(ai_hunt_origin) >= Defense.conflict_leash(self, _target):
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
	if distance > Defense.conflict_range(self, _target):
		_ai_abandon("Defensa: intruso se alejó")
		return true
	var retaliating := Defense.confirmed_aggressor(self, _target)
	var escalation := Defense.escalation_range(self, _target)
	# Si el intruso abandona el espacio de escalada, la embestida se cancela
	# aunque aún se vea al intruso dentro de la zona de advertencia.
	if state == State.ATTACK and (distance > escalation + 0.65 or (_windup < 0.0 and _cooldown > 0.0)):
		ai_reason = "Defensa: recupera tras represalia" if retaliating else "Defensa: mantiene advertencia"
		_change(State.THREATEN)
		return true
	if state != State.ATTACK:
		_has_destination = false
		_face(_target.global_position, delta)
		if retaliating:
			ai_reason = "Defensa: recupera tras represalia" if _cooldown > 0.0 else "Defensa: prepara represalia"
		else:
			ai_reason = "Defensa: advierte al intruso" if ai_intent == Utility.Intent.DEFEND else "Disputa: advierte al rival"
		var warning_time := minf(data.defense_warning, 0.35) if retaliating else data.defense_warning
		if distance <= escalation and _state_time >= warning_time and _cooldown <= 0.0 and _facing(_target.global_position) < 0.8:
			ai_reason = "Defensa: responde al agresor confirmado" if retaliating else "Defensa: ataque para alejar"
			_change(State.ATTACK)
		return true
	# Reutiliza la mordida/embestida real y su tiempo de preparación,
	# pero sin flanquear ni cazar más allá del conflicto defensivo.
	return false
