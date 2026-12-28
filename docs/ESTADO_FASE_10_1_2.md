# Jurassic Survival — Estado actual
**Fase 10.1.2** — supervivencia minimalista implementada, pruebas headless ejecutadas. Pendiente validación gráfica/manual de Windows del propietario.
- Base preservada: Fase 9.1.3 auditada (confirmada funcional por el usuario).
- Godot 4.8 stable, GDScript, Vulkan Forward+, sin plugins nuevos.
- Escenas originales, 18 dinosaurios de nueve especies, agua, agarre, equipo, locomoción, IA y auditoría previa conservados.
- Nuevas escenas: fase10.tscn (principal) y fase10_survival_lab.tscn. Tres alimentos/bebidas y un vendaje médico; mano y espalda, sin inventario grande.
- Salud, necesidades, resistencia, fatiga, lesiones, sangrado, rastros, recuperación y consulta H.
- 78 scripts válidos; 22 suites GDScript superadas y revalidación del HUD (48 comprobaciones de regresión).
- Corrección de recuperación: la curación reduce lesiones y la vida completa las deja en cero. Se mantienen hemorragias y fatiga como sistemas independientes.
- Corrección de contacto: los consumibles sostenidos no transfieren fuerzas a dinosaurios; los objetos soltados recuperan colisiones tras separación. Regresión específica en survival_contact_regression_test.gd. Consulta docs/AUDITORIA_FASE_10_1_2.md.
- Corrección del ciclo de vida del brazo: elimina referencias de objetos fuera del árbol y restaura sus excepciones de colisión. Prueba de regresión arm_lifecycle_test.gd (29 comprobaciones). Consulta docs/AUDITORIA_FASE_10_1_1.md y docs/validacion_fase10_1_1/.
- Pendientes: validación visual, sonido y animaciones de consumo, esqueleto humano/dinosaurios, persistencia de partidas, instalaciones y puzles.
