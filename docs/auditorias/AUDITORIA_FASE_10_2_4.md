# Auditoría Fase 10.2.4 — 28/12/2026

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.


## Alcance y trazabilidad

Base: e04fd72449e2873389b0e903290e288a5f59e0be (Fase 10.2.3, 490 archivos); árbol verificado: a6a1ac32dcfb175b4e07e0d997b086d558fa8157. Motor real: Godot 4.8.stable.official.6b1d9928d, Linux headless. Importación, análisis de la configuración, escenas/recursos y UIDs (integridad estática), lectura de las capas de IA, navegación, percepción, ecología, salud, supervivencia, agarre y telemetría. Se revisan y corrigen únicamente causas comprobadas de esta subfase, no se reescribe el sistema de decisiones.

## Hallazgos verificados antes y después

La suite nueva `core_stability_test.gd` se ejecutó **sin modificar el código base** en una copia exacta de Fase 10.2.3 y se repitió sobre la versión corregida. Misma prueba: 32 comprobaciones, con 16 fallos y un error de conexión de señal en la base; 32 aprobadas y ningún fallo/advertencia/error en la ejecución final específica. Los casos se inducen explícitamente en el laboratorio, para que sean reproducibles, no se presupone aparición espontánea durante una sesión.

| Módulo y nivel | Hallazgo | Mitigación verificada |
|---|---|---|
| Ecología y carne física, alto | Consumo directo de actor vivo; cantidades negativas/NaN/infinito mutan la reserva. | Guardias de validez y cantidad; se preservan consumo positivo, agotamiento y eliminación normal. |
| IA dinámica, medio | Referencia al agresor muerto/aliado y búsqueda activa del nuevo aliado. | Revisión de la validez y relación; agresores vivos válidos conservan el temporizador. |
| Salud y decisiones, medio | Huida de objetivo inválido y salida de huida con información antigua. | Preparación en la capa propietaria de IA y reutilización de limpieza de tracking; estado REST con causa y temporizadores correctos. |
| Navegación, medio | Llegada a la meta conserva tiempo y mejor distancia de la ruta anterior. | Separación del reset de progreso frente al reset total de navegación; se mantiene caché e intervalo. |
| Desarrollo, medio | Reobservación intentando conectar dos veces el mismo callback. | Desconexión al dejar de observar y comprobación al reconectar; sólo se conservan IDs y cadenas de nombre. |
| Jugador, bajo | Notificación doble por daño letal, debido a señal dentro de respawn y después de llamarlo. | Retorno tras respawn; el caso no letal mantiene un evento. |

Durante el desarrollo, una primera variante posterior a la corrección reutilizó una variable de subclase desde la capa de vida y no compiló. Se resolvió delegando en `_ai_prepare_flee` de la capa propietaria. También se refinó el reset de ruta para no destruir su caché e intervalo. Se verificó de nuevo la versión final completa.

## Garantías de alcance

- No se incorpora nueva carga por frame salvo guardias de validez de memoria sólo cuando hay represalia activa, ya dentro de la IA dinámica. No se añaden rayos, consultas de navegación por fotograma, materiales, modelos ni animaciones.
- No se cambia `project.godot`, el renderer, las escenas, ninguna configuración de especie, balance de daño, controles, alimentos humanos o manejo de agarre.
- El comportamiento histórico se conserva salvo correcciones transversales de consumo inválido y notificación de respawn. Los cambios de huida y navegación se acotan a IA dinámica.
- No se eliminan archivos; los UIDs anteriores son idénticos. La prueba nueva tiene UID generado por Godot.
- No se altera el catálogo de suites existente; se añade una. El grupo opcional nucleo ejecuta la prueba nueva, relaciones y regresión general.

## Revisión pendiente (riesgos de diseño, no fallos confirmados)

1. IA: revisar la reevaluación de objetivos antes de actualizar la percepción del paso actual; verificar compromiso y presupuesto tras reacquisición de la misma presa. Probar fatiga, hambre y amenazas simultáneas con escenarios aislados antes de alterar las reglas.
2. Navegación: comprobar rutas parciales/desconectadas, pendientes y aguas; la detección de progreso es heurística. Esta fase sólo corrige historial tras llegada, no rediseña los recuperadores.
3. Jugador/agarre: casos combinados de agua, lesión, reinicio, mano ocupada y cuerpos retirados. Las regresiones previas siguen activas, no se cambia el resorte o las colisiones en esta fase.
4. Rendimiento: medir en hardware real antes de aumentar intervalos o simplificar decisiones. Las pruebas headless verifican ejecución y regresiones, no los FPS Vulkan de Windows/Intel UHD.
5. Validación manual: F1/F3/F6/F11/F12, control normal F5, varios minutos de juego en la isla. No se puede garantizar que el proyecto esté libre de todos los errores.


## Resultados reales de regresión

| Comprobación | Base 10.2.3 | Final 10.2.4 |
|---|---:|---:|
| Importación, revisión estática y suites existentes | 29/29 | 29/29 |
| Nueva suite de núcleo | 16/32 (error de conexión adicional) | 32/32 |
| Runner QA con nueva suite registrada | No registrada | 30/30 |
| Auditoría estricta en copia temporal | — | 95 scripts, 0 inválidos; 42 categorías |
| Pruebas de estrés, integración y relación | Aprobadas | Aprobadas |

Comandos finales: `python tests/run_qa.py --godot godot --jobs 3 --timeout 240` y `python tests/run_strict.py --godot godot`, ambos exit 0. Incluye 28 suites GDScript, importación y estáticas. La suite anterior de estrés pasó en la revisión final; no equivale a una sesión manual de diez minutos con gráficos. La evidencia en `docs/validacion/validacion_fase10_2_4/` incluye informes JSON de base/final, resumen estricto y salidas antes/después de la nueva regresión (la ruta de datos del usuario se normalizó en las dos salidas de consola).
