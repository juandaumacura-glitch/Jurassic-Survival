extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("OK    " if ok else "FALLO ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for _i in count:
		await process_frame

func _run() -> void:
	for id: String in JurassicDevProfiles.SPECIES:
		check(JurassicDevProfiles.validate(JurassicDevProfiles.original(id)).is_empty(), "Ficha válida: " + id)
	var original := JurassicDevProfiles.original("raptor")
	var draft := JurassicDevProfiles.original("raptor")
	draft.boldness = 0.1
	draft.prey.clear()
	check(original.boldness != draft.boldness and not original.prey.is_empty(), "Ficha y presas sin modificar original")
	draft.defense_attack_range = 10
	check(not JurassicDevProfiles.validate(draft).is_empty(), "Rechaza distancias defensivas incoherentes")
	draft = JurassicDevProfiles.original("triceratops")
	var original_boldness := draft.boldness
	draft.hunts_player = false
	draft.boldness = 0.1
	var location := JurassicDevProfiles.save_draft(draft, "user://jurassic_dev/test_drafts")
	check(not location.is_empty() and FileAccess.file_exists(location), "Exporta borrador aislado")
	if not location.is_empty():
		var saved := load(location) as DinosaurData
		check(saved != null and is_equal_approx(saved.boldness, draft.boldness), "Borrador recuperable")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(location))
	check(JurassicDevProfiles.save_draft(draft, "res://") == "", "Rechaza escritura en res://")
	var lab := (load("res://scenes/fase10_dev_lab.tscn") as PackedScene).instantiate() as DynamicAILab
	root.add_child(lab)
	await frames(30)
	var panel := lab.get_node("DeveloperWorkbench") as JurassicDevWorkbench
	check(is_instance_valid(lab.hunter) and panel.can_apply and not panel.is_open, "Laboratorio listo, panel cerrado")
	var arm := lab.player.find_children("*", "Node3D", true, false)
	var previous := lab.player.is_processing_unhandled_input()
	panel.open_panel()
	check(paused and panel.is_open and not lab.player.can_move and not lab.player.is_processing_unhandled_input(), "Abrir pausa y bloquea jugador")
	for node in arm:
		if node is PlayerArmInteraction:
			check(not node.is_processing_unhandled_input(), "Entrada del brazo bloqueada")
	panel._toggle_simulation()
	check(not paused and not lab.player.can_move, "Simulación sin control del jugador")
	panel._toggle_simulation()
	var old_id := lab.hunter.get_instance_id()
	panel._apply_profile(draft)
	check(lab.hunter.get_instance_id() != old_id and lab.hunter.data.species == &"triceratops" and not lab.hunter.data.hunts_player and is_equal_approx(lab.hunter.data.boldness, 0.1), "Reconstruye actor con perfil completo")
	check(is_equal_approx(JurassicDevProfiles.original("triceratops").boldness, original_boldness), "Ficha original intacta")
	check(not panel.telemetry.tracks.has(old_id), "Retira actor reiniciado de telemetría")
	var actor := lab.hunter
	actor._change(Dinosaur.State.INVESTIGATE)
	check(not panel.telemetry.history.is_empty(), "Registra transición")
	actor._has_destination = true
	actor._destination = actor.global_position + Vector3(10, 0, 0)
	actor._windup = -1
	actor.balance = Dinosaur.Balance.STABLE
	for _i in 16:
		panel.telemetry.observe(get_nodes_in_group("dinosaurs"), 0.25, true)
	check(panel.telemetry.tracks[actor.get_instance_id()]["blocked"], "Detecta bloqueo con actor inmóvil y ruta activa")
	actor._has_destination = false
	panel.telemetry.observe(get_nodes_in_group("dinosaurs"), 0.25, true)
	check(not panel.telemetry.tracks[actor.get_instance_id()]["blocked"], "No marca actor sin ruta")
	var counts: Dictionary = panel.telemetry.tracks[actor.get_instance_id()]["counts"]
	check(counts["transitions"] >= 1 and counts["blocks"] == 1, "Cuenta transiciones y bloqueos una sola vez")
	var warnings: int = counts["warnings"]
	actor.ai_reason = "Motivo de prueba"
	actor._change(Dinosaur.State.THREATEN)
	panel.telemetry.observe(get_nodes_in_group("dinosaurs"), 0.25, true)
	check(counts["warnings"] == warnings + 1 and panel.telemetry.history.back().contains("Motivo de prueba"), "Cuenta advertencias y guarda el motivo")
	var health := actor.health
	var healthy: float = DinosaurRiskAssessment.assess(actor, null)["score"]
	actor.health = actor.max_health * 0.2
	var hurt := DinosaurRiskAssessment.assess(actor, null)
	check(hurt["score"] > healthy and hurt["score"] <= 100.0, "Las heridas suben el riesgo dentro de 0-100")
	actor.health = health
	var report := panel.telemetry.inspector(actor)
	check(report.contains("Riesgo") and report.contains("Advertencias") and report.contains("Motivo de prueba"), "El inspector muestra riesgo, contadores y motivos")
	panel.telemetry.clear_history()
	check(panel.telemetry.history.is_empty() and panel.telemetry.tracks[actor.get_instance_id()]["counts"]["transitions"] == 0, "Limpiar reinicia historial y contadores")
	for i in 130:
		panel.telemetry._record(str(i))
		panel.telemetry.observe(get_nodes_in_group("dinosaurs"), 0.25, true)
	check(panel.telemetry.history.size() == 100 and panel.telemetry.samples.size() == 120, "Historial y muestras acotados")
	panel._reset_profile()
	check(lab.hunter.data.species == &"raptor", "Restauración del escenario original")
	panel.close_panel()
	check(not paused and lab.player.can_move and lab.player.is_processing_unhandled_input() == previous, "Cerrar restaura entrada y pausa")
	paused = true
	panel.open_panel()
	panel.close_panel()
	check(paused, "Conserva pausa anterior")
	paused = false
	lab.queue_free()
	await frames(5)
	var island_scene := load("res://scenes/fase10_dev_island.tscn") as PackedScene
	var island := island_scene.instantiate()
	root.add_child(island)
	await frames(30)
	var island_panel := island.get_node("DeveloperWorkbench") as JurassicDevWorkbench
	check(not island_panel.can_apply and island_panel.profile_tab.apply_button.disabled, "La isla no permite aplicar borradores")
	island_panel.open_panel()
	check(island_panel.is_open and paused and not island_panel.telemetry.tracks.is_empty(), "Monitor conectado a la isla")
	island_panel.close_panel()
	island.queue_free()
	await frames(5)
	quit(1 if failures else 0)

