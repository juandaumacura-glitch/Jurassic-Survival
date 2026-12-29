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

## La represalia distingue al autor confirmado de un intruso pasivo.
## El llamador sigue obligado a comprobar visión, límites y retirada.
static func confirmed_aggressor(observer: DinosaurCore, candidate: Node3D) -> bool:
	return observer.ai_defense_time > 0.0 and observer._valid(candidate) \
		and candidate == observer.ai_attacker and candidate != observer \
		and not DinosaurRelations.same_pack(observer, candidate)

## La advertencia pasiva debe terminar antes del presupuesto máximo del
## conflicto. Los perfiles siguen determinando umbrales y tiempos.
static func passive_warning_limit(observer: DinosaurCore) -> float:
	return minf(observer.data.defense_budget, clampf(observer.data.defense_warning * 3.0, 2.5, 5.0))

## Ventana mínima de reacción desde la primera agresión visible del encuentro.
## El límite se fija una sola vez y NO se renueva por golpes ni por cambio de rival.
static func response_window(observer: DinosaurCore) -> float:
	return clampf(2.0 + observer.bite_windup + observer.bite_cooldown * 0.4, 3.0, 5.0)

## Se admite una reacción más amplia ante daño real, sin usar el radio
## visual completo como alcance de persecución.
static func retaliation_limit(observer: DinosaurCore) -> float:
	return maxf(release(observer), minf(observer.data.sight_range, release(observer) + observer.data.defense_leash))

static func damage_radius(observer: DinosaurCore, distance: float) -> float:
	var passive := release(observer)
	if distance <= passive:
		return passive
	return minf(retaliation_limit(observer), distance + 0.75)

static func conflict_range(observer: DinosaurCore, candidate: Node3D) -> float:
	var passive := release(observer)
	if not confirmed_aggressor(observer, candidate):
		return passive
	return clampf(observer.ai_retaliation_radius, passive, retaliation_limit(observer))

static func conflict_leash(observer: DinosaurCore, candidate: Node3D) -> float:
	if not confirmed_aggressor(observer, candidate):
		return observer.data.defense_leash
	# Permite alcanzar al agresor registrado sin ampliar una defensa pasiva.
	var approach := conflict_range(observer, candidate) - observer.bite_range + 1.25
	return maxf(observer.data.defense_leash, minf(observer.data.hunt_leash, approach))

static func escalation_range(observer: DinosaurCore, candidate: Node3D) -> float:
	return conflict_range(observer, candidate) if confirmed_aggressor(observer, candidate) else strike(observer)

static func intrudes(observer: DinosaurCore, candidate: Node3D) -> bool:
	if not can_defend(observer, candidate):
		return false
	# Un depredador en territorio del herbívoro merece vigilancia a mayor distancia.
	var limit := notice(observer)
	if candidate is DinosaurCore and observer.data.territorial and observer.should_defend_against(candidate):
		limit = minf(observer.data.defense_range, release(observer))
	return observer.global_position.distance_to(candidate.global_position) <= limit
