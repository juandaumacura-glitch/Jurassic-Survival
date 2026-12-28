extends RefCounted
class_name ConsumableContacts

## Los suministros en mano no pueden convertirse en plataformas de criaturas.
## Conserva las colisiones con mundo y objetos ajenos a los dinosaurios.
## Cada par registra solo las excepciones creadas por este módulo.
const ITEM_SIDE := 1
const CREATURE_SIDE := 2
# Margen conservador para la cápsula de 0.6 x 1.8 m y los suministros.
const CLEAR_DISTANCE := 1.5
var _pairs: Dictionary[int, int] = {}

func protect(item: RigidBody3D) -> void:
	if not item.is_inside_tree() or item.is_queued_for_deletion():
		return
	_prune(item, false, true)
	var own_exceptions := item.get_collision_exceptions()
	for node in item.get_tree().get_nodes_in_group("dinosaurs"):
		var creature := node as PhysicsBody3D
		if not _active(creature):
			continue
		var key := creature.get_instance_id()
		if _pairs.has(key):
			continue
		var added := 0
		if not own_exceptions.has(creature):
			item.add_collision_exception_with(creature)
			added |= ITEM_SIDE
		if not creature.get_collision_exceptions().has(item):
			creature.add_collision_exception_with(item)
			added |= CREATURE_SIDE
		_pairs[key] = added

func release_clear_pairs(item: RigidBody3D) -> bool:
	_prune(item, false, false)
	return not _pairs.is_empty()

func clear(item: RigidBody3D) -> void:
	_prune(item, true, false)

func _active(node: Variant) -> bool:
	return is_instance_valid(node) and node.is_inside_tree() and not node.is_queued_for_deletion()

func _prune(item: RigidBody3D, force: bool, held: bool) -> void:
	for key in _pairs.keys():
		if not is_instance_id_valid(key):
			_pairs.erase(key)
			continue
		var creature := instance_from_id(key) as PhysicsBody3D
		if not is_instance_valid(creature):
			_pairs.erase(key)
			continue
		if not force and _active(item) and _active(creature):
			if held:
				continue
			# No reactivar una colisión mientras el objeto y la cápsula
			# puedan seguir interpenetrados tras soltarlo o lanzarlo.
			var center := creature.global_position + Vector3.UP * 0.9
			if item.global_position.distance_squared_to(center) <= CLEAR_DISTANCE * CLEAR_DISTANCE:
				continue
		var added: int = _pairs[key]
		if added & ITEM_SIDE:
			item.remove_collision_exception_with(creature)
		if added & CREATURE_SIDE:
			creature.remove_collision_exception_with(item)
		_pairs.erase(key)
