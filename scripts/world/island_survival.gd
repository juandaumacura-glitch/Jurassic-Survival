extends "res://scripts/world/island.gd"
class_name SurvivalIsland

const WATER_ITEM := preload("res://scenes/items/water.tscn")
const BREAD_ITEM := preload("res://scenes/items/bread.tscn")
const TUNA_ITEM := preload("res://scenes/items/tuna.tscn")
const BANDAGE_ITEM := preload("res://scenes/items/bandage.tscn")

func _ready() -> void:
	super._ready()
	if is_instance_valid(player):
		player.survival_enabled = true
	print("Fase 10.2.2: supervivencia e IA ecológica activas." if dynamic_ecosystem else "Fase 10.1: supervivencia activa en Isla Bruma.")

func _build_camp() -> void:
	super._build_camp()
	# Tercera mesa pequeña, fuera de las dos mesas de equipo.
	var center := terrain.ground_point(IslandTerrain.CAMP + Vector2(0.0, -4.0))
	_box("SurvivalSupplies", center + Vector3.UP * 0.43, Vector3(2.2, 0.86, 0.85), Color(0.35, 0.29, 0.21))
	_spawn_prop(WATER_ITEM, center + Vector3(-0.75, 1.09, 0), 0, "WaterCamp")
	_spawn_prop(BREAD_ITEM, center + Vector3(-0.24, 1.0, 0), 0, "BreadCamp")
	_spawn_prop(TUNA_ITEM, center + Vector3(0.27, 0.98, 0), 0, "TunaCamp")
	_spawn_prop(BANDAGE_ITEM, center + Vector3(0.75, 1.0, 0), 0, "BandageCamp")
	_sign(IslandTerrain.CAMP + Vector2(-1.3, -6.0), "SUMINISTROS", "E agarrar · Clic usar · H pulso")

	# Suministros finitos, cerca de los lugares de exploración.
	var forest := IslandTerrain.FOREST + Vector2(1.5, 1.5)
	var lagoon := Vector2(34, 12) + Vector2(2.0, 1.0)
	var north := IslandTerrain.NORTH + Vector2(-2.0, 2.0)
	_supply_site(forest, "Forest", WATER_ITEM, BREAD_ITEM)
	_supply_site(lagoon, "Lagoon", TUNA_ITEM, BANDAGE_ITEM)
	_supply_site(north, "North", WATER_ITEM, TUNA_ITEM)

func _supply_site(point: Vector2, suffix: String, first: PackedScene, second: PackedScene) -> void:
	var location := terrain.ground_point(point)
	_box("Crate" + suffix, location + Vector3.UP * 0.30, Vector3(1.25, 0.6, 0.75), Color(0.38, 0.30, 0.19))
	_spawn_prop(first, location + Vector3(-0.3, 0.84, 0), 0, "SupplyA" + suffix)
	_spawn_prop(second, location + Vector3(0.3, 0.84, 0), 0, "SupplyB" + suffix)
