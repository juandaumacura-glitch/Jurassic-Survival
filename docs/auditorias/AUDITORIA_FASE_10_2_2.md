# Auditoría Fase 10.2.2 — Identidad, relaciones y módulos

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.

## Base y alcance
ZIP de origen: JurassicSurvival_Fase10_2_1_IA_Defensiva.zip. SHA-256: 644812552cac8bda7efad02ebc96d1c7898ba19ae8004d3604a1a4eb7fc83a55. Se extrajo en otra carpeta, se conservaron escenarios, recursos y puntos de entrada. Se inspeccionaron scripts, escenas, recursos, dependencias, señales, configuración, UID y pruebas. Alcance: advertencia reportada, IA, reconocimiento, ecología y regresiones de sistemas previos.

## Hallazgos y correcciones
- La propiedad _cover_goal heredada de dynamic_targeting.gd se usaba únicamente en la clase hija. Godot emitía UNUSED_PRIVATE_CLASS_VARIABLE. Reproducción en una copia con categoría en modo error: el motor cargó la línea 20 y rechazó el script. La cobertura quedó encapsulada en dinosaur_ecology.gd, con _clear_cover y _flank_with_cover utilizados por las capas anteriores.
- La auditoría estricta posterior detectó INCOMPATIBLE_TERNARY en la etiqueta del laboratorio (StringName/String); se corrigió sin suprimir la advertencia.
- La prueba de objeto mal etiquetado reprodujo una conversión de grupo incorrecta en phase7_lab.gd. Se corrigió el filtrado tanto del controlador de laboratorio como de la búsqueda de actores y de jugador en la IA.
- Se revisó la propagación de daño desde el receptor, cuerpo, cabeza y pata; se preserva el emisor conocido y se evita atribuir un objeto desconocido al jugador. El agresor oculto no se convierte en presa omnisciente.
- La intención de HUNT controla ajustes de alcance/preparación de caza; cadáveres, antagonistas y aliados no equivalen a presas. Pausas independientes por objetivo y limpieza al pasar de rival a aliado.
- Carroña visible, sin ingestión a través de obstáculos, límite al perder contacto y exclusión de congéneres/manada. Se añadió la propiedad opcional scavenge_carnivores desactivada por defecto.
- Se ajustaron los ojos por proporciones de los datos, punto receptor en el collider, visibilidad 3D y filtro de altura navegable. El huidizo elige por peligro y proximidad, no por orden fijo del jugador.
- Se corrigieron problemas de preparación de las nuevas pruebas (TypedArray.has con nodo incompatible y referencia del jugador sin inicializar en una muestra con física desactivada), sin cambiar las expectativas del comportamiento.
- Se mantienen los registros de cambios y bugs de todas las fases previas. Consulte REGISTRO_DE_BUGS.md y REGISTRO_DE_CAMBIOS.md para clasificación y archivos.

## Validación ejecutada
Motor real Godot 4.8.stable.official.6b1d9928d, Linux, headless; pruebas de juego con paso fijo de 60 FPS como simulación, no como medición de rendimiento.
- Importación de proyecto: sin ERROR/WARNING en la pasada final.
- Revisión estática tests/test_project.py: superada.
- 88 scripts GDScript válidos, 0 inválidos. Adicionalmente se validaron todos en copia temporal con 42 categorías habilitadas de advertencia elevadas a error antes de importar; ninguna línea ERROR/WARNING en importación/validación final. La herramienta reproducible tests/run_strict.py también pasó.
- 26/26 suites en la pasada final, incluidas las 25 anteriores; ningún ERROR/WARNING/FALLO en los registros de la pasada final. 
- relations_ai_test.gd: 123 comprobaciones OK, cero fallos. Incluye 81 pares dirigidos de las nueve especies (identidad, caza, hambre y defensa), 9 interacciones con jugador y 33 comprobaciones adicionales de integración (identidad por clase, grupos erróneos, aliados/rivales, abandono, origen del daño y pata, amenazas visibles, elevación, carroña, cobertura y liberación).
- dynamic_defense_test.gd y dynamic_ai_test.gd conservan pruebas de mordidas reales, límites de persecución, pérdida visual, memoria, cambio de intención, rutas bloqueadas y transición.
- dynamic_ecosystem_test.gd: caza autónoma entre especies, cadáver reconocido y alimentación que reduce hambre; isla actual con 18 dinosaurios, 30 s simulados sin posiciones/velocidades/necesidades inválidas. island_test y audit_stress_test también pasaron.
- Se mantuvieron las suites de supervivencia, natación, lesiones, brazo, equipamiento, armas, contacto de consumibles, carga, registros y locomoción. Resumen en docs/validacion/validacion_fase10_2_2/RESUMEN.txt; [logs individuales archivados](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18/docs/validacion_fase10_2_2).
- Se verifica integridad ZIP, presencia de archivos de origen y reimportación tras extracción limpia antes de entregar.

## Limitaciones
No se certifica ausencia total de bugs. La matriz de 81 pares es de reglas, no 81 encuentros físicos completos. Se probaron encuentros físicos seleccionados y simulación corta, no todas las partidas ni horas de ecosistema. Las prioridades de peligro, distancias, tiempos y política de alimentación son decisiones de diseño configurables. La malla y cápsula física del rig procedural siguen siendo aproximadas; filtro de altura no sustituye planificación de rutas tridimensional completa. Pendiente juego gráfico en Windows/Vulkan Intel UHD, efectos sonoros, FPS, estabilidad prolongada y ajuste fino. No hubo cambios de gráficos/audio ni se crearon armas, recursos o plugins nuevos.
