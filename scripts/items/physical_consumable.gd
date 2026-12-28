extends RigidBody3D
class_name PhysicalConsumable

## El recurso es compartible; las porciones pertenecen a la instancia física.
@export var data: ConsumableData
var remaining: int = 0
var _held := false
var _contacts := ConsumableContacts.new()

func _ready() -> void:
	set_physics_process(false)
	if data == null:
		push_error("Consumible sin recurso: %s" % name)
		return
	remaining = maxi(data.portions, 1)
	add_to_group("survival_consumables")

## El brazo sigue sujetando un RigidBody3D con resorte y colisiones de escenario.
## Solo se aísla el contacto que transmite fuerzas a las criaturas.
func begin_hold() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_held = true
	_contacts.protect(self)
	set_physics_process(true)

func end_hold() -> void:
	_held = false
	if not is_inside_tree() or is_queued_for_deletion():
		_contacts.clear(self)
		set_physics_process(false)
		return
	set_physics_process(_contacts.release_clear_pairs(self))

func _physics_process(_delta: float) -> void:
	if _held:
		_contacts.protect(self)
	else:
		set_physics_process(_contacts.release_clear_pairs(self))

func _exit_tree() -> void:
	_held = false
	_contacts.clear(self)
	set_physics_process(false)

func has_portion() -> bool:
	return data != null and remaining > 0 and not is_queued_for_deletion()

func take_portion() -> bool:
	if not has_portion():
		return false
	remaining -= 1
	if remaining == 0:
		if not data.keep_container:
			queue_free()
		else:
			var label := get_node_or_null("Label") as Label3D
			if label != null:
				label.text = "VACÍO"
	return true

func get_status() -> String:
	if data == null:
		return "Objeto sin datos"
	if not has_portion():
		return "%s · vacío" % data.display_name
	return "%s · %d/%d · clic: usar" % [data.display_name, remaining, data.portions]
