extends AnimatableBody3D

## Zona de impacto de malla, sin colisión de movimiento.
@export var leg_index := -1


func get_damage_owner() -> Object:
	return get_parent()


func apply_damage(amount: float, point: Vector3, direction: Vector3) -> void:
	apply_damage_from(amount, point, direction, null)


func apply_damage_from(amount: float, point: Vector3, direction: Vector3, attacker: Node3D) -> void:
	var owner_dino := get_parent() as DinosaurCore
	if not is_instance_valid(owner_dino) or not owner_dino.is_inside_tree() or owner_dino.is_queued_for_deletion():
		return
	if leg_index >= 0:
		owner_dino.apply_leg_damage(leg_index, amount, point, direction, attacker)
	else:
		owner_dino.apply_damage(amount, point, direction, attacker, false)
