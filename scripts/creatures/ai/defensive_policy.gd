extends RefCounted
class_name DinosaurDefensePolicy

## Umbrales diferenciados de inicio, escalada y final. Solo se utiliza
## tras confirmar visión; no es un sensor de posiciones ocultas.
static func can_defend(observer: DinosaurCore, candidate: Node3D) -> bool:
	return DinosaurRelations.can_defend(observer, candidate)

static func notice(observer: DinosaurCore) -> float:
	return maxf(observer.bite_range + 1.0, observer.data.defense_notice_range)

static func strike(observer: DinosaurCore) -> float:
	return minf(notice(observer), maxf(observer.bite_range + 0.35, observer.data.defense_attack_range))

static func release(observer: DinosaurCore) -> float:
	return maxf(notice(observer) + 1.0, observer.data.defense_release_range)

static func intrudes(observer: DinosaurCore, candidate: Node3D) -> bool:
	if not can_defend(observer, candidate):
		return false
	# Un depredador en territorio del herbívoro merece vigilancia a mayor distancia.
	var limit := notice(observer)
	if candidate is DinosaurCore and observer.data.territorial and observer.should_defend_against(candidate):
		limit = minf(observer.data.defense_range, release(observer))
	return observer.global_position.distance_to(candidate.global_position) <= limit
