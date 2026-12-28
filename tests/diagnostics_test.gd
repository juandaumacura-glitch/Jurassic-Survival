extends SceneTree

## Prueba de diagnóstico: comprueba autoload, carpeta y escritura del registro.
func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var diagnostics: Node = root.get_node_or_null("Diagnostics")
	if diagnostics == null:
		var diagnostics_script: Script = load("res://scripts/debug/diagnostics.gd") as Script
		assert(diagnostics_script != null, "No se pudo cargar diagnostics.gd")
		diagnostics = diagnostics_script.new() as Node
		diagnostics.name = "DiagnosticsTestInstance"
		root.add_child(diagnostics)
		await process_frame

	var log_directory: String = str(diagnostics.call("get_log_directory_path"))
	assert(DirAccess.dir_exists_absolute(log_directory), "No existe la carpeta user://logs")

	var log_path: String = str(diagnostics.call("get_log_file_path"))
	assert(log_path.ends_with("godot.log"), "La ruta del registro no es godot.log")
	assert(FileAccess.file_exists(log_path), "Godot todavía no ha creado el archivo de registro")

	const TEST_MARKER: String = "JURASSIC_DIAGNOSTICS_TEST_MARKER"
	diagnostics.call("log_info", "TEST", TEST_MARKER)
	await process_frame

	var log_contents: String = FileAccess.get_file_as_string(log_path)
	assert(log_contents.contains(TEST_MARKER), "El mensaje de prueba no quedó escrito en godot.log")

	print("OK: diagnóstico, carpeta de registros y escritura del archivo comprobados.")
	quit(0)
