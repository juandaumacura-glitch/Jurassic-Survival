extends Control
class_name SurvivalIndicator

## Indicador original de pulso, visible bajo demanda. Sin HUD permanente de barras.
var value: float = 100.0

func set_health(new_value: float) -> void:
	var next_value := clampf(new_value, 0.0, 100.0)
	# No ignorar el último pequeño cambio al llegar/salir de los extremos.
	var endpoint := next_value == 0.0 or next_value == 100.0 or value == 0.0 or value == 100.0
	if next_value != value and (endpoint or absf(value - next_value) > 0.05):
		value = next_value
		queue_redraw()

func _draw() -> void:
	var color := Color(0.85, 0.36, 0.31)
	if value < 25.0:
		color = Color(1.0, 0.66, 0.27)
	var center := Vector2(32, 33)
	draw_circle(center, 30.0, Color(0.06, 0.09, 0.08, 0.8))
	draw_arc(center, 26.0, -PI * 0.5, TAU - PI * 0.5, 40, Color(0.4, 0.4, 0.37), 4.0, true)
	if value > 0.0:
		draw_arc(center, 26.0, -PI * 0.5, TAU * value / 100.0 - PI * 0.5, 40, color, 4.0, true)
	var heart := PackedVector2Array([Vector2(32, 46), Vector2(16, 32), Vector2(16, 25),
		Vector2(23, 20), Vector2(32, 27), Vector2(41, 20), Vector2(48, 25), Vector2(48, 32)])
	draw_colored_polygon(heart, color)
