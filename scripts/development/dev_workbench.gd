extends CanvasLayer
class_name JurassicDevWorkbench

## Solo se instancia en escenas de desarrollo. F1 no existe en la partida normal.
var telemetry := JurassicDevTelemetry.new()
var panel: PanelContainer
var hint: Label
var profile_tab: JurassicDevProfileTab
var actor_list: OptionButton
var inspector_label: Label
var history_label: RichTextLabel
var perf_label: Label
var simulation_button: Button
var status: Label
var is_open := false
var previous_pause := false
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var player_id := 0
var previous_move := true
var previous_capture := true
var input_states: Dictionary = {}
var sample_time := 0.0
var actor_ids: Array[int] = []
var can_apply := false

func _ready() -> void:
	can_apply = get_parent().has_method("run_profile")
	hint = Label.new()
	hint.text = "F1 · Herramientas de desarrollo"
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	hint.position = Vector2(12, 12)
	hint.add_theme_color_override("font_color", Color(0.87, 0.96, 0.83))
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 6)
	add_child(hint)
	_build_panel()

func _build_panel() -> void:
	panel = PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 20
	panel.offset_top = 20
	panel.offset_right = -20
	panel.offset_bottom = -20
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.055, 0.085, 0.075, 0.98)
	background.border_color = Color(0.29, 0.43, 0.34)
	background.set_border_width_all(1)
	background.set_corner_radius_all(12)
	background.content_margin_left = 18
	background.content_margin_right = 18
	background.content_margin_top = 14
	background.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", background)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var heading := Label.new()
	heading.text = "JURASSIC  /  Banco de desarrollo"
	heading.add_theme_font_size_override("font_size", 24)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	simulation_button = _button(header, "Simular", _toggle_simulation)
	_button(header, "Cerrar (F1)", close_panel)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(status)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(tabs)
	var ai := _tab(tabs, "IA en vivo")
	actor_list = OptionButton.new()
	actor_list.item_selected.connect(func(_index: int) -> void: _refresh_inspector())
	ai.add_child(actor_list)
	var inspector_scroll := ScrollContainer.new()
	inspector_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ai.add_child(inspector_scroll)
	inspector_label = Label.new()
	inspector_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inspector_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector_scroll.add_child(inspector_label)
	var transitions := _tab(tabs, "Transiciones")
	_button(transitions, "Limpiar historial", func() -> void: telemetry.history.clear(); _refresh_inspector())
	history_label = RichTextLabel.new()
	history_label.scroll_following = true
	history_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	transitions.add_child(history_label)
	profile_tab = JurassicDevProfileTab.new()
	profile_tab.name = "Perfiles"
	tabs.add_child(profile_tab)
	profile_tab.setup(can_apply)
	profile_tab.apply_requested.connect(_apply_profile)
	profile_tab.reset_requested.connect(_reset_profile)
	profile_tab.create_matrix(_tab(tabs, "Relaciones"))
	var perf := _tab(tabs, "Rendimiento")
	perf_label = Label.new()
	perf_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	perf.add_child(perf_label)
	_button(perf, "Reiniciar muestras", func() -> void: telemetry.samples.clear())
	var qa := _tab(tabs, "Pruebas y recursos")
	var instructions := Label.new()
	instructions.text = "Ejecutar desde la raíz del proyecto:\npython tests/run_qa.py --godot godot --jobs 2\npython tests/run_qa.py --group ia\npython tests/run_qa.py --group desarrollo\npython tests/run_strict.py --godot godot\n\nResultados: test_reports/qa_*/resumen.json y registros individuales.\nLos borradores .tres viven en user://jurassic_dev/profiles. No se incorporan automáticamente al juego.\nFlujo de recursos: fuente propia/licenciada → revisión de escala y colisión → importar → prueba → Git."
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qa.add_child(instructions)
	_button(qa, "Abrir carpeta de borradores", _open_drafts)
	panel.hide()

func _tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = title
	box.add_theme_constant_override("separation", 10)
	tabs.add_child(box)
	return box

func _button(parent: Control, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		if is_open:
			close_panel()
		else:
			open_panel()
		get_viewport().set_input_as_handled()

func open_panel() -> void:
	if is_open:
		return
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	if not is_instance_valid(player):
		return
	previous_pause = get_tree().paused
	previous_mouse = Input.mouse_mode
	player_id = player.get_instance_id()
	previous_move = player.can_move
	previous_capture = player.mouse_captured
	player.can_move = false
	player.mouse_captured = false
	_suspend_input(get_parent())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	is_open = true
	get_tree().paused = true
	panel.show()
	hint.hide()
	_update_status()
	_sample(0.0)

func _suspend_input(node: Node) -> void:
	if node == self:
		return
	var flags := Vector2i(int(node.is_processing_unhandled_input()), int(node.is_processing_unhandled_key_input()))
	if flags != Vector2i.ZERO:
		input_states[node.get_instance_id()] = flags
		node.set_process_unhandled_input(false)
		node.set_process_unhandled_key_input(false)
	for child in node.get_children():
		_suspend_input(child)

func close_panel() -> void:
	if not is_open:
		return
	is_open = false
	for id: int in input_states:
		var node := instance_from_id(id) as Node
		if is_instance_valid(node) and node.is_inside_tree():
			var flags: Vector2i = input_states[id]
			node.set_process_unhandled_input(flags.x != 0)
			node.set_process_unhandled_key_input(flags.y != 0)
	input_states.clear()
	var player := instance_from_id(player_id) as PlayerController
	if is_instance_valid(player) and player.is_inside_tree():
		player.can_move = previous_move
		player.mouse_captured = previous_capture
	Input.mouse_mode = previous_mouse
	get_tree().paused = previous_pause
	panel.hide()
	hint.show()

func _exit_tree() -> void:
	if is_open:
		close_panel()

func _toggle_simulation() -> void:
	if is_open:
		get_tree().paused = not get_tree().paused
		_update_status()

func _update_status() -> void:
	simulation_button.text = "Simular" if get_tree().paused else "Pausar"
	status.text = ("Pausado" if get_tree().paused else "Simulación activa · jugador inmóvil") + (" | Patio de IA" if can_apply else " | Isla Bruma · observación")

func _apply_profile(profile: DinosaurData) -> void:
	if not can_apply or not is_open:
		return
	if get_parent().call("run_profile", profile) == true:
		profile_tab.status.text = "Actor recreado con el borrador: " + String(profile.species)
		_sample(0.0)
	else:
		profile_tab.status.text = JurassicDevProfiles.validate(profile)

func _reset_profile() -> void:
	if can_apply and is_open:
		get_parent().call("reset_profile")
		profile_tab.status.text = "Actor original restaurado."
		_sample(0.0)

func _open_drafts() -> void:
	var path := ProjectSettings.globalize_path(JurassicDevProfiles.DRAFT_DIR)
	if DirAccess.make_dir_recursive_absolute(path) == OK:
		OS.shell_open(path)

func _process(delta: float) -> void:
	# No escanea cada frame; incluso cerrado registra cambios para inspección posterior.
	sample_time += delta
	if sample_time >= 0.25:
		var interval := sample_time
		sample_time = 0.0
		_sample(interval)

func _sample(delta: float) -> void:
	var actors := get_tree().get_nodes_in_group("dinosaurs")
	telemetry.observe(actors, delta, not get_tree().paused)
	if not is_open:
		return
	var ids: Array[int] = []
	for node in actors:
		if node is Dinosaur and node.is_inside_tree() and not node.is_queued_for_deletion() and node.data != null:
			ids.append(node.get_instance_id())
	if ids != actor_ids:
		var previous := _selected_id()
		actor_ids = ids
		actor_list.clear()
		for id in ids:
			var actor := instance_from_id(id) as Dinosaur
			actor_list.add_item("%s · %s" % [actor.name, actor.data.species])
		if not ids.is_empty():
			actor_list.select(maxi(0, ids.find(previous)))
	_refresh_inspector()

func _selected_id() -> int:
	var index := actor_list.selected
	return actor_ids[index] if index >= 0 and index < actor_ids.size() else 0

func _refresh_inspector() -> void:
	var actor := instance_from_id(_selected_id()) as Dinosaur if _selected_id() != 0 else null
	inspector_label.text = telemetry.inspector(actor)
	var new_history := "\n".join(telemetry.history)
	if history_label.text != new_history:
		history_label.text = new_history
	perf_label.text = telemetry.performance()
