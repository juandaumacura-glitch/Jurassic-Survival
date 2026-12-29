extends RefCounted
class_name DinosaurRiskAssessment

## Evaluación de riesgo (0-100) de solo lectura; la política decide retiradas.
## Solo cuenta enemigos y aliados que el observador puede ver.
## Pesos conservados; la política dinámica solo usa el umbral de riesgo alto.
static func assess(actor: DinosaurCore, target: Node3D) -> Dictionary:
	var wounds := (1.0 - clampf(actor.health / maxf(actor.max_health, 1.0), 0.0, 1.0)) * 35.0 \
		+ maxf(actor.leg_injury.x, actor.leg_injury.y) * 15.0
	var rival := 0.0
	if actor._valid(target) and actor.perception.can_see(actor, actor.get_eye_position(), target):
		if target is DinosaurCore:
			rival = clampf(target.max_health / maxf(actor.max_health, 1.0) - 1.0, 0.0, 2.0) * 15.0
		else:
			rival = 10.0
	var enemies := 0
	var allies := 0
	var eye := actor.get_eye_position()
	for other: DinosaurCore in actor.living_dinosaurs():
		if other == actor:
			continue
		var ally := actor.shares_pack_with(other)
		if ally:
			if actor._distance_to(other.global_position) <= actor.data.call_range \
					and actor.perception.can_see(actor, eye, other):
				allies += 1
		elif other != target and DinosaurRelations.is_predator(other) \
				and actor.perception.can_see(actor, eye, other):
			enemies += 1
	var score := wounds + rival + mini(enemies, 3) * 12.0 - mini(allies, 3) * 8.0
	return {
		"score": clampf(score, 0.0, 100.0), "wounds": wounds, "rival": rival,
		"enemies": enemies, "allies": allies, "eating": actor.state == DinosaurCore.State.EAT,
	}
