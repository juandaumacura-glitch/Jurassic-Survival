extends VBoxContainer
class_name JurassicDevProfileTab

signal apply_requested(profile: DinosaurData)
signal reset_requested
var draft: DinosaurData
var selection: OptionButton
var editor: VBoxContainer
var status: Label
var apply_button: Button
var matrix: GridContainer
var profile_controls: Dictionary = {}

func setup(allow_apply: bool) -> void:
	add_theme_constant_override("separation", 8)
	var header := HBoxContainer.new()
	add_child(header)
	selection = OptionButton.new()
	header.add_child(selection)
	for id: String in JurassicDevProfiles.SPECIES:
		selection.add_item(id.capitalize())
	selection.item_selected.connect(_select)
	var restore := Button.new()
	restore.text = "Restaurar ficha"
	header.add_child(restore)
	restore.pressed.connect(func() -> void: _select(selection.selected))
	apply_button = Button.new()
	apply_button.text = "Probar en laboratorio"
	header.add_child(apply_button)
	apply_button.disabled = not allow_apply
	apply_button.pressed.connect(func() -> void: apply_requested.emit(draft))
	var reset := Button.new()
	reset.text = "Actor original"
	header.add_child(reset)
	reset.disabled = not allow_apply
	reset.pressed.connect(func() -> void: reset_requested.emit())
	var save := Button.new()
	save.text = "Guardar borrador"
	header.add_child(save)
	save.pressed.connect(_save)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	editor = VBoxContainer.new()
	editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(editor)
	for key: String in JurassicDevProfiles.FIELDS:
		var limits: Array = JurassicDevProfiles.FIELDS[key]
		var row := HBoxContainer.new()
		editor.add_child(row)
		var caption := Label.new()
		caption.text = limits[0]
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		var spin := SpinBox.new()
		spin.min_value = limits[1]
		spin.max_value = limits[2]
		spin.step = limits[3]
		spin.allow_greater = false
		spin.allow_lesser = false
		spin.custom_minimum_size.x = 120
		row.add_child(spin)
		spin.value_changed.connect(_number_changed.bind(key))
		profile_controls[key] = spin
	for key: String in JurassicDevProfiles.FLAGS:
		var flag := CheckBox.new()
		flag.text = JurassicDevProfiles.FLAGS[key]
		editor.add_child(flag)
		flag.toggled.connect(_flag_changed.bind(key))
		profile_controls[key] = flag
	var label := Label.new()
	label.text = "Presas autorizadas por ficha (no obliga a perseguir)"
	editor.add_child(label)
	for id: String in JurassicDevProfiles.SPECIES:
		var prey_flag := CheckBox.new()
		prey_flag.text = id.capitalize()
		editor.add_child(prey_flag)
		prey_flag.toggled.connect(_prey_changed.bind(id))
		profile_controls["prey:" + id] = prey_flag
	_select(0)

func _select(index: int) -> void:
	draft = JurassicDevProfiles.original(JurassicDevProfiles.SPECIES[index])
	if draft == null:
		status.text = "No se pudo cargar el perfil."
		return
	for key: String in JurassicDevProfiles.FIELDS:
		(profile_controls[key] as SpinBox).set_value_no_signal(float(draft.get(key)))
	for key: String in JurassicDevProfiles.FLAGS:
		(profile_controls[key] as CheckBox).set_pressed_no_signal(bool(draft.get(key)))
	for id: String in JurassicDevProfiles.SPECIES:
		var flag := profile_controls["prey:" + id] as CheckBox
		flag.set_pressed_no_signal(draft.prey.has(StringName(id)))
		flag.disabled = id == String(draft.species) or draft.diet == DinosaurData.Diet.HERBIVORE
	_refresh()

func _number_changed(value: float, key: String) -> void:
	draft.set(key, value)
	_refresh()

func _flag_changed(value: bool, key: String) -> void:
	draft.set(key, value)
	_refresh()

func _prey_changed(value: bool, id: String) -> void:
	if value and not draft.prey.has(StringName(id)):
		draft.prey.append(StringName(id))
	elif not value:
		draft.prey.erase(StringName(id))
	_refresh()

func _refresh() -> void:
	var issue := JurassicDevProfiles.validate(draft)
	status.text = "Copia de trabajo · No modifica archivos originales." if issue.is_empty() else issue
	if is_instance_valid(matrix):
		refresh_matrix()

func _save() -> void:
	var issue := JurassicDevProfiles.validate(draft)
	if not issue.is_empty():
		status.text = issue
		return
	var path := JurassicDevProfiles.save_draft(draft)
	status.text = "Borrador: " + ProjectSettings.globalize_path(path) if not path.is_empty() else "No se pudo guardar el borrador."

func create_matrix(parent: VBoxContainer) -> void:
	var legend := Label.new()
	legend.text = "C: caza posible · D: defensa posible · —: ninguna. Fila observa a columna.\nIncluye borrador seleccionado; sin percepción, hambre, distancia ni manada.\nLa diagonal representa otro individuo de la misma especie; aliados no se atacan."
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(legend)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	matrix = GridContainer.new()
	matrix.columns = 11
	matrix.add_theme_constant_override("h_separation", 8)
	matrix.add_theme_constant_override("v_separation", 8)
	scroll.add_child(matrix)
	refresh_matrix()

func refresh_matrix() -> void:
	for child in matrix.get_children():
		matrix.remove_child(child)
		child.queue_free()
	var profiles: Array[DinosaurData] = []
	_cell("Observador", Color.WHITE)
	for id: String in JurassicDevProfiles.SPECIES:
		profiles.append(draft if draft != null and String(draft.species) == id else JurassicDevProfiles.original(id))
		_cell(id.left(5).capitalize(), Color.WHITE, id)
	_cell("Jugador", Color.WHITE)
	for observer in profiles:
		_cell(String(observer.species), Color.WHITE)
		for candidate in profiles:
			_relation_cell(observer, candidate, false)
		_relation_cell(observer, null, true)

func _relation_cell(observer: DinosaurData, candidate: DinosaurData, player: bool) -> void:
	var hunt := DinosaurRelations.profile_can_hunt(observer, candidate, player)
	var defend := DinosaurRelations.profile_can_defend(observer, candidate, player)
	var code := ("C" if hunt else "") + ("D" if defend else "")
	_cell(code if not code.is_empty() else "—", Color(1.0, 0.66, 0.37) if hunt else (Color(0.98, 0.87, 0.49) if defend else Color(0.62, 0.72, 0.68)))

func _cell(value: String, color: Color, tip: String = "") -> void:
	var label := Label.new()
	label.text = value
	label.tooltip_text = tip
	label.add_theme_color_override("font_color", color)
	matrix.add_child(label)
