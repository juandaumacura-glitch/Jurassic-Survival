extends "res://scripts/world/fase9_lab_population.gd"

## Señalización, controles y reinicio de pruebas.

func _add_day_night_and_locomotion_lab() -> void:
	var lab_node := Node3D.new()
	lab_node.name = "Lab"
	lab_node.set_script(PHASE7_LAB_SCRIPT)
	add_child(lab_node)

func _build_guide() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "LaboratoryGuide"
	add_child(canvas)
	guide_label = Label.new()
	guide_label.position = Vector2(24, 150)
	guide_label.size = Vector2(650, 190)
	guide_label.add_theme_font_size_override("font_size", 16)
	guide_label.add_theme_color_override("font_color", Color(0.94, 0.96, 0.86))
	guide_label.add_theme_color_override("font_outline_color", Color(0.04, 0.07, 0.05))
	guide_label.add_theme_constant_override("outline_size", 5)
	guide_label.text = "LABORATORIO FASE 9\nWASD: mover / nadar · Shift: correr · Espacio: saltar / subir · Ctrl: agacharse / bucear\nF3: depuración · F4: tropiezo · F7: cojera · Shift+F7: otra pata · F8: caída · F9: hora\nF12: reiniciar dinosaurios · E/G: agarrar y lanzar · Q/X: equipo"
	canvas.add_child(guide_label)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F12:
		_reset_test_species()
		get_viewport().set_input_as_handled()

func _reset_test_species() -> void:
	# Recrear las muestras restaura también colisiones, comida, estado de IA,
	# temporizadores y el rig. Cambiar solo la vida dejaba cadáveres activos.
	var debug_enabled := false
	for dinosaur: Dinosaur in test_dinosaurs:
		if not is_instance_valid(dinosaur):
			continue
		debug_enabled = debug_enabled or is_instance_valid(dinosaur._debug)
		remove_child(dinosaur)
		dinosaur.queue_free()
	test_dinosaurs.clear()
	_spawn_test_species()
	for dinosaur: Dinosaur in test_dinosaurs:
		if dinosaur.data.diet == DinosaurData.Diet.HERBIVORE:
			dinosaur.hunger = 35.0
		if debug_enabled:
			dinosaur.set_debug(true)
	print("Laboratorio: dinosaurios reiniciados.")
