extends SceneTree

var failures := 0
var island: IslandWorld
func _initialize() -> void:
	call_deferred("_run")
func check(ok:bool,message:String) -> void:
	print(("OK    " if ok else "FALLO ")+message)
	if not ok:
		failures+=1
func frames(n:int) -> void:
	for i in n:
		await physics_frame

func _run() -> void:
	island=(load("res://tests/fixtures/island_base.tscn") as PackedScene).instantiate() as IslandWorld
	root.add_child(island)
	await frames(30)
	var terrain:=island.terrain
	var player:=island.player
	var ground_height:=terrain.height_at(IslandTerrain.CAMP.x,IslandTerrain.CAMP.y)
	check(terrain.ground_mesh!=null and terrain.land_faces.size()>1000,"malla de terreno y geometría terrestre generadas")
	check(player.is_on_floor() and absf(player.global_position.y-ground_height)<0.15,"jugador aparece sobre la colisión correcta")
	var sample:=Vector2(-40,-27)
	var p:=terrain.ground_point(sample)
	var hit:=island.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*8,p-Vector3.UP*8,1))
	check(not hit.is_empty() and hit.collider==terrain.terrain_body and absf(hit.position.y-p.y)<0.18,"colisión reproduce la pendiente")
	check(terrain.height_at(IslandTerrain.LOOKOUT.x,IslandTerrain.LOOKOUT.y)>10.0 and terrain.height_at(IslandTerrain.LAGOON.x,IslandTerrain.LAGOON.y)<-1.5,"relieve diferenciado: mirador y cuenca de laguna")
	var polys:=island.region.navigation_mesh.get_polygon_count()
	check(polys>100,"malla de navegación con %d polígonos"%polys)
	var map:=island.get_world_3d().navigation_map
	var start:=terrain.ground_point(IslandTerrain.CAMP)
	for l in island.landmarks:
		var end:=terrain.ground_point(l.point)
		var nearest_landmark:=NavigationServer3D.map_get_closest_point(map,end)
		var path:=NavigationServer3D.map_get_path(map,start,end,true)
		var safe:=true
		for point in path:
			safe=safe and point.y>0.05
		check(nearest_landmark.distance_to(end)<3.0 and path.size()>0 and safe,"ruta transitable hasta "+l.name)
	# Árbol en terreno despejado: la navegación debe dejar separación de su tronco.
	var obstacle:Dictionary=island.foliage.obstacles[0]
	var nearest:=NavigationServer3D.map_get_closest_point(map,obstacle.position)
	var d:=Vector2(nearest.x-obstacle.position.x,nearest.z-obstacle.position.z).length()
	check(d>float(obstacle.radius)*0.75,"la navegación excluye un tronco (despeje %.2f m)"%d)
	check(island.foliage.counts.trees>100 and island.foliage.counts.bushes>100 and island.foliage.counts.ferns>100,"vegetación tropical y arbustos distribuidos")
	check(island.foliage.counts.instances>2000 and island.foliage.counts.batches<island.foliage.counts.instances/5,"instancias agrupadas en lotes espaciales")
	var cover:=island.foliage.cover_points[0]
	var space:=island.get_world_3d().direct_space_state
	check(Perception.line_has_foliage(space,cover+Vector3.LEFT*2,cover+Vector3.RIGHT*2),"el rayo de percepción reconoce un arbusto real")
	check(not Perception.line_has_foliage(space,start+Vector3.UP,start+Vector3.UP+Vector3.FORWARD*2),"el claro no bloquea la vista por follaje")
	# Uso de la percepción completa: se inserta una zona de cobertura temporal
	# entre un observador y el jugador, en terreno plano sin otros obstáculos.
	var dino:=island.get_node("RaptorBruma1") as Dinosaur
	dino.set_physics_process(false)
	dino.global_position=start+Vector3(0,0.12,5.5)
	dino.rotation.y=0.0
	player.global_position=start+Vector3(0,0.10,1)
	await frames(4)
	var eye:=dino.global_position+Vector3.UP*1.7
	check(dino.perception.can_see(dino,eye,player),"carnívoro reconoce al jugador en claro")
	var cover_area:=Area3D.new()
	cover_area.collision_layer=4
	cover_area.collision_mask=0
	cover_area.monitoring=false
	cover_area.add_to_group("foliage_cover")
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(2.2,2.5,1.2)
	col.shape=shape
	cover_area.add_child(col)
	cover_area.position=start+Vector3(0,1.15,3.0)
	island.add_child(cover_area)
	await frames(3)
	check(not dino.perception.can_see(dino,eye,player),"la cobertura interrumpe la visión completa")
	cover_area.queue_free()
	await frames(3)
	check(dino.perception.can_see(dino,eye,player),"la visión regresa al retirar cobertura")
	dino.global_position=terrain.ground_point(Vector2(-23,28),0.1)
	dino.set_physics_process(true)
	player.global_position=start+Vector3.UP*0.1
	await frames(5)
	var before:=player.global_position
	Input.action_press("move_forward")
	await frames(60)
	Input.action_release("move_forward")
	check(player.is_on_floor() and player.global_position.distance_to(before)>2.0,"marcha del jugador sobre terreno natural")
	# El lago y las zonas de costa bajas permiten nadar en lugar de teletransportar.
	player.global_position=Vector3(IslandTerrain.LAGOON.x,-0.4,IslandTerrain.LAGOON.y)
	player.velocity=Vector3.ZERO
	island._update_water()
	check(player.is_swimming and player.terrain_speed_factor==1.0,"entrar en el lago activa natación")
	player.global_position=Vector3(IslandTerrain.LAGOON.x,-2.1,IslandTerrain.LAGOON.y)
	island._update_water()
	check(player.is_swimming and player.global_position.y < 0.0,"el agua profunda ya no teletransporta al jugador")
	var f2:=InputEventKey.new()
	f2.keycode=KEY_F2
	f2.pressed=true
	Input.parse_input_event(f2)
	await frames(3)
	check(island.map_ui.visible and island.map_ui.overview!=null,"F2 abre mapa de altura real")
	f2.pressed=false
	Input.parse_input_event(f2)
	var f9:=InputEventKey.new()
	f9.keycode=KEY_F9
	f9.pressed=true
	var old_clock:float=island.lab.clock
	Input.parse_input_event(f9)
	await frames(3)
	check(absf(float(island.lab.clock)-old_clock)>0.4,"F9 alterna ciclo ambiental")
	f9.pressed=false
	Input.parse_input_event(f9)
	check(island.has_node("PulseCompact") and island.has_node("ImpactProjector") and island.has_node("RescueBar") and island.has_node("Rifle") and island.has_node("Club"),"cinco opciones de equipo conservadas en campamento")
	check(get_nodes_in_group("dinosaurs").size()==18,"dieciocho dinosaurios de nueve especies pueblan la isla")
	var species_seen: Dictionary = {}
	for animal: Dinosaur in get_nodes_in_group("dinosaurs"):
		species_seen[animal.data.species] = true
	check(species_seen.size() >= 9,"hay nueve especies carnívoras y herbívoras distintas")
	var good:=true
	for i in 1800:
		await physics_frame
		for animal in get_nodes_in_group("dinosaurs"):
			good=good and animal.global_position.is_finite() and animal.global_position.y>-1.6
	check(good,"30 segundos simulados de ecosistema sin posiciones inválidas ni caída al mar")
	var default_instances:int=island.foliage.counts.instances
	var sample_height:float=terrain.height_at(-20,17)
	await process_frame
	island.free()
	island=(load("res://tests/fixtures/island_base.tscn") as PackedScene).instantiate() as IslandWorld
	island.vegetation_density=0.55
	root.add_child(island)
	await frames(15)
	check(island.foliage.counts.instances<int(default_instances*0.80),"ajuste de densidad reduce instancias (%d -> %d)" % [default_instances,island.foliage.counts.instances])
	check(is_equal_approx(island.terrain.height_at(-20,17),sample_height),"semilla conserva terreno aunque cambie densidad")
	check(island.player.is_on_floor() and island.region.navigation_mesh.get_polygon_count()>100,"modo de menor densidad mantiene física y navegación")
	print("Fallos: ",failures)
	quit(1 if failures else 0)
