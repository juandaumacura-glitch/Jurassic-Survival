extends RefCounted

## Memoria local, de tamaño acotado, sin referencias fuertes a actores.
## Las posiciones son observaciones o pistas comunicadas, nunca rastreo oculto.
const MAX_ENTRIES := 16
const WARNING_PAUSE := 30.0
const BLOCKED_PAUSE := 30.0
const WARNING_MOVEMENT_SQ := 6.25
const BLOCKED_MOVEMENT_SQ := 9.0

class Encounter:
	var point: Vector3
	var expires: float
	var iteration: int

	func _init(observed: Vector3, deadline: float, map_iteration: int = -1) -> void:
		point = observed
		expires = deadline
		iteration = map_iteration

var warnings: Dictionary[int, Encounter] = {}
var blocked: Dictionary[int, Encounter] = {}

func _remember(entries: Dictionary[int, Encounter], id: int, entry: Encounter) -> void:
	entries.erase(id)
	if entries.size() >= MAX_ENTRIES:
		entries.erase(entries.keys()[0])
	entries[id] = entry

func remember_warning(id: int, point: Vector3, now: float) -> void:
	_remember(warnings, id, Encounter.new(point, now + WARNING_PAUSE))

func remember_blocked(id: int, point: Vector3, now: float, iteration: int) -> void:
	_remember(blocked, id, Encounter.new(point, now + BLOCKED_PAUSE, iteration))

func warning_repeated(id: int, point: Vector3, now: float, observer_point: Vector3, close_intrusion: bool) -> bool:
	var entry: Encounter = warnings.get(id)
	if entry == null:
		return false
	# Si el cuerpo del observador se aproxima por su propio recorrido,
	# la presencia inmóvil no se transforma en una nueva intrusión.
	var moved_sq := entry.point.distance_squared_to(point)
	var approaching := close_intrusion and moved_sq > 0.0625 \
		and observer_point.distance_to(point) + 0.15 < observer_point.distance_to(entry.point)
	if entry.expires <= now or moved_sq >= WARNING_MOVEMENT_SQ or approaching:
		warnings.erase(id)
		return false
	return true

func route_blocked(id: int, point: Vector3, now: float, iteration: int) -> bool:
	var entry: Encounter = blocked.get(id)
	if entry == null:
		return false
	if entry.expires <= now or entry.iteration != iteration or entry.point.distance_squared_to(point) >= BLOCKED_MOVEMENT_SQ:
		blocked.erase(id)
		return false
	return true

func prune(now: float) -> void:
	for entries in [warnings, blocked]:
		for id in entries.keys():
			var entry: Encounter = entries[id]
			if entry.expires <= now or not is_instance_id_valid(id):
				entries.erase(id)
