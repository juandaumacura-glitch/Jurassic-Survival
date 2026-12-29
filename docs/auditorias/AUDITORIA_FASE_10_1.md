# Auditoría de integración — Fase 10.1

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.

**Base:** JurassicSurvival_Fase9_1_3_Auditada.zip (SHA-256 3d82a82594d99673d180a2377ea6f70874cf6fc692f73802d380fb6c6df85dc1).  
**Motor real:** 4.8.stable.official.6b1d9928d Linux; headless, 60 pasos/s simulados para las pruebas dinámicas. Windows/Vulkan de usuario no se ejecutaron aquí.

## Evidencia
- Importación con el editor en modo headless: código 0, sin SCRIPT ERROR/ERROR/WARNING.
- Pruebas estáticas de recursos, estructura, herencia, indentación, tamaño de scripts, entradas y contratos: correctas.
- Compilación/validación de GDScript: 75/75 scripts (55 de producción y 20 de prueba), advertencias habilitadas por defecto tratadas como errores en el proceso de prueba.
- 20/20 suites GDScript superadas (18 anteriores + survival_vitals_test y survival_integration_test). Los primeros cubren IA, ecología, locomoción, equipo, natación, laboratorio anterior, auditoría y estabilidad prolongada.
- Pruebas nuevas: 12 comprobaciones del modelo de necesidades; 31 comprobaciones de integración tras ampliación. Entre ellas H, agarrar físicamente con el rayo, clic real para consumir pan, pan/agua/atún curan, agotamiento de porciones, envases vacíos, F12 repetido, hemorragia/rastro, movimiento, caída, llamada existente de mordida, muerte bajo agua y carga de isla con 18 animales y diez suministros.
- La primera prueba de integración no esperaba la recuperación reducida por baja hidratación; su registro se conserva y tras separar condiciones ambas pasan. No se silenciaron errores.
- En los registros finales de las suites no aparecen ERROR/WARNING/FALLO. Esto no garantiza ausencia absoluta de defectos.
- Registros: docs/validacion/validacion_fase10_1/. El lanzador Windows conserva los registros por prueba, pero fue ejecutado mediante comandos equivalentes en Linux.

## Revisión de riesgos
- **Alto:** mantener salud general y respawn canónicos, sin duplicación de vida ni cambios de API de las escenas anteriores. Nuevas reglas activadas solo en Fase 10.1.
- **Alto:** las porciones pertenecen a cada nodo físico; la ficha es común de solo lectura en juego. Botella/lata permanecen, pan/vendaje liberan mano y se eliminan; el registro prueba el consumo.
- **Medio:** protección del ciclo de vida al cerrar, reponer objetos de laboratorio y reaparecer.
- **Medio:** locomoción modifica velocidad por lesión/resistencia, no reemplaza físicas. En natación conserva flotación y ascenso/descenso.
- **Medio:** la IA utiliza el rastro existente con caducidad; contacto localizado aproximado solo en el modo nuevo.
- **Bajo:** interfaz de salud contextual y modelos de primitivas; se protegen colisiones mediante cuerpos físicos y CCD. Calidad gráfica y tacto del brazo deben revisarse dentro de la partida.
- **Pendiente:** guardado/carga, rig esquelético, animación física de consumo, audio específico, medición de FPS en Intel UHD. No se incluyeron en esta fase.

## Validación manual sugerida
1. Importa la copia nueva; F6 en scenes/fase10_survival_lab.tscn. Verifica H, 1–5 y F12.
2. Con 1 y 3, daña al jugador y reduce necesidades; recoge agua/pan/atún con E y clic. Comprueba que aumenta la vida, que el alimento no detiene automáticamente hemorragia y que envases vacíos quedan en el escenario.
3. Prueba caída, correr hasta cansarte, reposo, natación y F12; verifica el rastro y F3.
4. F5 carga la isla de Fase 10.1, cuyos controles de prueba 1–5 no están activos. Comprueba el campamento y explora.
5. F11 abre godot.log. Ante un error, comparte ese registro.
