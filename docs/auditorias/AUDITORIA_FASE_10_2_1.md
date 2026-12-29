# Auditoría Fase 10.2.1 — IA defensiva y estabilidad

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.

## Alcance y trazabilidad
Base exacta: JurassicSurvival_Fase10_2_IA_Dinamica.zip, SHA-256 `367396dc7ccb6d8961e04d6e244a395c6f059a6058a7e2137a4af97697bcf672`. El usuario confirmó que le gustaba la IA 10.2 y autorizó el ajuste de defensa y transiciones. Se conservaron las escenas, recursos, controles y funcionalidades anteriores.

## Hallazgos
La auditoría enfocada en transiciones identificó tres problemas de prioridad alta: condición compartida entre caza humana y defensa; persistencia de intención/preparación de ataque durante cambio de objetivo o saciedad; y navegación que reintentaba sin progreso efectivo ante bloqueos físicos. Se añadieron reglas separadas de defensa, limpieza de estado, y vigilancia de progreso. Se limitó además la persistencia de investigación y defensa. Ver REGISTRO_DE_BUGS.md para detalle y REGISTRO_DE_CAMBIOS.md para archivos.

## Verificaciones ejecutadas
Entorno real: Godot Engine v4.8.stable.official.6b1d9928d, Linux, modo headless; paso fijo 60 FPS para las regresiones (no constituye una medición de FPS). Se utilizó una carpeta de datos aislada por prueba.
- Importación con editor headless: completada sin líneas ERROR/WARNING.
- Python tests/test_project.py: comprobaciones estáticas superadas.
- tests/script_validation_test.gd: 86 scripts, 0 inválidos.
- 25 suites GDScript: 25/25 correctas, sin ERROR/WARNING ni resultados FALLO en la ejecución final. Se ejecutaron pruebas de IA, ecología, especies, supervivencia, natación, brazo, equipamiento, armas, lesiones, locomoción, laboratorio, carga, isla y estrés.
- tests/dynamic_defense_test.gd: 35 comprobaciones OK, 0 fallos. Incluye advertencia, mordida física y liberación de raptor saciado y herbívoro territorial, cambio de caza a defensa de la misma víctima, pertenencia a manada y rivalidad, pérdida de visión, presupuesto de defensa, investigación frente a estímulos repetidos, navegación bloqueada sintética y física, recuperación sin teletransporte, invalidación de objetivo y limpieza de actores.
- Durante el desarrollo se reprodujo la oscilación física sin progreso y se ajustó la vigilancia hasta superar dicha regresión. Se corrigió también la preparación de una prueba de rivalidad: los actores podían girar y abandonar su posición antes del ensayo.
- island_test.gd: 30 segundos simulados de ecosistema sin posiciones inválidas ni caída al mar, además de visibilidad/cobertura, terreno, natación, densidad, equipo y 18 dinosaurios de nueve especies.
- Los archivos de salida de la pasada final están en docs/validacion/validacion_fase10_2_1/; RESUMEN.txt enumera las suites y cada .log contiene su salida.

## Límites y pendientes
La verificación headless cubre ejecución real de scripts, escenas y simulación física en condiciones controladas, no una sesión gráfica en Windows/Vulkan. No se certifican FPS, apariencia, respuesta audiovisual ni ausencia de bugs en todas las configuraciones. Probar en Intel UHD con las teclas 9/0 del laboratorio, F3, y recorrido de isla. No se introducen sonidos/modelos/animaciones nuevos. Las distancias, tiempos y prioridades son valores de diseño revisables, no estimaciones biológicas validadas. No se modificaron las físicas del brazo o los consumibles en este parche.
