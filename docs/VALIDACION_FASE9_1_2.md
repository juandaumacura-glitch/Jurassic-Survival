# Fase 9.1.2 — Corrección modular y validación

Versión anterior: Fase 9.1 Log Corregido. Motor comprobado: Godot 4.8.stable.official.6b1d9928d, igual a la versión indicada por el usuario.

## Cambios

- Las variables privadas que pertenecen a la supervivencia, natación, movimiento/cámara, agarre y representación del brazo se declaran en la primera capa que las utiliza. Se mantienen los nombres y la lógica previa.
- Se trasladó la señal de ruido a la capa que la emite.
- Se hizo lo mismo con el estado de movimiento, salud, comportamiento y depuración del dinosaurio.
- Se corrigieron dependencias de métodos desde una clase base hacia clases hijas. Las funciones compartidas se declaran en una capa anterior válida, conservando su implementación.
- Se explicitaron los tipos del índice de pata y de las referencias de locomoción en las pruebas para evitar inferencias imposibles sobre Variant.
- El laboratorio y la isla imprimen información de errores de instanciación mediante el registrador nativo (sin depender del autoload durante la compilación de pruebas).
- Se evita consultar NavigationServer3D antes de la primera sincronización del mapa.
- Se añadió una prueba de compilación de todos los scripts que promueve temporalmente las advertencias habilitadas a errores, sin modificar las preferencias normales del proyecto. No se desactivaron advertencias.
- Se eliminaron declaraciones locales ambiguas de dos pruebas, y se mejoró el script de ejecución de pruebas para detectar mensajes de error incluso si el motor devuelve código 0.

## Resultado verificado

Entorno Linux, Godot 4.8 en modo headless. Importación del proyecto: correcta, sin mensajes de error/advertencia. Validación estática Python: correcta. Validación estricta: 64 scripts, 0 inválidos. Las 16 pruebas GDScript terminaron con código 0 y sin mensajes de error ni advertencia detectados.

| Prueba | Resultado |
|---|---|
| `ai_test.gd` | Correcta |
| `arm_physics_test.gd` | Correcta |
| `diagnostics_test.gd` | Correcta |
| `dinosaur_loading_test.gd` | Correcta |
| `dinosaur_test.gd` | Correcta |
| `ecology_test.gd` | Correcta |
| `equipment_test.gd` | Correcta |
| `injury_test.gd` | Correcta |
| `island_test.gd` | Correcta |
| `lab_test.gd` | Correcta |
| `locomotion_test.gd` | Correcta |
| `runtime_smoke_test.gd` | Correcta |
| `script_validation_test.gd` | Correcta |
| `species_ai_test.gd` | Correcta |
| `swimming_test.gd` | Correcta |
| `weapons_test.gd` | Correcta |

También se iniciaron directamente `scenes/fase9.tscn` y `scenes/fase9_lab.tscn` durante 180 frames cada una: código 0, sin errores/advertencias. Se comprobó que la isla crea 18 dinosaurios y que el laboratorio contiene las nueve especies. El registro completo de esta ejecución está en `VALIDACION_FASE9_1_2.log`.

## Límites de las pruebas

Se realizaron pruebas automatizadas con el motor real, no pruebas gráficas en Windows. Falta comprobar visualmente la renderización Vulkan, el rendimiento de la GPU y los controles en el PC del usuario. Estas comprobaciones no garantizan ausencia de cualquier bug futuro.

## Abrir el proyecto

Extraer el ZIP en una carpeta nueva, importar `project.godot` en Godot 4.8, ejecutar la isla con F5 o abrir `scenes/fase9_lab.tscn` y ejecutar con F6. F11 abre la carpeta de registros nativos.

