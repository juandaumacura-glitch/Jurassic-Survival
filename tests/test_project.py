"""Pruebas estáticas de integridad para Jurassic Survival Fase 10.1.
Ejecutar desde la carpeta raíz: python tests/test_project.py
"""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
errors = []


def check(condition, message):
    if not condition:
        errors.append(message)


project = ROOT / "project.godot"
check(project.exists(), "Falta project.godot")
if project.exists():
    content = project.read_text(encoding="utf-8")
    check('run/main_scene="res://scenes/fase10.tscn"' in content, "Escena principal no configurada")
    check('PackedStringArray("4.8", "Forward Plus")' in content,
          "Proyecto no marcado para Godot 4.8 / Forward Plus")
    check('[autoload]' in content and 'Diagnostics="*res://scripts/debug/diagnostics.gd"' in content,
          "Falta el autoload Diagnostics")
    check('file_logging/enable_file_logging=true' in content,
          "El registro de archivos de Godot está desactivado")
    check('file_logging/log_path="user://logs/godot.log"' in content,
          "La ruta del registro no está configurada")
    check('file_logging/max_log_files=8' in content,
          "La rotación del registro no está configurada")
    check('gdscript/always_track_call_stacks=true' in content,
          "No se guardan trazas de llamadas GDScript")
    check('run/flush_stdout_on_print=true' in content,
          "La salida estándar no se descarga en cada print")
    for action in (
        "move_forward", "move_back", "move_left", "move_right", "sprint",
        "inspect_health", "pause_game", "jump", "crouch", "interact", "throw_object", "swap_equipment", "drop_back", "inspect_back", "open_logs"
    ):
        check(re.search(rf"^{action}=\{{", content, re.M) is not None,
              f"Falta acción de entrada: {action}")

required_files = (
    "tests/fixtures/player_physics.tscn", "scenes/player.tscn", "scripts/player_controller.gd",
    "tests/fixtures/scripts/game_manager.gd",
    "scripts/player_arm_interaction.gd", "scripts/debug/diagnostics.gd",
    "tests/runtime_smoke_test.gd", "tests/diagnostics_test.gd", "docs/guias/GUIA_REGISTROS.md", "README.md"
)
for rel in required_files:
    check((ROOT / rel).is_file(), f"Falta archivo: {rel}")

check('"diagnostics_test"' in (ROOT / "tests/run_all.ps1").read_text(encoding="utf-8"),
      "La suite completa no ejecuta diagnostics_test.gd")

diagnostics_script = ROOT / "scripts/debug/diagnostics.gd"
if diagnostics_script.exists():
    diagnostics_source = diagnostics_script.read_text(encoding="utf-8")
    for token in ("func log_info", "func log_warning", "func log_error", "OS.shell_open", "OPEN_LOG_ACTION"):
        check(token in diagnostics_source, f"Sistema de diagnóstico incompleto: {token}")
check((ROOT / "tools/recopilar_logs.ps1").is_file(), "Falta la herramienta para recopilar registros")

player_parts = (
    "scripts/player_controller.gd", "scripts/player_core.gd", "scripts/player_survival.gd",
    "scripts/player_swimming.gd", "scripts/player_movement.gd"
)
player = "\n".join((ROOT / rel).read_text(encoding="utf-8") for rel in player_parts)
for token in (
    "extends CharacterBody3D", "move_and_slide()", "Input.get_vector",
    "is_on_floor()", "mouse_sensitivity", "jump_height",
    "func _update_crouch", "func _can_stand_up", "func _update_camera",
    "walk_bob_amount", "sprint_fov", 'Input.is_action_just_pressed("jump")',
    'Input.is_action_pressed("crouch")', "func _update_swimming", "func set_water_state",
    "swim_speed", "swim_sprint_speed", "swim_acceleration", "swim_buoyancy",
    "swim_drag", "swim_vertical_speed", "swim_submerge_depth", "max_dive_depth", "is_swimming"
):
    check(token in player, f"Controlador de movimiento incompleto: {token}")
for swim_var in ("swim_speed", "swim_sprint_speed", "swim_acceleration", "swim_buoyancy",
                 "swim_drag", "swim_vertical_speed", "swim_submerge_depth", "max_dive_depth"):
    check(re.search(rf"@export[^\n]*\bvar\s+{swim_var}\s*:", player) is not None,
          f"Falta exportación de natación: {swim_var}")

arm_parts = (
    "scripts/player_arm_interaction.gd", "scripts/player_arm_core.gd", "scripts/player_arm_grab.gd",
    "scripts/player_arm_equipment.gd", "scripts/player_arm_visuals.gd"
)
arm = "\n".join((ROOT / rel).read_text(encoding="utf-8") for rel in arm_parts)
for token in (
    "extends Node3D", "class_name PlayerArmInteraction", "func try_grab_object",
    "func release_object", "func throw_object", "apply_central_force",
    "apply_central_impulse", "interaction_ray.add_exception(player_body)", "get_swim_phase",
    "max_grab_mass", "ProceduralForearm", "ProceduralHand"
):
    check(token in arm, f"Sistema de brazo/interacción incompleto: {token}")

scene = (ROOT / "scenes/player.tscn").read_text(encoding="utf-8")
for token in (
    "CharacterBody3D", "CollisionShape3D", "Camera3D", "InteractionRay", "ArmRig"
):
    check(token in scene, f"Escena del jugador sin nodo: {token}")

main = (ROOT / "tests/fixtures/player_physics.tscn").read_text(encoding="utf-8")
check('name="TestCube" type="RigidBody3D"' in main,
      "Falta el RigidBody3D de prueba para el agarre")
check('E: agarrar/soltar' in main and 'G: lanzar' in main,
      "La señalización de controles de Fase 7 está incompleta")

for rel in ("scripts/creatures/dinosaur_locomotion.gd", "scripts/world/phase7_lab.gd", "tests/fixtures/ecology_equipment.tscn", "tests/locomotion_test.gd"):
    check((ROOT / rel).is_file(), f"Falta archivo de Fase 7: {rel}")

for rel in ("tests/equipment_test.gd", "tests/injury_test.gd", "scenes/weapons/pulse_compact.tscn",
            "scenes/weapons/impact_projector.tscn", "scenes/weapons/rescue_bar.tscn"):
    check((ROOT / rel).is_file(), f"Falta archivo Fase 7.1: {rel}")
for sound in ("pulse", "heavy", "compact", "swing", "impact", "empty", "equip"):
    check((ROOT / f"audio/sfx/{sound}.wav").is_file(), f"Falta efecto de sonido {sound}")

for rel in ("tests/fixtures/island_base.tscn", "scripts/world/island.gd", "scripts/world/island_terrain.gd",
            "scripts/world/island_foliage.gd", "scripts/world/island_map.gd",
            "shaders/island_ground.gdshader", "shaders/island_water.gdshader", "tests/island_test.gd",
            "tests/swimming_test.gd", "tests/species_ai_test.gd", "tests/fixtures/ecosystem_swimming.tscn",
            "tests/fixtures/scripts/fase9_lab.gd", "scripts/world/lab_water_area.gd", "tests/lab_test.gd"):
    check((ROOT / rel).is_file(), f"Falta archivo Fase 9: {rel}")

# Evita reintroducir identificadores que Godot 4.8 marca como shadowing.
terrain_script = (ROOT / "scripts/world/island_terrain.gd").read_text(encoding="utf-8")
foliage_script = (ROOT / "scripts/world/island_foliage.gd").read_text(encoding="utf-8")
check(re.search(r"func\s+\w+\([^)]*\bseed\s*:", terrain_script + "\n" + foliage_script) is None,
      "Un parámetro llamado 'seed' oculta la función global seed()")
check(re.search(r"func\s+_put\([^)]*\bbasis\s*:", foliage_script) is None,
      "El parámetro 'basis' oculta una propiedad heredada de Node3D")
check(re.search(r"func\s+_put\([^)]*\bscale\s*:", foliage_script) is None,
      "El parámetro 'scale' oculta una propiedad heredada de Node3D")
check(re.search(r"^\s*var\s+scale\s*:=", foliage_script, re.M) is None,
      "La variable local 'scale' oculta la propiedad heredada de Node3D")

# Compatibilidad Godot 4.8: no existe una clase incorporada llamada ConeMesh.
locomotion_script = "\n".join((ROOT / rel).read_text(encoding="utf-8") for rel in (
    "scripts/creatures/dinosaur_locomotion.gd", "scripts/creatures/dinosaur_rig_base.gd"
))
check("ConeMesh.new()" not in locomotion_script, "ConeMesh no es una clase válida de Godot 4.8")
check("var cone_mesh: CylinderMesh = CylinderMesh.new()" in locomotion_script,
      "Las puntas cónicas deben usar CylinderMesh con radios tipados")

# Fase 9: natación y ecosistema de varias especies.
data_script = (ROOT / "scripts/resources/dinosaur_data.gd").read_text(encoding="utf-8")
dino_parts = (
    "scripts/creatures/dinosaur.gd", "scripts/creatures/dinosaur_core.gd",
    "scripts/creatures/dinosaur_movement.gd", "scripts/creatures/dinosaur_health.gd",
    "scripts/creatures/dinosaur_ecology.gd", "scripts/creatures/dinosaur_targeting.gd",
    "scripts/creatures/dinosaur_ai.gd", "scripts/creatures/dinosaur_debug.gd"
)
dino_script = "\n".join((ROOT / rel).read_text(encoding="utf-8") for rel in dino_parts)
locomotion_script = "\n".join((ROOT / rel).read_text(encoding="utf-8") for rel in (
    "scripts/creatures/dinosaur_locomotion.gd", "scripts/creatures/dinosaur_rig_base.gd"
))
island_parts = (
    "scripts/world/island.gd", "scripts/world/island_core.gd", "scripts/world/island_environment.gd",
    "scripts/world/island_population.gd", "scripts/world/island_runtime.gd"
)
island_script = "\n".join((ROOT / rel).read_text(encoding="utf-8") for rel in island_parts)
for token in ("enum Diet", "enum AttackStyle", "territorial", "territory_radius", "quadruped", "graze_rate"):
    check(token in data_script, f"Falta dato ecológico: {token}")
for token in ("func can_hunt_species", "func should_defend_against", "_find_territorial_intruder", "State.GRAZE"):
    check(token in dino_script, f"Falta lógica ecológica: {token}")
for token in ("triceratops", "stegosaurus", "parasaurolophus", "dilophosaurus",
              "ankylosaurus", "gallimimus", "allosaurus"):
    check(token in locomotion_script, f"Falta silueta procedural de {token}")
for rel in ("resources/dinosaurs/dilophosaurus.tres", "resources/dinosaurs/tyrannosaurus.tres",
            "resources/dinosaurs/triceratops.tres", "resources/dinosaurs/stegosaurus.tres",
            "resources/dinosaurs/parasaurolophus.tres"):
    check((ROOT / rel).is_file(), f"Falta ficha de especie: {rel}")
check(island_script.count('"data":') >= 18, "La isla debe configurar dieciocho dinosaurios")
for rel in ("resources/dinosaurs/allosaurus.tres", "resources/dinosaurs/gallimimus.tres", "resources/dinosaurs/ankylosaurus.tres"):
    check((ROOT / rel).is_file(), f"Falta especie nueva: {rel}")
check("func _follow_pack_if_separated" in dino_script and "func _broadcast_distress" in dino_script,
      "Falta cohesión de manada o alarma de herbívoros")
check("duplicate(true) as DinosaurData" in island_script and '"pack_override"' in island_script,
      "Las fichas deben ser independientes para permitir grupos de manada distintos")
check("player.set_water_state" in island_script and "pos.y < -1.35" not in island_script,
      "El controlador de agua debe habilitar natación sin rescate por profundidad")


# Arquitectura modular: los scripts de escena son coordinadores delgados y heredan
# los módulos de cada responsabilidad sin alterar el árbol de nodos de las escenas.
modular_files = (
    "scripts/creatures/dinosaur_core.gd", "scripts/creatures/dinosaur_movement.gd",
    "scripts/creatures/dinosaur_health.gd", "scripts/creatures/dinosaur_ecology.gd",
    "scripts/creatures/dinosaur_targeting.gd", "scripts/creatures/dinosaur_ai.gd",
    "scripts/creatures/dinosaur_debug.gd", "scripts/creatures/dinosaur_rig_base.gd",
    "scripts/player_core.gd", "scripts/player_survival.gd", "scripts/player_swimming.gd",
    "scripts/player_movement.gd", "scripts/player_arm_core.gd", "scripts/player_arm_grab.gd",
    "scripts/player_arm_equipment.gd", "scripts/player_arm_visuals.gd",
    "scripts/world/island_core.gd", "scripts/world/island_environment.gd",
    "scripts/world/island_population.gd", "scripts/world/island_runtime.gd",
    "scripts/world/fase9_lab_core.gd", "scripts/world/fase9_lab_environment.gd",
    "scripts/world/fase9_lab_population.gd", "scripts/world/fase9_lab_interface.gd"
)
for rel in modular_files:
    check((ROOT / rel).is_file(), f"Falta módulo de arquitectura: {rel}")

thin_scripts = {
    "scripts/creatures/dinosaur.gd": 100,
    "scripts/player_controller.gd": 90,
    "scripts/player_arm_interaction.gd": 90,
    "scripts/world/island.gd": 60,
    "tests/fixtures/scripts/fase9_lab.gd": 40,
}
for rel, maximum in thin_scripts.items():
    script_path = ROOT / rel
    if script_path.is_file():
        check(len(script_path.read_text(encoding="utf-8").splitlines()) <= maximum,
              f"El coordinador {rel} volvió a crecer más de lo esperado")

inheritance_paths = []
for script_path in ROOT.rglob("*.gd"):
    source = script_path.read_text(encoding="utf-8")
    for target in re.findall(r'^extends\s+"res://([^"]+)"', source, re.M):
        inheritance_paths.append((script_path, target))
for source_path, target in inheritance_paths:
    check((ROOT / target).is_file(),
          f"La herencia de {source_path.relative_to(ROOT)} apunta a un archivo inexistente: {target}")

# La cadena de capas debe ser acíclica.
inheritance_graph = {str(source.relative_to(ROOT)): target for source, target in inheritance_paths}
for start_node in inheritance_graph:
    visited_nodes = set()
    current_node = start_node
    while current_node in inheritance_graph:
        if current_node in visited_nodes:
            check(False, f"Ciclo de herencia detectado desde {start_node}: {current_node}")
            break
        visited_nodes.add(current_node)
        current_node = inheritance_graph[current_node]

# Comprobaciones adicionales de mantenibilidad: rutas de recursos, nombres de
# clases globales únicos, tamaño razonable de módulos e indentación homogénea.
class_names = {}
resource_files = list(ROOT.rglob("*.gd")) + list(ROOT.rglob("*.tscn")) + list(ROOT.rglob("*.tres"))
for source_path in ROOT.rglob("*.gd"):
    source = source_path.read_text(encoding="utf-8")
    for class_name in re.findall(r"^class_name\s+(\w+)", source, re.M):
        class_names.setdefault(class_name, []).append(source_path)
    check(len(source.splitlines()) <= 350,
          f"El módulo {source_path.relative_to(ROOT)} supera 350 líneas; revisa si mezcla responsabilidades")
    indent_modes = set()
    mixed_indent_lines = []
    for line_number, line in enumerate(source.splitlines(), 1):
        if not line.strip():
            continue
        prefix = line[:len(line) - len(line.lstrip(" \t"))]
        if "\t" in prefix and " " in prefix:
            mixed_indent_lines.append(line_number)
        elif prefix:
            indent_modes.add("tabs" if "\t" in prefix else "spaces")
    check(not mixed_indent_lines and len(indent_modes) <= 1,
          f"Indentación mezclada en {source_path.relative_to(ROOT)}: líneas {mixed_indent_lines[:5]}")

for class_name, paths in class_names.items():
    check(len(paths) == 1, f"class_name duplicado '{class_name}': {[str(p.relative_to(ROOT)) for p in paths]}")

for source_path in resource_files:
    source = source_path.read_text(encoding="utf-8", errors="ignore")
    for target in re.findall(r"(?:preload|load)\(\s*[\"']res://([^\"']+)[\"']\s*\)", source):
        check((ROOT / target).is_file(),
              f"Recurso inexistente en {source_path.relative_to(ROOT)}: res://{target}")

# La escena conserva las mismas rutas públicas, ahora delegadas a capas modulares.
expected_entrypoints = {
    "scripts/creatures/dinosaur.gd": 'extends "res://scripts/creatures/dinosaur_debug.gd"',
    "scripts/player_controller.gd": 'extends "res://scripts/player_movement.gd"',
    "scripts/player_arm_interaction.gd": 'extends "res://scripts/player_arm_visuals.gd"',
    "scripts/world/island.gd": 'extends "res://scripts/world/island_runtime.gd"',
    "tests/fixtures/scripts/fase9_lab.gd": 'extends "res://scripts/world/fase9_lab_interface.gd"',
}
for rel, declaration in expected_entrypoints.items():
    path = ROOT / rel
    check(path.is_file() and declaration in path.read_text(encoding="utf-8"),
          f"El punto de entrada modular cambió inesperadamente: {rel}")


# Regression: evitar referencias circulares entre la clase Dinosaur y su rig/recurso.
dinosaur_core_source = (ROOT / "scripts/creatures/dinosaur_core.gd").read_text(encoding="utf-8")
dinosaur_rig_source = (ROOT / "scripts/creatures/dinosaur_rig_base.gd").read_text(encoding="utf-8")
dinosaur_locomotion_source = (ROOT / "scripts/creatures/dinosaur_locomotion.gd").read_text(encoding="utf-8")
dinosaur_data_source = (ROOT / "scripts/resources/dinosaur_data.gd").read_text(encoding="utf-8")
check("var locomotion: DinosaurLocomotion" not in dinosaur_core_source,
      "DinosaurCore no debe depender del rig concreto (ciclo de clase)")
check("var locomotion: Variant" in dinosaur_core_source,
      "La referencia de locomoción debe conservar la interfaz dinámica compatible")
check("var dino: DinosaurCore" in dinosaur_rig_source and "owner_dino: DinosaurCore" in dinosaur_rig_source,
      "El rig debe depender del tipo base DinosaurCore, no de la clase derivada")
check("Dinosaur.State." not in dinosaur_locomotion_source and "DinosaurCore.State." in dinosaur_locomotion_source,
      "La locomoción no debe referenciar la clase derivada Dinosaur")
check("func apply_to(dino: Node)" in dinosaur_data_source and "dino: Dinosaur)" not in dinosaur_data_source,
      "DinosaurData no debe crear una dependencia circular a Dinosaur")

population_source = (ROOT / "scripts/world/island_population.gd").read_text(encoding="utf-8")
lab_population_source = (ROOT / "scripts/world/fase9_lab_population.gd").read_text(encoding="utf-8")
for source, label in ((population_source, "isla"), (lab_population_source, "laboratorio")):
    check("push_error" in source and "as Dinosaur" in source,
          f"La población de {label} debe informar instancias Dinosaur inválidas")
    check("dino.name = spawn_name" in source or "dinosaur.name = species_name" in source,
          f"La población de {label} debe asignar nombres solo tras validar la instancia")
check((ROOT / "tests/dinosaur_loading_test.gd").is_file(),
      "Falta la prueba de regresión de carga de dinosaurios")
check('"dinosaur_loading_test"' in (ROOT / "tests/run_all.ps1").read_text(encoding="utf-8"),
      "La suite debe ejecutar la prueba de carga de dinosaurios")

# Las regresiones de la auditoría deben seguir formando parte de la suite.
for audit_test in ("audit_regression_test", "audit_stress_test"):
    check((ROOT / f"tests/{audit_test}.gd").is_file(),
          f"Falta prueba de auditoría: {audit_test}")
    check(f'"{audit_test}"' in (ROOT / "tests/run_all.ps1").read_text(encoding="utf-8"),
          f"La suite debe ejecutar {audit_test}")

# Fase 10.1: tres consumibles alimentarios y un vendaje, con recursos independientes.
for item in ("water", "bread", "tuna", "bandage"):
    check((ROOT / f"scenes/items/{item}.tscn").is_file(), f"Falta consumible {item}")
    check((ROOT / f"resources/consumables/{item}.tres").is_file(), f"Falta recurso {item}")
for path in ("scenes/fase10.tscn", "scenes/fase10_survival_lab.tscn", "scripts/survival/survival_vitals.gd"):
    check((ROOT / path).is_file(), f"Falta archivo Fase 10.1: {path}")
for test in ("survival_vitals_test", "survival_integration_test", "arm_lifecycle_test", "survival_contact_regression_test"):
    check((ROOT / f"tests/{test}.gd").is_file(), f"Falta prueba: {test}")
    check(f'"{test}"' in (ROOT / "tests/run_all.ps1").read_text(encoding="utf-8"), f"No se ejecuta {test}")

for path in ("scenes/fase10_ai_lab.tscn", "scripts/creatures/ai/dynamic_targeting.gd",
             "scripts/creatures/ai/target_utility.gd", "scripts/world/fase10_ai_lab.gd"):
    check((ROOT / path).is_file(), f"Falta módulo 10.2: {path}")
check("dynamic_ecosystem = true" in (ROOT / "scenes/fase10.tscn").read_text(encoding="utf-8"),
      "La escena principal debe activar la IA dinámica")
for test in ("dynamic_ai_test", "dynamic_ecosystem_test", "dynamic_defense_test", "defensive_retaliation_test", "retaliation_gameplay_test", "relations_ai_test", "ai_transition_stability_test"):
    check((ROOT / f"tests/{test}.gd").is_file(), f"Falta suite 10.2: {test}")
    check(f'"{test}"' in (ROOT / "tests/run_all.ps1").read_text(encoding="utf-8"), f"Falta ejecutar {test}")

for module in ("entity_relations.gd", "defensive_policy.gd", "defense_behavior.gd", "transition_guard.gd"):
    check((ROOT / "scripts" / "creatures" / "ai" / module).is_file(), f"Falta módulo IA {module}")
check("var _cover_goal" in (ROOT / "scripts/creatures/dinosaur_ecology.gd").read_text(encoding="utf-8") and
      "var _cover_goal" not in (ROOT / "scripts/creatures/ai/dynamic_targeting.gd").read_text(encoding="utf-8"),
      "La cobertura debe poseer y usar sus variables en su propio módulo")
check("gdscript/warnings/unused_private_class_variable=2" in (ROOT / "project.godot").read_text(encoding="utf-8"),
      "No desactivar la advertencia de variables privadas")
# Fase 10.2.3: herramientas exclusivas de escenas de desarrollo.
for rel in ("scenes/fase10_dev_lab.tscn", "scenes/fase10_dev_island.tscn",
            "scenes/development/dev_workbench.tscn", "tests/dev_workbench_test.gd", "tests/run_qa.py"):
    check((ROOT / rel).is_file(), f"Falta herramienta: {rel}")
for path in (ROOT / "scripts/development").glob("*.gd"):
    check(path.with_suffix(".gd.uid").is_file(), f"Falta UID: {path.name}")
check("DeveloperWorkbench" not in (ROOT / "scenes/fase10.tscn").read_text(encoding="utf-8"),
      "El banco de trabajo no debe cargarse en la partida normal")
check('"dev_workbench_test"' in (ROOT / "tests/run_all.ps1").read_text(encoding="utf-8"),
      "Falta regresión del banco de desarrollo")
# Fases 10.2.4 a 10.2.4.2: pruebas de núcleo y represalia con UID.
for rel in ("tests/core_stability_test.gd", "tests/core_stability_test.gd.uid", "tests/defensive_retaliation_test.gd", "tests/defensive_retaliation_test.gd.uid", "tests/retaliation_gameplay_test.gd", "tests/retaliation_gameplay_test.gd.uid"):
    check((ROOT / rel).is_file(), f"Falta regresión de núcleo o represalia: {rel}")
check('"core_stability_test"' in (ROOT / "tests/run_all.ps1").read_text(encoding="utf-8"),
      "Falta ejecutar regresión de núcleo")
for rel in ("tests/ai_transition_stability_test.gd.uid", "scripts/creatures/ai/transition_guard.gd.uid"):
    check((ROOT / rel).is_file(), f"Falta UID de Fase 10.2.5: {rel}")
# 10.2.5.1: módulos y suite registrados, incluyendo ambos runners.
for rel in ("scripts/creatures/ai/encounter_tracking.gd", "scripts/creatures/ai/encounter_memory.gd", "tests/ai_encounter_recovery_test.gd"):
    check((ROOT / rel).is_file() and (ROOT / (rel + ".uid")).is_file(), f"Falta módulo o UID 10.2.5.1: {rel}")
for runner in ("tests/run_all.ps1", "tests/run_qa.py"):
    check('"ai_encounter_recovery_test"' in (ROOT / runner).read_text(encoding="utf-8"), f"No se registra suite de encuentros: {runner}")
if errors:
    print("FALLO:")
    for error in errors:
        print(" -", error)
    sys.exit(1)

print("OK: pruebas estáticas de Fase 10.2.5.1 y fases anteriores superadas.")
print("NOTA: ejecuta tests/run_all.ps1 con Godot 4.8 para validar isla, laboratorio, navegación, natación y combate en tiempo real.")

