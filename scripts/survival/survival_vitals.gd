extends RefCounted
class_name SurvivalVitals

## Estado por jugador. La vida general sigue siendo PlayerCore.health.
var settings: SurvivalSettings
var nutrition := 100.0
var hydration := 100.0
var energy := 100.0
var stamina := 100.0
var left_leg := 0.0
var right_leg := 0.0
var arm_injury := 0.0
var sprint_locked := false
var recovery_delay := 0.0
var severe_bleeding := false

func reset() -> void:
	nutrition = 100.0
	hydration = 100.0
	energy = 100.0
	stamina = 100.0
	left_leg = 0.0
	right_leg = 0.0
	arm_injury = 0.0
	sprint_locked = false
	recovery_delay = 0.0
	severe_bleeding = false

func record_injury(zone: StringName, amount: float) -> void:
	var severity := clampf(amount / 65.0, 0.0, 1.0)
	match zone:
		&"left_leg":
			left_leg = clampf(left_leg + severity, 0.0, 1.0)
		&"right_leg":
			right_leg = clampf(right_leg + severity, 0.0, 1.0)
		&"arm":
			arm_injury = clampf(arm_injury + severity, 0.0, 1.0)
	recovery_delay = settings.quiet_recovery_delay

## La vida general y las heridas deben ser coherentes: curación parcial
## reduce el daño localizado; con vida completa no queda cojera ni debilidad.
func recover_from_health(previous: float, current: float, maximum: float) -> void:
	if current >= maximum:
		left_leg = 0.0
		right_leg = 0.0
		arm_injury = 0.0
	elif current > previous and previous < maximum:
		var remaining := clampf((maximum - current) / (maximum - previous), 0.0, 1.0)
		left_leg *= remaining
		right_leg *= remaining
		arm_injury *= remaining

func can_sprint() -> bool:
	return not sprint_locked and stamina > 0.0 and energy > 10.0

func pay_jump() -> bool:
	if stamina < settings.jump_cost:
		return false
	stamina = maxf(0.0, stamina - settings.jump_cost)
	if stamina <= 0.0:
		sprint_locked = true
	return true

func speed_factor() -> float:
	var injury := maxf(left_leg, right_leg) * 0.38 + minf(left_leg, right_leg) * 0.20
	var fatigue := 0.15 * (1.0 - clampf(energy / 35.0, 0.0, 1.0))
	return clampf(1.0 - injury - fatigue, 0.42, 1.0)

func advance(delta: float, moving: bool, exerting: bool, swimming: bool, bleeding: bool) -> float:
	# Devuelve cambio de vida. La coordenada, muerte y respawn siguen en PlayerSurvival.
	var effort := 1.8 if exerting else 1.0
	nutrition = clampf(nutrition - settings.hunger_per_second * delta * effort, 0.0, 100.0)
	hydration = clampf(hydration - settings.thirst_per_second * delta * effort, 0.0, 100.0)
	var resting := not moving and not swimming and not bleeding
	var needs_ok := nutrition >= 20.0 and hydration >= 20.0
	energy = clampf(energy - settings.energy_per_second * delta * effort, 0.0, 100.0)
	if resting and needs_ok:
		energy = minf(100.0, energy + settings.rest_energy_recovery * delta)
	if exerting and moving:
		var rate := settings.swim_sprint_drain if swimming else settings.sprint_drain
		stamina = maxf(0.0, stamina - rate * delta)
	else:
		var rate := settings.stamina_walk_recovery if moving or swimming else settings.stamina_recovery
		var support := clampf(minf(nutrition, hydration) / 50.0, 0.25, 1.0)
		stamina = minf(100.0, stamina + rate * support * delta)
	if stamina <= 0.0:
		sprint_locked = true
	elif stamina >= settings.recovery_threshold:
		sprint_locked = false
	recovery_delay = maxf(0.0, recovery_delay - delta)
	var change := 0.0
	if bleeding:
		change -= (settings.bleed_severe if severe_bleeding else settings.bleed_light) * delta
	if nutrition <= 0.0 or hydration <= 0.0:
		change -= settings.deprivation_damage * delta
	if resting and needs_ok and recovery_delay <= 0.0:
		change += settings.natural_heal * delta
		left_leg = move_toward(left_leg, 0.0, settings.injury_recovery * delta)
		right_leg = move_toward(right_leg, 0.0, settings.injury_recovery * delta)
		arm_injury = move_toward(arm_injury, 0.0, settings.injury_recovery * delta)
	return change
