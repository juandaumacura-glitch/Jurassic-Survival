extends CharacterBody3D
class_name DinosaurCore

## Dinosaurio con estados de caza y supervivencia. Camina siempre hacia donde mira y usa
## la malla de navegación para rodear obstáculos.

signal state_changed(previous: State, current: State)

enum State { WANDER, INVESTIGATE, THREATEN, ATTACK, FLEE, DEAD, SEARCH, STALK, EAT, REST, GRAZE }

## Ficha de la especie. Sin ficha usa los valores de este inspector.
@export var data: DinosaurData

@export_category("Vida")
@export var max_health: float = 120.0
@export var flee_health: float = 45.0

@export_category("Movimiento")
@export var walk_speed: float = 1.8
@export var run_speed: float = 5.2
@export var acceleration: float = 12.0
@export var turn_speed: float = 4.0
@export var wander_radius: float = 9.0
@export var gravity: float = 18.0

@export_category("Ataque")
@export var bite_damage: float = 20.0
@export var bite_range: float = 2.1
@export var bite_windup: float = 0.45
@export var bite_cooldown: float = 1.4

const MIN_STATE_TIME := 1.0

var state: State = State.WANDER
var health: float
## Daño localizado persistente (0 = sana, 1 = lesión máxima).
var leg_injury := Vector2.ZERO
var weapon_alert_time := 0.0
var last_weapon_noise := Vector3.ZERO
var home: Vector3
var territory_center: Vector3
var rng := RandomNumberGenerator.new()

var _state_time: float = 0.0
var _has_destination := false
var _path := PackedVector3Array()
var _rest_time := 1.0
var _windup := -1.0
var _stuck_time := 0.0
var _detour_time := 0.0
@export_category("Locomoción procedural")
@export var weighted_turns := true
@export var balance_enabled := true
@export var advanced_ecology := false
## Las escenas históricas conservan la conducta anterior para regresiones.
@export var dynamic_ai := false
var ai_reason := "Explorar"
var ai_score := 0.0
var ai_attacker: Node3D
var ai_defense_time := 0.0
## Radio capturado al recibir daño, no es alcance de mordida ni visión.
var ai_retaliation_radius := 0.0
var ai_curiosity := 0.5
var ai_persistence := 0.5
var ai_cooperation := 0.5
var ai_role := "Individual"
var locomotion: Variant = null
enum Balance { STABLE, STUMBLE, FALL, GET_UP }
var balance: Balance = Balance.STABLE
var balance_time := 0.0
var balance_cooldown := 0.0
var fall_side := 1.0
var yaw_velocity := 0.0
var stamina := 100.0
var caution := 0.5
var memory_position := Vector3.ZERO
var memory_time := 0.0
var pack_leader: DinosaurCore
var hunger := 0.0
var meat := 60.0
var _target: Node3D

@onready var perception: Perception = $Perception
@onready var body_shape: CollisionShape3D = $Collision
@onready var model: Node3D = $Model
@onready var leg_left: Node3D = $Model/LegLeft
@onready var leg_right: Node3D = $Model/LegRight
@onready var head_pivot: Node3D = $Model/Head


# --- API base y utilidades compartidas --------------------------------------

## Variant deliberado: una referencia ya liberada no satisface un parámetro
## Node3D tipado y Godot fallaría antes de is_instance_valid.
func _valid(target: Variant) -> bool:
	return is_instance_valid(target) and (target is PlayerController or (target is DinosaurCore and target.data != null)) \
		and target.is_inside_tree() and not target.is_queued_for_deletion() and target.is_targetable()

func shares_pack_with(other: DinosaurCore) -> bool:
	return is_instance_valid(other) and data != null and other.data != null \
		and data.species == other.data.species and not data.pack.is_empty() and data.pack == other.data.pack

## Grupos enumeran candidatos; su tipo real determina si son actores.
## Evita que un nodo mal etiquetado produzca una conversión inválida.
func living_dinosaurs() -> Array[DinosaurCore]:
	var animals: Array[DinosaurCore] = []
	for node in get_tree().get_nodes_in_group("dinosaurs"):
		var animal := node as DinosaurCore
		if _valid(animal):
			animals.append(animal)
	return animals

func is_targetable() -> bool:
	return state != State.DEAD

func get_sight_height() -> float:
	# El rayo receptor debe terminar dentro de la cápsula física, no
	# en la cabeza visual (las mallas de las especies tienen escalas distintas).
	if body_shape != null and body_shape.shape is CapsuleShape3D:
		return maxf(0.3, body_shape.position.y + body_shape.shape.height * 0.5 - 0.2)
	return 1.6

func get_eye_position() -> Vector3:
	var eye_height := 1.7
	if dynamic_ai and data != null:
		eye_height = clampf(1.35 + 0.35 * data.head_scale.y + 0.25 * (data.body_scale.y - 1.0), 1.4, 2.1)
	return global_position + Vector3.UP * eye_height

func can_hunt_species(species_id: StringName) -> bool:
	return data.diet != DinosaurData.Diet.HERBIVORE and data.prey.has(species_id)

func should_defend_against(other: DinosaurCore) -> bool:
	if not data.territorial or data.diet != DinosaurData.Diet.HERBIVORE:
		return false
	if not is_instance_valid(other) or not other.is_targetable():
		return false
	if other.data.diet != DinosaurData.Diet.CARNIVORE:
		return false
	var home_distance := territory_center.distance_to(other.global_position)
	return home_distance <= data.territory_radius or _distance_to(other.global_position) <= data.defense_range

func _distance_to(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()

func _facing(point: Vector3) -> float:
	var to := point - global_position
	return absf(angle_difference(rotation.y, atan2(-to.x, -to.z)))

func _change(next: State) -> void:
	if next == state or state == State.DEAD:
		return
	var previous := state
	state = next
	_state_time = 0.0
	_has_destination = false
	_path.clear()
	_windup = -1.0
	_detour_time = 0.0
	_stuck_time = 0.0
	_rest_time = 3.0 if next == State.INVESTIGATE else rng.randf_range(1.0, 2.5)
	state_changed.emit(previous, next)
	if next in [State.ATTACK, State.STALK] and not data.pack.is_empty() and _valid(_target) \
			and (not dynamic_ai or (perception.sees_target and ai_cooperation >= 0.3 and not bool(call("_ai_is_defensive")))):
		for other: DinosaurCore in living_dinosaurs():
			if other != self and shares_pack_with(other) \
					and _distance_to(other.global_position) < data.call_range:
				other.pack_alert(_target, perception.last_seen)


## Aviso de un compañero de manada.


# API estable entre capas: conserva los métodos llamados por escenas, armas y pruebas.
func apply_damage(amount: float, point: Vector3, direction: Vector3,
		attacker: Node3D = null, classify_leg: bool = true) -> void:
	call("_apply_damage_impl", amount, point, direction, attacker, classify_leg)

## Contrato opcional para emisores de daño con origen conocido.
func apply_damage_from(amount: float, point: Vector3, direction: Vector3, attacker: Node3D) -> void:
	apply_damage(amount, point, direction, attacker)

func request_stumble(severity: float = 0.7, side: float = 1.0) -> bool:
	return bool(call("_request_stumble_impl", severity, side))

func pack_alert(target: Node3D, point: Vector3) -> void:
	call("_pack_alert_impl", target, point)

func hear_noise(point: Vector3, radius: float) -> void:
	call("_hear_noise_impl", point, radius)

func hear_weapon_noise(point: Vector3, radius: float) -> void:
	call("_hear_weapon_noise_impl", point, radius)

func eat(amount: float) -> float:
	return float(call("_eat_impl", amount))

func injury_speed_factor() -> float:
	var worst := maxf(leg_injury.x, leg_injury.y)
	var both := minf(leg_injury.x, leg_injury.y)
	return clampf(1.0 - worst * 0.46 - both * 0.20, 0.34, 1.0)

func _pack_is_separated(limit: float) -> bool:
	return advanced_ecology and _valid(pack_leader) and shares_pack_with(pack_leader) \
			and pack_leader != self and _distance_to(pack_leader.global_position) > limit
