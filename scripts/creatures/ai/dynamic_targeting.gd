extends "res://scripts/creatures/ai/encounter_tracking.gd"

## Selección y reevaluación de objetivos, con cadencia de decisión.
func _ai_select() -> void:
	if state == State.DEAD or state == State.FLEE or data.timid:
		return
	if (_ai_engaged() or ai_intent != Utility.Intent.NONE) and not _valid(_target):
		_ai_abandon("Objetivo perdido o muerto")
		return
	if not is_instance_valid(_target):
		_target = null
	if _valid(_target) and _ai_engaged():
		if stamina <= data.retreat_stamina or health <= flee_health:
			var retreat_point := perception.last_seen if ai_seen else global_position - global_basis.z
			_ai_abandon("Fatiga o heridas: retirada", true)
			call("_flee_from_point", retreat_point, false)
			return
		if not _ai_is_defensive():
			if ai_intent == Utility.Intent.HUNT and hunger < data.hungry_at * 0.65:
				# Resolver tras actualizar percepción en este mismo paso.
				return
			# El presupuesto y la pérdida de visión se resuelven en la
			# guardia/comportamiento tras actualizar la percepción.
		# Defensa cerrada: la acción evalúa la visión fresca y su propio
		# presupuesto antes de permitir una mordida. No cambia de víctima.
		else:
			# Durante una defensa solo se reconsidera un agresor confirmado
			# o un depredador dominante. No se busca una presa más rentable.
			if ai_decision_left <= 0.0:
				ai_decision_left = data.decision_interval
				var eye_defense := get_eye_position()
				for rival: DinosaurCore in living_dinosaurs():
					if rival != self and rival.is_targetable() and Utility.dangerous_rival(self, rival) \
							and _distance_to(rival.global_position) < minf(9.0, data.sight_range) \
							and perception.can_see(self, eye_defense, rival):
						var danger := rival.global_position
						_ai_abandon("Defensa: evita depredador dominante", true)
						call("_flee_from_point", danger, false)
						return
				if Defense.confirmed_aggressor(self, ai_attacker) and ai_attacker != _target \
						and _distance_to(ai_attacker.global_position) <= Defense.conflict_range(self, ai_attacker) \
						and _can_approach_elevation(ai_attacker) \
						and _ai_score_candidate(ai_attacker, eye_defense) > -INF:
					# _ai_track conserva el límite y el origen, incluso al variar el rival.
					_ai_track(ai_attacker, 100.0, "Defensa: nuevo agresor confirmado")
			return
	if not _ai_engaged() and stamina <= data.retreat_stamina:
		if state != State.REST:
			_ai_abandon("Recupera resistencia", true)
		return
	if ai_decision_left > 0.0:
		return
	var interval_scale := 1.0
	if _valid(_player) and _distance_to(_player.global_position) > 70.0 and not _ai_engaged():
		interval_scale = 2.0
	ai_decision_left = data.decision_interval * (1.0 + caution * 0.3) * interval_scale
	var eye := get_eye_position()
	var best: Node3D
	var best_score := -INF
	var current_score := _ai_score_candidate(_target, eye)
	if current_score > -INF:
		best = _target
		best_score = current_score
	var player_score := _ai_score_candidate(_player, eye)
	if player_score > best_score:
		best = _player
		best_score = player_score
	for other: DinosaurCore in living_dinosaurs():
		if other == self or not other.is_targetable():
			continue
		if _distance_to(other.global_position) < minf(9.0, data.sight_range) \
				and Utility.dangerous_rival(self, other) and perception.can_see(self, eye, other):
			var danger := other.global_position
			_ai_abandon("Evita depredador dominante", true)
			call("_flee_from_point", danger, false)
			return
		var score := _ai_score_candidate(other, eye)
		if score > best_score:
			best = other
			best_score = score
	if best == null:
		ai_score = 0.0
		if not _ai_engaged() and state not in [State.SEARCH, State.INVESTIGATE] and ai_intent == Utility.Intent.NONE:
			_target = null
			ai_seen = false
			ai_intent = Utility.Intent.NONE
			perception.reset()
		return
	if best == _target:
		var current_kind := _ai_kind(best)
		if current_kind == Utility.Intent.HUNT and _ai_retreat_from_risk(best):
			return
		if current_kind != ai_intent:
			_ai_track(best, best_score, "Reevalúa intención")
		else:
			ai_score = best_score
		return
	var lost := current_score == -INF
	var best_kind := _ai_kind(best)
	var immediate_defense := best_kind == Utility.Intent.DEFEND and _distance_to(best.global_position) <= Defense.escalation_range(self, best)
	if not lost and not immediate_defense and (ai_commit_time > 0.0 or best_score < current_score + data.switch_margin):
		if _ai_kind(_target) == Utility.Intent.HUNT and _ai_retreat_from_risk(_target):
			return
		ai_score = current_score
		return
	if best_kind == Utility.Intent.HUNT and _ai_retreat_from_risk(best):
		return
	_ai_track(best, best_score, "Defiende espacio personal" if best_kind == Utility.Intent.DEFEND else ("Nueva presa visible" if lost else "Cambia a objetivo de mayor valor"))

## Riesgo alto durante una caza: se evalúa solo en la cadencia de decisión
## para el objetivo elegido y visible. La defensa conserva su política propia.
func _ai_retreat_from_risk(candidate: Node3D) -> bool:
	if not _valid(candidate) or not perception.can_see(self, get_eye_position(), candidate):
		return false
	var assessment := DinosaurRiskAssessment.assess(self, candidate)
	var threshold := lerpf(88.0, 70.0, caution)
	if float(assessment.score) < threshold:
		return false
	var danger := candidate.global_position
	_ai_pause_target(candidate, 12.0)
	_ai_abandon("Riesgo alto de caza (%.0f): retirada" % float(assessment.score), true)
	call("_flee_from_point", danger, false)
	return true
