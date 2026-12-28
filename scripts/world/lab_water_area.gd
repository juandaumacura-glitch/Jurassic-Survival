extends Area3D
class_name LabWaterArea

## Volumen sencillo de agua para la escena de laboratorio.
## La simulación de natación sigue viviendo en PlayerController.
@export var surface_y: float = 0.9
@export var bottom_y: float = -3.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController:
		(body as PlayerController).set_water_state(true, surface_y, bottom_y)

func _on_body_exited(body: Node3D) -> void:
	if body is PlayerController:
		(body as PlayerController).set_water_state(false, surface_y, bottom_y)
