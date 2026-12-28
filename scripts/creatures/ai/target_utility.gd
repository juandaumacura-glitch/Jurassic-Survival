extends RefCounted
class_name DinosaurTargetUtility

## Funciones puras: solo se puntúan candidatos que la percepción ya confirmó.
enum Intent { NONE, HUNT, DEFEND, COMPETE }

const Defense := preload("res://scripts/creatures/ai/defensive_policy.gd")

static func hunt_eligible(observer: DinosaurCore, candidate: Node3D) -> bool:
	return DinosaurRelations.can_hunt(observer, candidate)

static func intent(observer: DinosaurCore, candidate: Node3D) -> Intent:
	if not observer._valid(candidate) or candidate == observer or observer.data.timid:
		return Intent.NONE
	if observer.hunger >= observer.data.hungry_at and hunt_eligible(observer, candidate):
		return Intent.HUNT
	if candidate is DinosaurCore and DinosaurRelations.is_predator(candidate) \
			and DinosaurRelations.is_predator(observer):
		if DinosaurRelations.same_pack(observer, candidate):
			return Intent.NONE
		if observer.state == DinosaurCore.State.EAT and observer.max_health > candidate.max_health * 1.25 \
				and observer._distance_to(candidate.global_position) < 6.0:
			return Intent.COMPETE
	if Defense.intrudes(observer, candidate):
		return Intent.DEFEND
	return Intent.NONE

static func score(observer: DinosaurCore, candidate: Node3D, kind: Intent) -> float:
	if kind == Intent.NONE:
		return -INF
	var distance := observer._distance_to(candidate.global_position)
	var closeness := 1.0 - clampf(distance / maxf(observer.data.sight_range, 1.0), 0.0, 1.0)
	if kind == Intent.DEFEND:
		return 65.0 + closeness * 35.0 + (25.0 if distance <= Defense.strike(observer) else 0.0)
	if kind == Intent.COMPETE:
		return 70.0 + closeness * 20.0
	var vulnerability := 0.0
	var risk := 0.0
	if candidate is DinosaurCore:
		vulnerability = (1.0 - candidate.health / maxf(candidate.max_health, 1.0)) * 25.0
		vulnerability += candidate.leg_injury.length() * 8.0
		risk = clampf(candidate.max_health / maxf(observer.max_health, 1.0) - 1.0, 0.0, 3.0) * lerpf(10.0, 22.0, observer.caution)
		if candidate.data.territorial:
			risk += 12.0
		if not observer.data.pack.is_empty() and is_instance_valid(observer.pack_leader):
			risk *= 0.8
	else:
		# El humano no recibe una bonificación por ser el jugador.
		risk = 8.0 + observer.caution * 8.0
	return 25.0 + observer.hunger * 0.35 + closeness * 34.0 + vulnerability - risk

static func dangerous_rival(observer: DinosaurCore, candidate: DinosaurCore) -> bool:
	return DinosaurRelations.is_predator(observer) \
		and DinosaurRelations.is_predator(candidate) \
		and not DinosaurRelations.same_pack(observer, candidate) \
		and candidate.max_health > observer.max_health * lerpf(1.35, 1.9, 1.0 - observer.caution)
