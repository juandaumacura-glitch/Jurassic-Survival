extends StaticBody3D
class_name PracticeTarget

## Blanco de pruebas. Los dinosaurios usarán el mismo método apply_damage().

@export var max_health: float = 100.0
var health: float


func _ready() -> void:
	health = max_health


func apply_damage(amount: float, _point: Vector3, _direction: Vector3) -> void:
	if health <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	var mesh := $Mesh as MeshInstance3D
	var material := StandardMaterial3D.new()
	var ratio := health / max_health
	material.albedo_color = Color(0.8, 0.15 + 0.6 * ratio, 0.1) if health > 0.0 else Color(0.15, 0.15, 0.15)
	mesh.material_override = material
