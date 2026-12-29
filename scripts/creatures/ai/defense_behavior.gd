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
	if _distance_to(ai_hunt_origin) >= Defense.conflict_leash(self, _target):
		_ai_abandon("Defensa: límite del conflicto")
		return true
	if not perception.sees_target:
		# La pérdida visual nunca abre una ventana y tampoco congela el reloj.
		if ai_pursuit_time >= maxf(data.defense_budget, ai_response_deadline):
			_finish_defense_budget()
			return true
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
	if retaliating and ai_response_deadline < 0.0:
		var response := Defense.response_window(self)
		ai_response_deadline = minf(data.defense_budget + response, maxf(data.defense_budget, ai_pursuit_time + response))
	if ai_pursuit_time >= (maxf(data.defense_budget, ai_response_deadline) if retaliating else data.defense_budget):
		_finish_defense_budget()
		return true
	var escalation := Defense.escalation_range(self, _target)
	if not retaliating and state == State.THREATEN and distance > escalation \
			and _state_time >= Defense.passive_warning_limit(self):
		# Advertir no obliga a perseguir. Recuerda al intruso que no avanza,
		# sin prohibir responder a una nueva agresión o aproximación visible.
		ai_encounters.remember_warning(_target.get_instance_id(), _target.global_position, ai_clock)
		var away := global_position - _target.global_position
		away.y = 0.0
		_ai_abandon("Defensa: advertencia cumplida", false, false)
		# Un carnívoro que acaba de cazar no debe alejarse de la
		# carroña visible por un intruso que no escaló. Reutilizar
		# selección de comida y sus requisitos de visión/relación.
		if data.eats_meat and _try_eat():
			return true
		if away.length_squared() > 0.01:
			_go_to(global_position + away.normalized() * 2.5)
		return true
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

## El fin de la ventana exige una pausa incluso si continúan los impactos.
func _finish_defense_budget() -> void:
	if ai_response_deadline >= 0.0:
		ai_response_recover_until = ai_clock + 3.0
	_ai_abandon("Defensa: límite del conflicto")
