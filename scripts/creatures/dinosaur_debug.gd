extends "res://scripts/creatures/dinosaur_ai.gd"

## Depuración visual.

var _debug_geometry: MeshInstance3D
var _debug: Label3D
var _debug_mesh: ImmediateMesh

func set_debug(enabled: bool) -> void:
	if enabled and _debug == null:
		_debug = Label3D.new()
		_debug.position = Vector3(0, 2.9, 0)
		_debug.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_debug)
		_debug_geometry = MeshInstance3D.new()
		_debug_geometry.top_level = true
		_debug_geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_debug_geometry)
		_debug_mesh = ImmediateMesh.new()
		_debug_geometry.mesh = _debug_mesh
	elif not enabled and _debug != null:
		_debug.queue_free()
		_debug = null
		if is_instance_valid(_debug_geometry):
			_debug_geometry.queue_free()
			_debug_geometry = null
		_debug_mesh = null

func _update_debug() -> void:
	if _debug != null:
		_debug.text = "%s  %s / %s\nvida %d  hambre %d  energía %d\nobjetivo: %s | líder: %s | pasos: %d" % [
			data.species, State.keys()[state], Balance.keys()[balance], health, hunger, stamina,
			_target.name if _valid(_target) else &"-",
			pack_leader.name if is_instance_valid(pack_leader) else &"-", locomotion.step_count]
		_debug.text += "\nPata I %d%% | D %d%% | alerta %ds" % [roundi(leg_injury.x * 100), roundi(leg_injury.y * 100), ceili(weapon_alert_time)]
		if dynamic_ai:
			_debug.text += "\n%s | prioridad %.0f | visión %s" % [ai_reason, ai_score, "sí" if perception.sees_target else "no"]
			_debug.text += "\nRelación: " + DinosaurRelations.describe(self, _food if state == State.EAT else _target)
			_debug.text += "\nIntención %s | ruta fallos %d | acción %.1fs" % [Utility.Intent.keys()[ai_intent], nav_failures, _state_time]
			if Defense.confirmed_aggressor(self, ai_attacker):
				_debug.text += "\nAgresor: %s | memoria %.1fs | límite %.1fm" % [ai_attacker.name, ai_defense_time, Defense.conflict_range(self, ai_attacker)]
				if _ai_is_defensive():
					_debug.text += " | respuesta %.1fs" % maxf(0.0, maxf(data.defense_budget, ai_response_deadline) - ai_pursuit_time)
			_debug.text += "\n%s | cautela %.2f | persistencia %.2f" % [ai_role, caution, ai_persistence]
		if is_instance_valid(_debug_geometry):
			var lines := _debug_mesh
			lines.clear_surfaces()
			lines.surface_begin(Mesh.PRIMITIVE_LINES)
			var y := Vector3.UP * 0.07
			lines.surface_add_vertex(global_position + y)
			lines.surface_add_vertex(global_position + y - global_basis.z * 3.0)
			if _has_destination:
				var prev := global_position
				for i in range(_path_index, _path.size()):
					lines.surface_add_vertex(prev + y)
					lines.surface_add_vertex(_path[i] + y)
					prev = _path[i]
			if dynamic_ai and (ai_search_active or (ai_seen and not perception.sees_target)):
				lines.surface_add_vertex(global_position + Vector3.UP)
				lines.surface_add_vertex((ai_clue if ai_search_active else perception.last_seen) + Vector3.UP)
			for foot in locomotion.feet:
				lines.surface_add_vertex(foot.point)
				lines.surface_add_vertex(foot.point + Vector3.UP * (0.30 if foot.grounded else 0.12))
			lines.surface_end()
			_debug_geometry.global_transform = Transform3D.IDENTITY
			if _debug_geometry.material_override == null:
				var mat := StandardMaterial3D.new()
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.albedo_color = Color(0.18, 0.94, 0.70)
				_debug_geometry.material_override = mat

