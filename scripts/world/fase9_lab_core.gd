extends Node3D
class_name Fase9LabCore

## Laboratorio compacto para ensayar natación, especies y conducta ecológica.
## La escena de la isla permanece como escena principal del juego.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const DINO_SCENE: PackedScene = preload("res://scenes/creatures/dinosaur.tscn")
const NAVIGATION_SCRIPT: Script = preload("res://scripts/world/navigation.gd")
const PHASE7_LAB_SCRIPT: Script = preload("res://scripts/world/phase7_lab.gd")
const WATER_AREA_SCRIPT: Script = preload("res://scripts/world/lab_water_area.gd")

const RAPTOR: DinosaurData = preload("res://resources/dinosaurs/raptor.tres")
const DILO: DinosaurData = preload("res://resources/dinosaurs/dilophosaurus.tres")
const TREX: DinosaurData = preload("res://resources/dinosaurs/tyrannosaurus.tres")
const TRIKE: DinosaurData = preload("res://resources/dinosaurs/triceratops.tres")
const STEGO: DinosaurData = preload("res://resources/dinosaurs/stegosaurus.tres")
const PARA: DinosaurData = preload("res://resources/dinosaurs/parasaurolophus.tres")
const ALLO: DinosaurData = preload("res://resources/dinosaurs/allosaurus.tres")
const GALLI: DinosaurData = preload("res://resources/dinosaurs/gallimimus.tres")
const ANKY: DinosaurData = preload("res://resources/dinosaurs/ankylosaurus.tres")

const WATER_SURFACE := 0.9
const WATER_BOTTOM := -3.0

var player: PlayerController
var water_area: LabWaterArea
var test_dinosaurs: Array[Dinosaur] = []
var guide_label: Label
