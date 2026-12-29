# Jurassic Survival (JURASSIC)

Prototipo original de supervivencia y exploración en primera persona en Isla Bruma. Godot **4.8 Stable**, GDScript, Windows 10/11, renderizador Forward+ (Vulkan).

**Estado:** Fase 10.2.5.1 — encuentros defensivos y navegación. Advertencias acotadas, represalia ante daño con límite propio y memoria de rutas inaccesibles. Sin dependencias nuevas ni cambios de perfiles oficiales.

## Ejecutar

1. Descomprime el proyecto en una carpeta nueva; no superpongas los archivos a una copia antigua.
2. Abre Godot 4.8 e importa `project.godot`.
3. Pulsa F5 para ejecutar `scenes/fase10.tscn` (Isla Bruma).
4. Para probar una escena independiente, selecciónala en el editor y pulsa F6.

| Escena actual | Función |
|---|---|
| `scenes/fase10.tscn` | Isla con 18 dinosaurios de nueve especies, supervivencia e IA dinámica |
| `scenes/fase10_ai_lab.tscn` | Persecución, defensa, pérdida de objetivo y relaciones |
| `scenes/fase10_survival_lab.tscn` | Agua, alimentos, vendaje, daño y recuperación |
| `scenes/fase10_dev_lab.tscn` | Banco de desarrollo, selector de IA y perfiles en borrador |
| `scenes/fase10_dev_island.tscn` | Monitor de IA y rendimiento en la isla |

Los escenarios históricos de regresión ahora viven en [tests/fixtures](tests/fixtures/README.md), conservan su comportamiento y no son versiones alternativas de la partida principal.

## Controles

| Tecla | Acción |
|---|---|
| WASD / ratón | Movimiento y mirada |
| Shift / Ctrl / Espacio | Correr, agacharse, saltar; en agua nado rápido, bucear y subir |
| E / G | Agarrar o soltar / lanzar objeto |
| Clic izquierdo / derecho | Acción del objeto / apuntar |
| Q / X | Intercambiar equipo de mano y espalda / soltar equipo de espalda |
| H (mantener) | Consultar estado de supervivencia |
| Esc | Liberar/capturar ratón |
| F2 / F3 | Mapa de Isla Bruma / diagnóstico |
| F4 / F7 / Shift+F7 / F8 | Demostraciones de tropiezo, cojera y caída de dinosaurios |
| F9 / F10 / F11 | Día/noche / inspección externa / registros |

F4, F7 y F8 son controles de demostración existentes, no habilidades del jugador. En las escenas de desarrollo, F1 abre/cierra el banco y F12 reinicia los laboratorios correspondientes. En el laboratorio IA: 1–8, 9/0 y R/T ofrecen escenarios controlados. El banco de desarrollo permite simular sin mover al jugador y editar copias de perfiles; no sustituye automáticamente los perfiles oficiales.

## Sistemas

- Brazo e interacción física, equipo en mano/espalda, salud, heridas, sangrado, agua, pan, atún y vendajes.
- Isla procedural, natación, navegación, vegetación y mapa. [Mapa de referencia](docs/Mapa_Isla_Bruma.png).
- Nueve perfiles de especie, visión, memoria limitada, hambre, relaciones ecológicas, persecución y defensa diferenciadas.
- Diagnóstico de riesgo, retirada conservadora en caza, transiciones, fallos de ruta, telemetría y rendimiento en modo desarrollo.
- Código modular y recursos propios de prototipo. Consulta [arquitectura](docs/arquitectura/ARQUITECTURA_MODULAR.md) (diseño de referencia de fases anteriores) y [estado actual](ESTADO_ACTUAL.md).

## Validación y diagnóstico

Desde la raíz del proyecto, con Python 3 y Godot 4.8 en PATH (en Windows usa el ejecutable de consola):

```powershell
python tests/test_project.py
python tests/run_qa.py --godot godot --jobs 2
python tests/run_strict.py --godot godot
python tools/audit_assets.py
```

Alternativa Windows: `powershell -ExecutionPolicy Bypass -File tests/run_all.ps1 -Godot godot`. Los nuevos informes se generan en `test_reports/`; F11 abre los logs de ejecución en `user://logs/godot.log`. Consulta [guía de registros](docs/guias/GUIA_REGISTROS.md) e [índice de validaciones y respaldo](docs/validacion/README.md). Consulta también la [auditoría de limpieza](docs/auditorias/AUDITORIA_LIMPIEZA_10_2_5.md) (32/32 comprobaciones correctas).

## Documentación

- [Estado actual](ESTADO_ACTUAL.md), [hoja de ruta](HOJA_DE_RUTA.md), [cambios](REGISTRO_DE_CAMBIOS.md) y [bugs](REGISTRO_DE_BUGS.md).
- [Guía del banco de desarrollo](docs/historial/fase_10/FASE_10_2_3_NOTAS.md) y [notas de IA y relaciones](docs/historial/fase_10/FASE_10_2_2_NOTAS.md).
- [Estabilidad y prioridades 10.2.5](docs/historial/fase_10/FASE_10_2_5_NOTAS.md) y [auditoría técnica](docs/auditorias/AUDITORIA_FASE_10_2_5.md).
- [Última corrección de represalias](docs/historial/fase_10/FASE_10_2_4_2_NOTAS.md) y [auditorías](docs/auditorias/).
- [Historial de fases y README anterior](docs/historial/).

Las pruebas headless no sustituyen la revisión gráfica, el rendimiento en Intel UHD, el audio audible ni la prueba manual con Vulkan en Windows. La validación manual de la fase de estabilidad queda pendiente.

- [Encuentros defensivos y navegación 10.2.5.1](docs/historial/fase_10/FASE_10_2_5_1_NOTAS.md) y [auditoría comparativa](docs/auditorias/AUDITORIA_FASE_10_2_5_1.md).
