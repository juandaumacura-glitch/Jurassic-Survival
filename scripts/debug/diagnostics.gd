extends Node

## Acceso sencillo al registro de Godot. El motor escribe automáticamente
## errores, advertencias, mensajes y backtraces en user://logs/godot.log.
const LOG_DIRECTORY: String = "user://logs"
const LOG_FILE: String = "user://logs/godot.log"
const OPEN_LOG_ACTION: String = "open_logs"

var _session_context_written: bool = false


func _ready() -> void:
	var absolute_directory: String = ProjectSettings.globalize_path(LOG_DIRECTORY)
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(absolute_directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		push_warning("No se pudo preparar la carpeta de registros: %s" % error_string(directory_error))
		return

	log_info("DIAGNOSTICS", "Registro activado. Archivo: %s" % get_log_file_path())
	log_info("DIAGNOSTICS", "Pulsa F11 para abrir la carpeta de registros.")


func _process(_delta: float) -> void:
	if _session_context_written:
		return
	var current_scene: Node = get_tree().current_scene
	if current_scene == null:
		return
	_session_context_written = true
	var version_info: Dictionary = Engine.get_version_info()
	log_info("SESSION", "Godot %s | Sistema: %s | Escena: %s" % [
		str(version_info.get("string", "desconocido")),
		OS.get_name(),
		current_scene.scene_file_path
	])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(OPEN_LOG_ACTION):
		open_log_folder()
		get_viewport().set_input_as_handled()


## Registra un mensaje informativo con el nombre del módulo.
func log_info(module: String, message: String) -> void:
	print("[JURASSIC][INFO][%s] %s" % [_safe_module_name(module), message])


## Registra una advertencia. Quedará guardada en godot.log.
func log_warning(module: String, message: String) -> void:
	push_warning("[JURASSIC][%s] %s" % [_safe_module_name(module), message])


## Registra un error. Quedará guardado en godot.log con la traza disponible.
func log_error(module: String, message: String) -> void:
	push_error("[JURASSIC][%s] %s" % [_safe_module_name(module), message])


func get_log_file_path() -> String:
	return ProjectSettings.globalize_path(LOG_FILE)


func get_log_directory_path() -> String:
	return ProjectSettings.globalize_path(LOG_DIRECTORY)


func open_log_folder() -> void:
	var absolute_directory: String = get_log_directory_path()
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(absolute_directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		push_warning("No se pudo crear la carpeta de registros: %s" % error_string(directory_error))
		return

	var open_error: Error = OS.shell_open(absolute_directory)
	if open_error != OK:
		push_warning("No se pudo abrir la carpeta de registros: %s" % error_string(open_error))


func copy_log_path_to_clipboard() -> void:
	DisplayServer.clipboard_set(get_log_file_path())


func _safe_module_name(module: String) -> String:
	var clean_name: String = module.strip_edges()
	return clean_name if not clean_name.is_empty() else "GENERAL"
