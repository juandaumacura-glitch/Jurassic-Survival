# Auditoría de importación GitHub — Fase 10.2.2

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.

Fecha: 28/12/2026. Motor real: 4.8.stable.official.6b1d9928d (Linux headless).
## Integridad y sincronización
- Repositorio privado juandaumacura-glitch/Jurassic-Survival, rama main.
- Commit anterior: 1a2dc8bea20a861cd17d669bd3628569aec12002 (14 archivos de raíz, sin subcarpetas de proyecto). El historial desde el commit inicial confirmó 14 rutas; no se detectaron directorios anidados.
- ZIP recuperado: JurassicSurvival_Fase10_2_2_IA_Relaciones.zip; 464 archivos; SHA-256 767700258c6c532972e3b2af038c33193e415d027bb7668967b9f2fb9d281caa; prueba de integridad ZIP correcta.
- Commit de sincronización: e02016f821d3c9368159c2f93a062dc69c7d6556. 450 archivos recuperados + .gitignore; 14 archivos previos conservados byte a byte. No se borró ni sobrescribió ningún archivo.
- Árbol Git de sincronización 49b5e05fa0079f05221b2381a9ef4e91c269a9e4: coincide exactamente con el árbol calculado localmente antes de actualizar main, sin force push. 465 archivos. La API de comparación devuelve hasta 300 cambios; la comprobación de SHA del árbol cubre el conjunto completo. Se verificaron hashes de archivos esenciales y binarios mediante lectura posterior desde main.
- Los 464 nombres esperados están presentes. 463 coinciden con los bytes del ZIP; project.godot conserva la versión publicada por el usuario, distinta de la del ZIP. .gitignore adicional. Este informe es el único archivo añadido en un commit posterior.
- Inventario: 88 .gd, 90 .uid (88 scripts + 2 shaders), 21 .tscn, 15 .tres, 2 .gdshader, 8 .import, 7 .wav, 1 .png, 191 .log históricos, documentación y herramientas. No hay UID duplicados, huérfanos ni scripts sin UID.
## Hallazgos
| Prioridad | Hallazgo | Estado |
|---|---|---|
| Crítica | Importación incompleta (450 rutas ausentes) | Corregida; rutas originales restauradas |
| Alta | Sin .gitignore | Añadido para caché .godot, test_reports y Python; conserva logs históricos versionados |
| Baja | project.godot remoto omite la propiedad explícita file_logging/log_path; test_project.py exige la cadena literal | Pendiente de decidir si restaurar la línea explícita. El motor devuelve user://logs/godot.log y la suite diagnostics_test pasa. No se alteró el archivo por respeto a la configuración del usuario. |
| Pendiente manual | El archivo remoto serializa dispositivos de entrada 16 (teclado) y 32 (ratón), y declara Jolt Physics. Las pruebas headless no acreditan teclado/ratón reales ni rendimiento gráfico. | Verificar WASD, E, H, F11, ratón y físicas en Windows. No se afirma que sea un bug. |
## Validaciones realizadas en la copia exacta sincronizada
- Importación Godot 4.8: exit 0, sin errores/advertencias detectados.
- Auditoría estricta: 42 categorías de advertencias elevadas a error, 88 scripts verificados, 0 inválidos.
- Revisión estática: el ZIP original pasa; la copia con configuración remota conserva un fallo literal por la ruta de log omitida. Ningún otro fallo reportado por test_project.py.
- Comprobación de ajustes efectivos: log_path=user://logs/godot.log; renderer=forward_plus; renderer móvil=mobile; física=Jolt Physics.
- 26/26 suites GDScript con código de retorno 0 y sin ERROR/WARNING/FALLO en los registros de ejecución comprobados:
- ai_test: PASS (exit 0)
- arm_lifecycle_test: PASS (exit 0)
- arm_physics_test: PASS (exit 0)
- audit_regression_test: PASS (exit 0)
- audit_stress_test: PASS (exit 0)
- diagnostics_test: PASS (exit 0)
- dinosaur_loading_test: PASS (exit 0)
- dinosaur_test: PASS (exit 0)
- dynamic_ai_test: PASS (exit 0)
- dynamic_defense_test: PASS (exit 0)
- dynamic_ecosystem_test: PASS (exit 0)
- ecology_test: PASS (exit 0)
- equipment_test: PASS (exit 0)
- injury_test: PASS (exit 0)
- island_test: PASS (exit 0)
- lab_test: PASS (exit 0)
- locomotion_test: PASS (exit 0)
- relations_ai_test: PASS (exit 0)
- runtime_smoke_test: PASS (exit 0)
- script_validation_test: PASS (exit 0)
- species_ai_test: PASS (exit 0)
- survival_contact_regression_test: PASS (exit 0)
- survival_integration_test: PASS (exit 0)
- survival_vitals_test: PASS (exit 0)
- swimming_test: PASS (exit 0)
- weapons_test: PASS (exit 0)
- Las pruebas se ejecutaron a partir de la copia local con los bytes de project.godot remoto y archivos recuperados; una comparación posterior confirmó que el importador no modificó los archivos fuente. Se usaron ejecuciones aisladas y las suites del lanzador original.
## Límites y siguiente paso
No se han desarrollado mecánicas nuevas ni se han editado scripts existentes. Sin pruebas visuales de Vulkan/Intel UHD ni físicas con entrada real en Windows; no se garantiza ausencia total de bugs ni se auditó manualmente cada línea del juego. Probar F5 y F6 en el laboratorio de IA, R/T, 9/0, pérdida de objetivo, supervivencia y F11. Considerar una corrección mínima de configuración o ajustar test_project.py a valores efectivos del motor, en una revisión posterior.
