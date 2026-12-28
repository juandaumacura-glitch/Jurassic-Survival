extends "res://scripts/world/fase9_lab_interface.gd"
class_name Fase9Lab

func _ready() -> void:
	_build_environment()
	_build_ground_and_pool()
	_build_water_volume()
	_build_navigation()
	_spawn_player()
	await get_tree().physics_frame
	_spawn_test_species()
	_add_day_night_and_locomotion_lab()
	_build_guide()
	print("Laboratorio Fase 9 listo: natación, nueve especies y pruebas de IA.")

