extends "res://scripts/world/island_population.gd"

## Interfaz, zonas y estado en tiempo real.

func _build_ui() -> void:
	var canvas:=CanvasLayer.new()
	canvas.name="IslandHUD"
	add_child(canvas)
	underwater_overlay = ColorRect.new()
	underwater_overlay.name = "UnderwaterTint"
	underwater_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	underwater_overlay.color = Color(0.02, 0.22, 0.34, 0.0)
	underwater_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	underwater_overlay.visible = false
	canvas.add_child(underwater_overlay)
	zone_label=Label.new()
	zone_label.position=Vector2(24,110)
	zone_label.add_theme_font_size_override("font_size",19)
	zone_label.add_theme_color_override("font_color",Color(0.94,0.96,0.79))
	zone_label.add_theme_color_override("font_outline_color",Color(0.07,0.11,0.08))
	zone_label.add_theme_constant_override("outline_size",5)
	canvas.add_child(zone_label)
	map_ui=IslandMap.new()
	canvas.add_child(map_ui)
	map_ui.setup(self,terrain.map_image(160))

func _physics_process(delta:float) -> void:
	if not is_instance_valid(player):
		return
	_update_water()
	var nearest: String = "Costa y selva"
	var distance:=INF
	var p:=Vector2(player.global_position.x,player.global_position.z)
	for l in landmarks:
		var d:=p.distance_to(l.point)
		if d<11.0:
			visited[l.name]=true
		if d<distance:
			distance=d
			nearest=l.name
	if distance>20.0:
		nearest="Selva interior" if player.global_position.y>2.8 else "Costa de Bruma"
	var swim_hint := "  ·  NADANDO: Espacio sube / Ctrl bucea" if player.is_swimming else ""
	zone_label.text="%s  ·  lugares %d/%d  ·  F2 mapa%s" % [nearest,visited.size(),landmarks.size(),swim_hint]
	var underwater_depth := IslandTerrain.WATER_Y - player.camera.global_position.y
	var tint_alpha := clampf(underwater_depth * 0.28, 0.0, 0.34)
	underwater_overlay.color = Color(0.015, 0.18, 0.29, tint_alpha)
	underwater_overlay.visible = tint_alpha > 0.015
	sky_update-=delta
	if sky_update<=0.0:
		sky_update=1.0
		var daylight:=smoothstep(-0.30,0.36,sin(float(lab.clock)*TAU))
		sky_material.sky_top_color=Color(0.025,0.05,0.13).lerp(Color(0.21,0.43,0.57),daylight)
		sky_material.sky_horizon_color=Color(0.09,0.14,0.23).lerp(Color(0.73,0.81,0.75),daylight)
		get_node("WorldEnvironment").environment.fog_light_color=Color(0.075,0.12,0.18).lerp(Color(0.56,0.65,0.61),daylight)

func _update_water() -> void:
	var pos := player.global_position
	var ground_y := terrain.height_at(pos.x, pos.z)
	if not player.is_swimming and player.is_on_floor() and ground_y > IslandTerrain.WATER_Y + 0.55:
		latest_dry = pos

	# La laguna y los tramos de costa bajos se convierten en agua nadable.
	# Se usa una pequeña histéresis para evitar alternar al pasar por la orilla.
	var water_margin := 0.18 if player.is_swimming else -0.08
	var water_zone := ground_y < IslandTerrain.WATER_Y + water_margin
	player.set_water_state(water_zone and pos.y < IslandTerrain.WATER_Y + 1.0,
		IslandTerrain.WATER_Y, ground_y)
	player.terrain_speed_factor = 1.0

	# Solo se rescata al jugador si abandona los límites del mapa; la profundidad
	# de la laguna ya no lo teletransporta: ahora puede nadar y bucear.
	if absf(pos.x) > IslandTerrain.HALF_SIZE or absf(pos.z) > IslandTerrain.HALF_SIZE:
		var target := latest_dry + Vector3.UP * 0.10
		var shift := target - pos
		var arm := player.camera.get_node("ArmRig") as PlayerArmInteraction
		if arm.has_held_body():
			arm.held_body.global_position += shift
			arm.held_body.linear_velocity = Vector3.ZERO
		player.global_position = target
		player.velocity = Vector3.ZERO
		player.set_water_state(false, IslandTerrain.WATER_Y, ground_y)

