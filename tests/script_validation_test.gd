extends SceneTree
## Convierte las advertencias habilitadas por defecto en errores SOLO en
## este proceso de prueba; no modifica los ajustes del proyecto.
func _initialize() -> void:
    for property in ProjectSettings.get_property_list():
        var setting: String = property.name
        if setting.begins_with("debug/gdscript/warnings/"):
            var value: Variant = ProjectSettings.get_setting(setting)
            if typeof(value) == TYPE_INT and value == 1:
                ProjectSettings.set_setting(setting, 2)
    var files: Array[String] = []
    for folder in ["res://scripts", "res://tests"]:
        _scan(folder, files)
    var failed := 0
    for f in files:
        var script := load(f) as GDScript
        if script == null or not script.can_instantiate():
            print("SCRIPT INVÁLIDO: ", f)
            failed += 1
    print("Scripts verificados: ", files.size(), "; inválidos: ", failed)
    quit(1 if failed else 0)
func _scan(path: String, files: Array[String]) -> void:
    for file in DirAccess.get_files_at(path):
        if file.ends_with(".gd"):
            files.append(path.path_join(file))
    for dir in DirAccess.get_directories_at(path):
        _scan(path.path_join(dir), files)
