extends Resource
class_name SurvivalSettings

## Equilibrio del juego; las escalas no modelan necesidades médicas reales.
@export var hunger_per_second: float = 0.035
@export var thirst_per_second: float = 0.055
@export var energy_per_second: float = 0.025
@export var sprint_drain: float = 12.0
@export var swim_sprint_drain: float = 15.0
@export var jump_cost: float = 6.0
@export var stamina_recovery: float = 11.0
@export var stamina_walk_recovery: float = 5.0
@export var recovery_threshold: float = 25.0
@export var bleed_light: float = 0.15
@export var bleed_severe: float = 0.60
@export var bleed_duration: float = 15.0
@export var quiet_recovery_delay: float = 8.0
@export var natural_heal: float = 0.05
@export var injury_recovery: float = 0.003
@export var rest_energy_recovery: float = 0.12
@export var deprivation_damage: float = 0.15
@export var fall_threshold: float = 11.5
