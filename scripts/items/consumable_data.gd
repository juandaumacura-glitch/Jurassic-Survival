extends Resource
class_name ConsumableData

@export var display_name: String = "Objeto"
@export_range(1, 12) var portions: int = 1
@export var hydration: float = 0.0
@export var nutrition: float = 0.0
@export var health_restore: float = 0.0
@export var energy_restore: float = 0.0
@export var stops_bleeding: bool = false
@export var keep_container: bool = false
