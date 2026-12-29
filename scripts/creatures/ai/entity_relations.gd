extends RefCounted
class_name DinosaurRelations

## Identidad y relación ecológica son distintas de la intención de acción.
## No infiere identidades a partir del nombre, malla, ruido o posición.
enum Identity { UNKNOWN, PLAYER, HERBIVORE, CARNIVORE, OMNIVORE, CORPSE }
enum Relation { UNKNOWN, SELF, ALLY, SAME_SPECIES, PLAYER, PREY, HERBIVORE, TERRITORIAL, PREDATOR, COMPETITOR, AGGRESSOR, CORPSE }

static func identity(candidate: Node3D) -> Identity:
	if not is_instance_valid(candidate) or not candidate.is_inside_tree() or candidate.is_queued_for_deletion():
		return Identity.UNKNOWN
	if candidate is PlayerController:
		return Identity.PLAYER
	if not candidate is DinosaurCore or candidate.data == null:
		return Identity.UNKNOWN
	if candidate.state == DinosaurCore.State.DEAD:
		return Identity.CORPSE
	match candidate.data.diet:
		DinosaurData.Diet.HERBIVORE: return Identity.HERBIVORE
		DinosaurData.Diet.CARNIVORE: return Identity.CARNIVORE
		DinosaurData.Diet.OMNIVORE: return Identity.OMNIVORE
	return Identity.UNKNOWN

## Reglas de perfil sin mundo, percepción, manada ni distancias.
## La matriz de desarrollo comparte estas reglas con la IA en ejecución.
static func profile_predator(profile: DinosaurData) -> bool:
	return profile != null and (profile.diet == DinosaurData.Diet.CARNIVORE or (profile.diet == DinosaurData.Diet.OMNIVORE and profile.eats_meat and not profile.prey.is_empty()))

static func profile_can_hunt(observer: DinosaurData, candidate: DinosaurData = null, player: bool = false) -> bool:
	if observer == null or observer.timid or not observer.eats_meat or observer.diet == DinosaurData.Diet.HERBIVORE:
		return false
	if player:
		return observer.hunts_player
	return candidate != null and candidate.species != observer.species and not profile_predator(candidate) and observer.prey.has(candidate.species)

static func profile_can_defend(observer: DinosaurData, candidate: DinosaurData = null, player: bool = false) -> bool:
	if observer == null or observer.timid:
		return false
	if player:
		return observer.diet != DinosaurData.Diet.HERBIVORE or observer.territorial
	if candidate == null:
		return false
	if observer.diet == DinosaurData.Diet.HERBIVORE:
		return observer.territorial and profile_predator(candidate)
	return profile_predator(candidate) or candidate.territorial

static func is_predator(candidate: Node3D) -> bool:
	var kind := identity(candidate)
	return (kind == Identity.CARNIVORE or kind == Identity.OMNIVORE) and profile_predator(candidate.data)

static func same_pack(observer: DinosaurCore, candidate: Node3D) -> bool:
	return is_instance_valid(candidate) and candidate is DinosaurCore and observer.shares_pack_with(candidate)

static func can_hunt(observer: DinosaurCore, candidate: Node3D) -> bool:
	if not observer._valid(candidate) or candidate == observer:
		return false
	if candidate is PlayerController:
		return profile_can_hunt(observer.data, null, true) and observer._distance_to(candidate.global_position) <= observer.data.player_hunt_range
	return candidate is DinosaurCore and not same_pack(observer, candidate) and profile_can_hunt(observer.data, candidate.data)

static func can_defend(observer: DinosaurCore, candidate: Node3D) -> bool:
	if not observer._valid(candidate) or candidate == observer or same_pack(observer, candidate):
		return false
	if candidate is PlayerController:
		return profile_can_defend(observer.data, null, true)
	return candidate is DinosaurCore and profile_can_defend(observer.data, candidate.data)

static func can_scavenge(observer: DinosaurCore, candidate: Node3D) -> bool:
	if observer.data.diet == DinosaurData.Diet.HERBIVORE or not observer.data.eats_meat or candidate == observer:
		return false
	if identity(candidate) != Identity.CORPSE or not candidate.is_in_group("food"):
		return false
	# Nunca consume compañeros ni congéneres; carroña de carnívoro
	# solo si se habilita expresamente en un futuro perfil.
	return candidate.meat > 0.0 and not same_pack(observer, candidate) 		and observer.data.species != candidate.data.species 		and (candidate.data.diet == DinosaurData.Diet.HERBIVORE or observer.data.scavenge_carnivores)

static func relation(observer: DinosaurCore, candidate: Node3D) -> Relation:
	var kind := identity(candidate)
	if kind == Identity.UNKNOWN:
		return Relation.UNKNOWN
	if candidate == observer:
		return Relation.SELF
	if kind == Identity.CORPSE:
		return Relation.CORPSE
	if not observer._valid(candidate):
		return Relation.UNKNOWN
	if same_pack(observer, candidate):
		return Relation.ALLY
	if observer.ai_defense_time > 0.0 and candidate == observer.ai_attacker:
		return Relation.AGGRESSOR
	if kind == Identity.PLAYER:
		return Relation.PLAYER
	if candidate.data.species == observer.data.species:
		return Relation.SAME_SPECIES
	if is_predator(candidate):
		return Relation.COMPETITOR if is_predator(observer) else Relation.PREDATOR
	if candidate.data.territorial:
		return Relation.TERRITORIAL
	return Relation.PREY if can_hunt(observer, candidate) else Relation.HERBIVORE

static func describe(observer: DinosaurCore, candidate: Variant) -> String:
	if not is_instance_valid(candidate) or not candidate is Node3D:
		return "Sin objetivo"
	return "%s / %s" % [Identity.keys()[identity(candidate)], Relation.keys()[relation(observer, candidate)]]
