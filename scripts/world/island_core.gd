extends Node3D
class_name IslandCore

@export var dynamic_ecosystem := false
@export var island_seed := 83017
@export_range(0.45,1.0,0.05) var vegetation_density := 1.0
const PLAYER := preload("res://scenes/player.tscn")
const DINO := preload("res://scenes/creatures/dinosaur.tscn")
const RAPTOR := preload("res://resources/dinosaurs/raptor.tres")
const DILO := preload("res://resources/dinosaurs/dilophosaurus.tres")
const TREX := preload("res://resources/dinosaurs/tyrannosaurus.tres")
const TRIKE := preload("res://resources/dinosaurs/triceratops.tres")
const STEGO := preload("res://resources/dinosaurs/stegosaurus.tres")
const PARA := preload("res://resources/dinosaurs/parasaurolophus.tres")
const ALLO := preload("res://resources/dinosaurs/allosaurus.tres")
const GALLI := preload("res://resources/dinosaurs/gallimimus.tres")
const ANKY := preload("res://resources/dinosaurs/ankylosaurus.tres")
const LAB := preload("res://scripts/world/phase7_lab.gd")
var terrain: IslandTerrain
var foliage: IslandFoliage
var region: NavigationRegion3D
var player: PlayerController
var lab: Node3D
var map_ui: IslandMap
var zone_label: Label
var underwater_overlay: ColorRect
var sky_material: ProceduralSkyMaterial
var latest_dry := Vector3.ZERO
var sky_update := 0.0
var visited: Dictionary = {}
var landmarks: Array[Dictionary] = [
	{"name":"Campamento","point":IslandTerrain.CAMP},
	{"name":"Bosque","point":IslandTerrain.FOREST},
	{"name":"Laguna","point":Vector2(34,12)},
	{"name":"Mirador","point":IslandTerrain.LOOKOUT},
	{"name":"Cabo norte","point":IslandTerrain.NORTH}
]
var spawns: Array[Dictionary] = [
	{"name":"RaptorBruma1", "point":Vector2(-23,28), "data":RAPTOR},
	{"name":"RaptorBruma2", "point":Vector2(-28,17), "data":RAPTOR},
	{"name":"RaptorZonaNorte", "point":Vector2(3,-48), "data":RAPTOR, "pack_override": &""},
	{"name":"DilophosaurusBosque1", "point":Vector2(-49,8), "data":DILO},
	{"name":"DilophosaurusBosque2", "point":Vector2(-42,-2), "data":DILO},
	{"name":"TyrannosaurusCentro", "point":Vector2(34,-34), "data":TREX},
	{"name":"TriceratopsPradera1", "point":Vector2(17,35), "data":TRIKE},
	{"name":"TriceratopsPradera2", "point":Vector2(27,44), "data":TRIKE},
	{"name":"StegosaurusRisco1", "point":Vector2(-51,-31), "data":STEGO},
	{"name":"StegosaurusRisco2", "point":Vector2(-40,-42), "data":STEGO},
	{"name":"ParasaurolophusLaguna1", "point":Vector2(10,-28), "data":PARA},
	{"name":"ParasaurolophusLaguna2", "point":Vector2(17,-38), "data":PARA},
	{"name":"AllosaurusNorte1", "point":Vector2(-2,-61), "data":ALLO},
	{"name":"AllosaurusNorte2", "point":Vector2(-11,-66), "data":ALLO},
	{"name":"GallimimusNorte1", "point":Vector2(12,-54), "data":GALLI},
	{"name":"GallimimusNorte2", "point":Vector2(19,-52), "data":GALLI},
	{"name":"AnkylosaurusPradera1", "point":Vector2(51,37), "data":ANKY},
	{"name":"AnkylosaurusPradera2", "point":Vector2(58,34), "data":ANKY}
]
