extends DynamicAILab

## El actor de prueba se reconstruye con la ficha antes de _ready, sin tocar la isla.
var profile_override: DinosaurData
var active_profile: DinosaurData

func run_profile(profile: DinosaurData) -> bool:
	if not JurassicDevProfiles.validate(profile).is_empty() or not is_instance_valid(player):
		return false
	active_profile = profile.duplicate(true) as DinosaurData
	_set_scenario(1)
	return true

func _set_scenario(number: int) -> void:
	profile_override = active_profile
	super._set_scenario(number)
	profile_override = null
	if active_profile != null and number == 1:
		hunter.data.hunts_player = active_profile.hunts_player

func _animal(node_name: String, profile: DinosaurData, pos: Vector3) -> Dinosaur:
	return super._animal(node_name, profile_override if node_name == "Cazador" and profile_override != null else profile, pos)

func reset_profile() -> void:
	active_profile = null
	_set_scenario(1)
