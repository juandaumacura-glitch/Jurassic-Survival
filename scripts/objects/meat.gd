extends RigidBody3D

## Trozo de carne: se agarra, se lanza y los carnívoros hambrientos lo comen.

@export var meat: float = 30.0


func _ready() -> void:
	add_to_group("food")


func eat(amount: float) -> float:
	var taken := minf(amount, meat)
	meat -= taken
	if meat <= 0.0:
		remove_from_group("food")
		queue_free()
	return taken
