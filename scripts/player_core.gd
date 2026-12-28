extends CharacterBody3D
class_name PlayerCore

## Controlador FPS de Jurassic Survival - Fase 2.
## El origen del Player se mantiene a nivel de los pies para poder agacharse
## modificando la altura de la cápsula sin desplazar el cuerpo hacia el suelo.

@export_category("Movimiento")
@export_range(0.5, 10.0, 0.1) var walk_speed: float = 4.0
@export_range(0.5, 15.0, 0.1) var sprint_speed: float = 6.2
@export_range(0.5, 8.0, 0.1) var crouch_speed: float = 2.0
@export_range(1.0, 30.0, 0.5) var ground_acceleration: float = 13.0
@export_range(1.0, 30.0, 0.5) var ground_deceleration: float = 16.0
@export_range(0.1, 15.0, 0.1) var air_control: float = 3.0
@export_range(1.0, 40.0, 0.5) var gravity: float = 18.0
@export_range(0.5, 5.0, 0.1) var jump_height: float = 1.15

@export_category("Natación")
@export_range(0.5, 5.0, 0.05) var swim_speed: float = 2.45
@export_range(0.5, 6.0, 0.05) var swim_sprint_speed: float = 3.45
@export_range(1.0, 12.0, 0.1) var swim_acceleration: float = 5.0
@export_range(0.5, 12.0, 0.1) var swim_buoyancy: float = 4.8
@export_range(0.2, 8.0, 0.1) var swim_drag: float = 2.1
@export_range(0.5, 5.0, 0.1) var swim_vertical_speed: float = 2.4
@export_range(0.8, 2.5, 0.05) var swim_submerge_depth: float = 1.65
@export_range(0.2, 2.5, 0.05) var max_dive_depth: float = 1.25

@export_category("Agacharse")
@export_range(0.8, 2.5, 0.05) var standing_height: float = 1.8
@export_range(0.8, 1.4, 0.05) var crouching_height: float = 1.12
@export_range(1.0, 15.0, 0.5) var crouch_transition_speed: float = 9.0

@export_category("Cámara")
@export_range(0.0005, 0.01, 0.0001) var mouse_sensitivity: float = 0.002
@export_range(60.0, 89.0, 1.0) var vertical_limit_degrees: float = 85.0
@export_range(1.0, 25.0, 0.5) var camera_smoothing: float = 12.0
@export_range(0.0, 0.08, 0.005) var walk_bob_amount: float = 0.025
@export_range(0.0, 0.12, 0.005) var sprint_bob_amount: float = 0.045
@export_range(0.0, 0.08, 0.005) var crouch_bob_amount: float = 0.012
@export_range(0.0, 12.0, 0.5) var walk_bob_frequency: float = 7.0
@export_range(0.0, 18.0, 0.5) var sprint_bob_frequency: float = 10.0
@export_range(65.0, 100.0, 1.0) var sprint_fov: float = 84.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var body_collision: CollisionShape3D = $CollisionShape3D

const MAX_HEALTH := 100.0

var health: float = MAX_HEALTH
var respawn_protection: float = 0.0
var scent: Array[Dictionary] = []
var can_move: bool = true
var terrain_speed_factor := 1.0
var is_swimming: bool = false
var water_surface_y: float = 0.0
var water_bottom_y: float = -2.0
var mouse_captured: bool = true
var is_crouching: bool = false



@export_category("Supervivencia Fase 10.1")
@export var survival_enabled: bool = false
@export var survival_settings: SurvivalSettings = preload("res://resources/survival/default.tres")
var vitals := SurvivalVitals.new()
var survival_exerting: bool = false
