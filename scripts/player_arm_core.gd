extends Node3D
class_name PlayerArmCore

## Brazo procedural e interacción física inicial inspirada en Trespasser.
## Los objetos conservan su RigidBody3D, sus colisiones y su simulación física.

@export_category("Alcance")
@export_range(0.5, 5.0, 0.05) var hold_distance: float = 1.35
@export_range(0.5, 5.0, 0.05) var max_grab_distance: float = 2.5
@export_range(0.1, 1.5, 0.05) var max_reach: float = 1.15
@export_range(0.5, 100.0, 0.5) var max_grab_mass: float = 35.0

@export_category("Sujeción física")
## Rigidez del agarre (rad/s). El resorte se escala con la masa del objeto.
@export_range(2.0, 20.0, 0.5) var hold_frequency: float = 10.0
## Fuerza máxima del brazo, sin contar la que sostiene el peso.
@export_range(10.0, 2000.0, 10.0) var max_hold_force: float = 600.0
@export_range(1.0, 30.0, 0.5) var angular_damping: float = 4.0
## El agarre se rompe si el objeto queda más lejos que esto...
@export_range(0.3, 3.0, 0.05) var break_distance: float = 1.2
## ...durante este tiempo (segundos).
@export_range(0.05, 2.0, 0.05) var break_time: float = 0.5
@export_range(1.0, 30.0, 0.5) var throw_impulse: float = 8.0
@export_range(0.0, 10.0, 0.5) var throw_up_impulse: float = 2.0

@export_category("Brazo")
@export_range(0.0, 20.0, 0.5) var arm_smoothing: float = 12.0
@export var arm_color := Color(0.25, 0.31, 0.22, 1.0)
@export var hand_color := Color(0.48, 0.42, 0.32, 1.0)

@onready var camera: Camera3D = get_parent() as Camera3D
@onready var interaction_ray: RayCast3D = camera.get_node("InteractionRay") as RayCast3D

var held_body: RigidBody3D = null
var back_weapon: Weapon
var back_mount: Node3D
var inspection_camera: Camera3D
var inspection_body: Node3D
var inspection_active := false
const EQUIP_SOUND := preload("res://audio/sfx/equip.wav")
var forearm: MeshInstance3D
var hand: MeshInstance3D
var arm_material: StandardMaterial3D
var hand_material: StandardMaterial3D

