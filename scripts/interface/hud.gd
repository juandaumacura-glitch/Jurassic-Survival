extends CanvasLayer

## Mira y estado del arma sujetada.

@onready var status: Label = $Status
@onready var arm: PlayerArmInteraction = get_parent().get_node("Head/Camera3D/ArmRig")


@onready var player := get_parent() as PlayerController
var _health: Label
var _back: Label
var _survival_indicator: SurvivalIndicator
var _survival_text: Label
var _survival_elapsed := 0.0


func _ready() -> void:
	_health = Label.new()
	_health.position = Vector2(24, 52)
	_health.add_theme_font_size_override("font_size", 22)
	add_child(_health)
	_back = Label.new()
	_back.name = "EquipmentBack"
	_back.anchor_left = 1.0
	_back.anchor_right = 1.0
	_back.offset_left = -370.0
	_back.offset_right = -24.0
	_back.offset_top = 20.0
	_back.offset_bottom = 90.0
	_back.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_back.add_theme_font_size_override("font_size", 19)
	add_child(_back)
	_survival_indicator = SurvivalIndicator.new()
	_survival_indicator.position = Vector2(24, 570)
	_survival_indicator.size = Vector2(64, 66)
	_survival_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_survival_indicator.hide()
	add_child(_survival_indicator)
	_survival_text = Label.new()
	_survival_text.position = Vector2(100, 570)
	_survival_text.add_theme_font_size_override("font_size", 22)
	_survival_text.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.04))
	_survival_text.add_theme_constant_override("outline_size", 5)
	_survival_text.hide()
	add_child(_survival_text)


func _process(delta: float) -> void:
	_health.text = "Vida: %d" % ceili(player.health)
	var weapon := arm.held_body as Weapon if arm.has_held_body() else null
	status.text = weapon.get_status() if weapon != null else ""
	if arm.has_held_body() and arm.held_body is PhysicalConsumable:
		status.text = arm.held_body.get_status()
	_health.visible = not player.survival_enabled
	_back.visible = not player.survival_enabled or _debug_on or arm.inspection_active
	if player.survival_enabled and status.text.is_empty():
		if player.is_bleeding():
			status.text = "Herida sangrando · H: consultar estado"
		elif player.vitals.hydration < 20.0:
			status.text = "Tengo sed"
		elif player.vitals.nutrition < 20.0:
			status.text = "Necesito comer"
		elif player.vitals.stamina <= 5.0:
			status.text = "Necesito recuperar el aliento"
	_update_survival_indicator(delta)
	var back := arm.back_weapon if arm.is_active_node(arm.back_weapon) else null
	_back.text = "ESPALDA: %s\nQ intercambiar · X soltar · F10 ver" % (back.get_status() if back != null else "vacía")
	if arm.inspection_active:
		_back.text += "\nVista de equipo · F10 volver"


func _update_survival_indicator(delta: float) -> void:
	var show_state := player.survival_enabled and (Input.is_action_pressed("inspect_health") or _debug_on)
	_survival_indicator.visible = show_state
	_survival_text.visible = show_state
	if not show_state:
		_survival_elapsed = 0.0
		return
	_survival_elapsed -= delta
	if _survival_elapsed > 0.0:
		return
	_survival_elapsed = 0.15
	var v := player.vitals
	_survival_indicator.set_health(player.health)
	var bleeding := " · SANGRADO" if player.is_bleeding() else ""
	# El 100 debe representar vida completa real (no redondear 99.x).
	var shown_health := 100 if player.health >= player.MAX_HEALTH else mini(99, ceili(player.health))
	_survival_text.text = "Pulso %d%%%s
Agua %d · Alimento %d · Energía %d · Resistencia %d" % [
		shown_health, bleeding, ceili(v.hydration), ceili(v.nutrition), ceili(v.energy), ceili(v.stamina)]
	if _debug_on:
		_survival_text.text += "
Lesiones I/D %d/%d · Brazo %d" % [
			roundi(v.left_leg * 100), roundi(v.right_leg * 100), roundi(v.arm_injury * 100)]


var _debug_on := false


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode == KEY_F3:
		_debug_on = not _debug_on
		get_tree().call_group("dinosaurs", "set_debug", _debug_on)
