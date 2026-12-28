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

static func is_predator(candidate: Node3D) -> bool:
	var kind := identity(candidate)
	return kind == Identity.CARNIVORE or (kind == Identity.OMNIVORE and candidate.data.eats_meat and not candidate.data.prey.is_empty())

static func same_pack(observer: DinosaurCore, candidate: Node3D) -> bool:
	return is_instance_valid(candidate) and candidate is DinosaurCore and observer.shares_pack_with(candidate)

static func can_hunt(observer: DinosaurCore, candidate: Node3D) -> bool:
	if not observer._valid(candidate) or candidate == observer or observer.data.timid or not observer.data.eats_meat 			or observer.data.diet == DinosaurData.Diet.HERBIVORE:
		return false
	if candidate is PlayerController:
		return observer.data.hunts_player and observer._distance_to(candidate.global_position) <= observer.data.player_hunt_range
	return candidate is DinosaurCore and not same_pack(observer, candidate) 		and candidate.data.species != observer.data.species and not is_predator(candidate) 		and observer.can_hunt_species(candidate.data.species)

static func can_defend(observer: DinosaurCore, candidate: Node3D) -> bool:
	if not observer._valid(candidate) or candidate == observer or observer.data.timid or same_pack(observer, candidate):
		return false
	if candidate is PlayerController:
		return observer.data.diet != DinosaurData.Diet.HERBIVORE or observer.data.territorial
	if not candidate is DinosaurCore:
		return false
	if observer.data.diet == DinosaurData.Diet.HERBIVORE:
		return observer.data.territorial and is_predator(candidate)
	return is_predator(candidate) or candidate.data.territorial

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

static func describe(observer: DinosaurCore, candidate: Node3D) -> String:
	if not is_instance_valid(candidate):
		return "Sin objetivo"
	return "%s / %s" % [Identity.keys()[identity(candidate)], Relation.keys()[relation(observer, candidate)]]
