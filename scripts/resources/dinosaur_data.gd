extends Resource
class_name DinosaurData

## Identidad ecológica y estilo de combate de cada especie.
enum Diet { CARNIVORE, HERBIVORE, OMNIVORE }
enum AttackStyle { BITE, CHARGE, TAIL_SWING }

## Ficha de especie. Para crear un dinosaurio nuevo: duplica un .tres,
## cambia los valores y asígnalo al campo "Data" de un dinosaurio.

@export var species: StringName = &"generico"
@export var color := Color(0.45, 0.32, 0.16)
@export var diet: Diet = Diet.CARNIVORE
@export var attack_style: AttackStyle = AttackStyle.BITE
@export var territorial: bool = false
@export_range(0.0, 80.0, 0.5) var territory_radius: float = 0.0
@export_range(0.0, 40.0, 0.5) var defense_range: float = 14.0
@export var quadruped: bool = false
@export var body_scale := Vector3.ONE
@export var head_scale := Vector3.ONE
@export var tail_scale := Vector3.ONE
@export var leg_scale := Vector3.ONE
@export var crest_style: StringName = &"none"

@export_category("Cuerpo")
@export var max_health: float = 120.0
@export var flee_health: float = 45.0
@export var walk_speed: float = 1.8
@export var run_speed: float = 5.2
@export var turn_speed: float = 4.0
@export var bite_damage: float = 20.0
@export_range(0.8, 5.0, 0.1) var bite_range: float = 2.1
@export_range(0.1, 2.0, 0.05) var bite_windup: float = 0.45
@export_range(0.2, 4.0, 0.1) var bite_cooldown: float = 1.4
@export var heal_rate: float = 4.0

@export_category("Sentidos")
@export var sight_range: float = 16.0
@export var half_fov_degrees: float = 65.0
## 0 = no sigue rastros de sangre.
@export var smell_range: float = 0.0

@export_category("Conducta")
@export var hunts_player: bool = true
## Huye en vez de pelear.
@export var timid: bool = false
@export var flee_distance: float = 11.0
@export var stalks: bool = false
@export var pounce_distance: float = 6.0
## Los de la misma manada se avisan. Vacío = solitario.
@export var pack: StringName = &""
@export var call_range: float = 25.0

@export_category("IA dinámica 10.2")
@export_range(0.0, 1.0, 0.05) var boldness: float = 0.55
@export_range(0.0, 1.0, 0.05) var curiosity: float = 0.6
@export_range(0.0, 1.0, 0.05) var persistence: float = 0.55
@export_range(0.0, 1.0, 0.05) var cooperation: float = 0.7
@export_range(0.1, 2.0, 0.05) var decision_interval: float = 0.4
@export_range(0.5, 8.0, 0.5) var lost_sight_grace: float = 2.0
@export_range(3.0, 60.0, 1.0) var search_duration: float = 16.0
@export_range(5.0, 80.0, 1.0) var pursuit_budget: float = 28.0
@export_range(5.0, 50.0, 1.0) var hunt_leash: float = 32.0
@export_range(0.0, 40.0, 1.0) var switch_margin: float = 12.0
@export_range(0.0, 50.0, 1.0) var retreat_stamina: float = 18.0

@export_category("Defensa natural 10.2.1")
## Distancias (m): advertir, escalar a ataque y liberar con margen.
@export_range(2.0, 15.0, 0.25) var defense_notice_range: float = 5.5
@export_range(1.0, 10.0, 0.25) var defense_attack_range: float = 3.5
@export_range(3.0, 20.0, 0.25) var defense_release_range: float = 8.0
@export_range(1.0, 15.0, 0.5) var defense_leash: float = 6.0
@export_range(2.0, 20.0, 0.5) var defense_budget: float = 9.0
@export_range(0.2, 3.0, 0.1) var defense_warning: float = 0.8

@export_category("Hambre")
@export var eats_meat: bool = true
## Permitir carroña de otras especies carnívoras; no habilita su caza.
@export var scavenge_carnivores: bool = false
## Puntos por segundo (de 0 a 100).
@export var hunger_rate: float = 0.0
@export var hungry_at: float = 60.0
## Especies que caza cuando tiene hambre.
@export var prey: Array[StringName] = []
@export_range(0.0, 20.0, 0.1) var graze_rate: float = 0.0
@export_range(1.0, 40.0, 0.5) var player_hunt_range: float = 18.0


func apply_to(dino: Node) -> void:
	# Node evita una dependencia circular entre el recurso DinosaurData y la
	# clase final Dinosaur, que hereda de DinosaurCore.
	if not is_instance_valid(dino):
		push_error("DinosaurData.apply_to recibió una instancia inválida.")
		return

	for property in ["max_health", "flee_health", "walk_speed", "run_speed",
			"turn_speed", "bite_damage", "bite_range", "bite_windup", "bite_cooldown"]:
		dino.set(property, get(property))

	var perception_node := dino.get_node_or_null("Perception")
	if perception_node != null:
		perception_node.set("sight_range", sight_range)
		perception_node.set("crouch_sight_range", sight_range * 0.55)
		perception_node.set("half_fov_degrees", half_fov_degrees)
	else:
		push_warning("DinosaurData: la instancia no contiene un nodo Perception.")

	var model_node := dino.get_node_or_null("Model") as Node3D
	if model_node == null:
		push_warning("DinosaurData: la instancia no contiene un nodo Model.")
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	for mesh: MeshInstance3D in model_node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
