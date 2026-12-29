# Diagnóstico y registros — Jurassic Survival (Godot 4.8)

El proyecto guarda automáticamente la salida del motor, advertencias, errores de GDScript, errores de shaders y mensajes `print()` en:

```text
user://logs/godot.log
```

En Windows, normalmente se encuentra en:

```text
%APPDATA%\Godot\app_userdata\Jurassic Survival\logs\godot.log
```

## Abrir el registro mientras juegas

Pulsa **F11**. El juego abrirá la carpeta de registros en el Explorador de Windows.

También puedes abrirla desde el Explorador pegando esta ruta en la barra de direcciones:

```text
%APPDATA%\Godot\app_userdata\Jurassic Survival\logs
```

Godot mantiene hasta ocho archivos mediante rotación. `godot.log` corresponde a la sesión actual; los archivos con fecha son registros anteriores.

## Qué queda registrado

- Errores y advertencias del motor.
- Errores de GDScript con archivo, línea y traza de llamadas disponible.
- Errores de compilación de shaders y recursos.
- Salida de `print()`, `printerr()`, `push_warning()` y `push_error()`.
- Mensajes propios con prefijos de módulo mediante el autoload `Diagnostics`.

## Registrar desde un módulo

```gdscript
Diagnostics.log_info("PLAYER_SWIMMING", "El jugador entró al agua.")
Diagnostics.log_warning("DINOSAUR_AI", "No se encontró una ruta válida.")
Diagnostics.log_error("WEAPON", "No se pudo crear el proyectil.")
```

Usa `log_warning()` y `log_error()` solo para situaciones realmente anómalas. No registres un mensaje cada frame: produciría archivos grandes y dificultaría localizar el problema.

## Cómo compartir el registro para corregir errores

1. Abre el juego y reproduce el problema una sola vez.
2. Pulsa F11 para abrir la carpeta.
3. Cierra el juego para asegurar que el registro quede cerrado.
4. Adjunta aquí `godot.log` (y el archivo fechado más reciente si el juego se cerró inesperadamente).

No borres los archivos fechados antes de enviarlos: pueden contener el registro de la sesión anterior.

## Ejecutar la prueba del sistema

Desde PowerShell, en la carpeta raíz del proyecto:

```powershell
godot --headless --path . --script res://tests/diagnostics_test.gd
```

La prueba comprueba que el autoload existe, que la carpeta se crea y que un mensaje de prueba aparece en el archivo.

## Crear un ZIP para compartir los registros

Después de ejecutar el juego, cierra la aplicación y ejecuta desde la raíz del proyecto:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\recopilar_logs.ps1
```

El script recopila los archivos `.log` actuales y anteriores en un ZIP en el Escritorio. Adjunta ese ZIP en el chat para revisar los errores.
