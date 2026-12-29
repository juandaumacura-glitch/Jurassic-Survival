# Auditoría Fase 10.2

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.

Fecha de entrega: 28 de diciembre de 2026.
Motor real del entorno: Godot Engine v4.8.stable.official.6b1d9928d (Linux, headless). La versión de Windows no fue ejecutada aquí.
Base exacta: JurassicSurvival_Fase10_1_2_Corregida.zip, SHA-256 4158a8aa8b27cbdd5fb3c18f99121559005626b4d95dd98c9ce1d6183d80d1cb. No se modificó el ZIP de origen.
 
## Análisis y decisiones
- Se conserva el punto público Dinosaur y la arquitectura de capas. La utilidad y la memoria dinámica se mantienen en archivos separados; se preserva el modo histórico para el laboratorio de supervivencia y las regresiones.
- La IA nueva se activa en la isla principal y el laboratorio 10.2, con perfiles de especie individuales y navegación existente.
- Riesgos altos: seguimiento omnisciente al acechar/anticipar mordida, bloqueo de cambio de objetivo, falta de salida de persecución. Las nuevas pruebas verifican visibilidad real con pared, congelación de última posición, cambio de presa y búsqueda acotada.
- Riesgos medios: hambre, fatiga, disputa por alimento, protección territorial, avisos de grupo con información no omnisciente. Pruebas específicas cubren saciedad, retirada, amenaza dominante, defensa, caza real y aviso.
- El límite de 350 líneas de los módulos se mantiene; se validan rutas de herencia, preloads, nombres de clase y archivos requeridos.
 
## Ejecución
Se ejecutaron:
- Importación limpia de Godot 4.8 con --headless --editor --import --quit.
- tests/test_project.py (integridad estática).
- Las 24 suites GDScript de tests/run_all.ps1 mediante comandos equivalentes de Linux. Cada suite usó directorios de datos y configuración independientes, --headless --fixed-fps 60, y su código de salida y log se revisaron buscando errores, advertencias y fallos.
- script_validation_test: 83 scripts, 0 inválidos.
- dynamic_ai_test: 31 comprobaciones, incluidas pérdida visual, abandono, compromiso, cambio de presa más valiosa, límite de persecución y descanso.
- dynamic_ecosystem_test: 11 comprobaciones, caza autónoma con daño/muerte/consumo, aviso de manada, 18 animales en isla; 30 segundos simulados sin posiciones, velocidades o necesidades inválidas.
- El resumen está en docs/validacion/validacion_fase10_2; los registros individuales se conservan en el [respaldo](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18/docs/validacion_fase10_2).
 
La nueva prueba de caza usa una presa inmóvil y comprueba daño/muerte/consumo reales con el cazador procesando la física. La prueba de isla sí mantiene activos todos los ejemplares. La prueba de selección usa posiciones controladas, no es una sesión completa de juego. No constituye prueba de FPS en GPU, ni garantía de ausencia de bugs.
 
## Pendientes
Validar en Windows/Vulkan Intel UHD: dificultad, movimiento visible, estabilidad prolongada, densidad de vegetación y coste gráfico con F3 apagado. Planificación compleja de emboscadas y manadas, sed de dinosaurios y viento quedan fuera de esta primera integración.
