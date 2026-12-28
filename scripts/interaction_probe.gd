extends Node
class_name InteractionProbe

## Utilidad inicial para comprobar si el rayo del jugador detecta un objeto.
## La interacción real y el agarre físico se implementarán en la Fase 3.

@export var ray_path: NodePath
@onready var ray: RayCast3D = get_node_or_null(ray_path) as RayCast3D

func get_target() -> Object:
    if ray == null:
        return null
    ray.force_raycast_update()
    if ray.is_colliding():
        return ray.get_collider()
    return null
