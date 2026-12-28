extends Node3D
## Laboratorio de locomoción. F4/F7/F8 reproducen tropiezo/cojera/caída en el dinosaurio más cercano.
@export var cycle_seconds := 240.0
var clock := 0.30
var sun: DirectionalLight3D
var env: Environment
var hud: Label
var message_time := 0.0

func _ready() -> void:
	sun = get_parent().get_node("Sun")
	var world: WorldEnvironment = get_parent().get_node("WorldEnvironment")
	world.environment = world.environment.duplicate()
	env = world.environment
	var canvas := CanvasLayer.new()
	add_child(canvas)
	hud = Label.new()
	hud.position = Vector2(24, 84)
	hud.add_theme_font_size_override("font_size", 18)
	canvas.add_child(hud)
	_update_cycle(0.0)

func _physics_process(delta: float) -> void:
	_update_cycle(delta)
	if message_time > 0.0:
		message_time -= delta
	else:
		hud.text = "F3: IA · F4: tropiezo · F7: cojera · F8: caída · F9: hora"

func _update_cycle(delta: float) -> void:
	clock = fposmod(clock + delta / maxf(cycle_seconds, 1.0), 1.0)
	var daylight := smoothstep(-0.30, 0.36, sin(clock * TAU))
	sun.rotation.x = -0.30 - daylight * 0.95
	sun.rotation.y = -0.55 + clock * TAU
	sun.light_energy = lerpf(0.18, 1.15, daylight)
	sun.light_color = Color(0.54, 0.66, 1.0).lerp(Color(1.0, 0.92, 0.74), daylight)
	env.background_color = Color(0.025, 0.045, 0.09).lerp(Color(0.28, 0.39, 0.46), daylight)
	env.ambient_light_energy = lerpf(0.36, 0.72, daylight)
	for node in get_tree().get_nodes_in_group("dinosaurs"):
		var dino := node as Dinosaur
		if not is_instance_valid(dino) or dino.is_queued_for_deletion() or not is_instance_valid(dino.perception):
			continue
		dino.perception.visibility_factor = lerpf(0.68, 1.0, daylight)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return
	if event.keycode == KEY_F9:
		clock = fposmod(clock + 0.5, 1.0)
		return
	if event.keycode not in [KEY_F4, KEY_F7, KEY_F8]:
		return
	var player: PlayerController
	for node in get_tree().get_nodes_in_group("player"):
		if node is PlayerController and not node.is_queued_for_deletion():
			player = node
			break
	if player == null:
		return
	var closest: Dinosaur
	var nearest := INF
	for node in get_tree().get_nodes_in_group("dinosaurs"):
		var dino := node as Dinosaur
		if not is_instance_valid(dino) or dino.is_queued_for_deletion():
			continue
		var distance := player.global_position.distance_to(dino.global_position)
		if dino.is_targetable() and distance < nearest:
			closest = dino
			nearest = distance
	if closest != null:
		if event.keycode == KEY_F7:
			# Solo para laboratorio: activa/desactiva cojera sin restar vida.
			var side := 1 if event.shift_pressed else 0
			closest.leg_injury[side] = 0.0 if closest.leg_injury[side] > 0.01 else 0.65
			hud.text = "%s: prueba de pata %s (%d%%)" % [
				closest.name, "derecha" if side == 1 else "izquierda", roundi(closest.leg_injury[side] * 100)]
			message_time = 2.0
			return
		var is_fall: bool = event.keycode == KEY_F8
		var ok := closest.request_stumble(1.2 if is_fall else 0.65)
		hud.text = "%s: %s" % [closest.name, ("caída" if is_fall else "tropiezo") if ok else "recuperándose"]
		message_time = 2.0
