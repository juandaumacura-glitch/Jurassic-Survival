extends Control
class_name IslandMap
## Mapa de orientación, datos de altura reales y posición del personaje.
var island: Node3D
var overview: Texture2D
const MAP_RECT := Rect2(14,42,288,288)

func setup(world: Node3D, image: Image) -> void:
	island=world
	overview=ImageTexture.create_from_image(image)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left=-326
	offset_top=-368
	offset_right=-10
	offset_bottom=-10
	size=Vector2(316,358)
	hide()

func _process(_delta:float) -> void:
	if visible:
		queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F2:
		visible=not visible
		queue_redraw()
		get_viewport().set_input_as_handled()

func _at(p: Vector2) -> Vector2:
	return MAP_RECT.position + (p+Vector2.ONE*IslandTerrain.HALF_SIZE)/(IslandTerrain.HALF_SIZE*2.0)*MAP_RECT.size

func _draw() -> void:
	if overview == null or not is_instance_valid(island):
		return
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO,Vector2(316,358)),Color(0.035,0.07,0.065,0.94))
	draw_rect(Rect2(Vector2.ZERO,Vector2(316,358)),Color(0.58,0.69,0.51),false,1.0)
	draw_string(font,Vector2(14,27),"ISLA BRUMA   ·   F2 cerrar",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(0.92,0.92,0.76))
	draw_texture_rect(overview,MAP_RECT,false)
	for entry in island.landmarks:
		var point := _at(entry.point)
		var color := Color(0.97,0.77,0.36) if island.visited.has(entry.name) else Color(0.85,0.91,0.79)
		draw_circle(point,4.5,color)
		var offset := Vector2(-4,-8) if entry.name=="Mirador" else Vector2(6,4)
		draw_string(font,point+offset,entry.name,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(1,1,0.92))
	if is_instance_valid(island.player):
		var player: PlayerController=island.player
		var p := _at(Vector2(player.global_position.x,player.global_position.z))
		var dir := Vector2(-player.global_basis.z.x,-player.global_basis.z.z).normalized()
		var right := Vector2(-dir.y,dir.x)
		draw_colored_polygon(PackedVector2Array([p+dir*8,p-dir*5+right*4,p-dir*5-right*4]),Color(1,0.48,0.18))
	draw_string(font,Vector2(14,348),"N ↑     • tú     ·     220 m × 220 m",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(0.83,0.89,0.83))
