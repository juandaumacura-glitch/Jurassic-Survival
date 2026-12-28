extends RigidBody3D

## Trozo de carne: se agarra, se lanza y los carnívoros hambrientos lo comen.

@export var meat: float = 30.0


func _ready() -> void:
	add_to_group("food")


func eat(amount: float) -> float:
	if not is_inside_tree() or is_queued_for_deletion() or not is_in_group("food"):
		return 0.0
	if not is_finite(amount) or amount <= 0.0:
		return 0.0
	if not is_finite(meat) or meat <= 0.0:
		meat = 0.0
		remove_from_group("food")
		queue_free()
		return 0.0
	var taken := minf(amount, meat)
	meat -= taken
	if meat <= 0.0:
		remove_from_group("food")
		queue_free()
	return taken
