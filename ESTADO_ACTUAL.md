# Jurassic Survival — Estado actual
**Fase 10.2.5.1 — Encuentros defensivos y rutas inaccesibles.** Pendiente confirmación manual en Windows.
- Ventana de represalia acotada, concedida una vez por encuentro visible; no se reinicia por impactos ni cambio de agresor. Se conserva retirada, espacio territorial, visión y saciedad.
- Advertencia pasiva de duración acotada con memoria local del intruso; no confunde el movimiento propio con una nueva intrusión. Una agresión real o aproximación observada permite reaccionar.
- Memoria temporal de impedimentos de navegación, ruta parcial detectada en las consultas existentes, proyección reutilizada y flancos decididos en la cadencia de manada.
- QA consolidado: 34/34 (corrida principal 33/34 y repetición aislada de la suite antigua tras un aviso interno Jolt); 37/37 comprobaciones nuevas, 102 scripts válidos con 42 categorías estrictas, 20 observaciones experimentales.
- Ver [notas 10.2.5.1](docs/historial/fase_10/FASE_10_2_5_1_NOTAS.md), [auditoría](docs/auditorias/AUDITORIA_FASE_10_2_5_1.md) y pruebas específicas.

- Validación automatizada de la fase 10.2.5 anterior: 33/33 QA y 23/23 comprobaciones nuevas; 99 scripts válidos, 42 categorías de advertencias. Ver [auditoría](docs/auditorias/AUDITORIA_FASE_10_2_5.md).
- La evaluación de riesgo emplea observación visible y ahora puede motivar una retirada conservadora durante la decisión de caza. Conserva los pesos previos y no altera la política territorial ni de represalia.
- La caza comparte un presupuesto desde la primera identificación hasta la búsqueda y el cambio de presa. Las referencias liberadas se invalidan antes de percepción; hay pausas para rutas bloqueadas y recuperación no interrumpida por ruidos ordinarios. Ver [notas de 10.2.5](docs/historial/fase_10/FASE_10_2_5_NOTAS.md).
- Escenarios históricos trasladados a tests/fixtures/ y registros antiguos archivados en GitHub. Ver docs/validacion/README.md y tests/fixtures/README.md.
- Corrige reconocimiento en daño real fuera de defensa pasiva, aproxima al agresor visible con límites y ofrece diagnóstico F3. Nueva suite de integración: 37 comprobaciones. Ver docs/historial/fase_10/FASE_10_2_4_2_NOTAS.md y docs/auditorias/AUDITORIA_FASE_10_2_4_2.md.
- Corrige amenaza persistente tras daño de un agresor confirmado, con respuesta limitada por especie y sin cambiar el balance pasivo; 32 comprobaciones específicas nuevas. Ver docs/historial/fase_10/FASE_10_2_4_1_NOTAS.md y docs/auditorias/AUDITORIA_FASE_10_2_4_1.md.
- Corrige casos reproducibles de alimentación inválida, memoria de represalia, huida y recuperación, progreso residual de navegación, conexiones duplicadas de telemetría y notificación de respawn. Nueva suite de núcleo: 32 comprobaciones. Ver docs/historial/fase_10/FASE_10_2_4_NOTAS.md y docs/auditorias/AUDITORIA_FASE_10_2_4.md.
- Se conserva sin cambios la escena principal, los recursos de especies, la interfaz, el balance oficial y las físicas de agarre.
- Escenas de desarrollo independientes: `scenes/fase10_dev_lab.tscn` y `scenes/fase10_dev_island.tscn`, F1 para el banco de trabajo. F5 conserva la isla normal.
- Editor de copias de perfiles, matriz de relaciones, inspector de IA, historial acotado, alertas pasivas de bloqueo, monitor de rendimiento, runner QA e inventario de recursos. Ver docs/historial/fase_10/FASE_10_2_3_NOTAS.md.
- Godot 4.8 Stable, Vulkan Forward+, GDScript; sin plugins nuevos.
- Isla principal: 18 dinosaurios, nueve especies. IA dinámica, defensa independiente de la caza, identificación por clase y relación ecológica.
- Laboratorio scenes/fase10_ai_lab.tscn: escenarios anteriores, nuevo ensayo R/T de aliados y rivales; F3 y panel muestran identidad, relación, intención, motivo y fallos de ruta.
- Identificación por clase real, dieta, especie y manada; desconocidos/objetos y cadáveres no son objetivos vivos. Caza, defensa, rivalidad, huida y alimentación siguen intenciones distintas.
- Daño con origen explícito en cuerpos y hitboxes; las fuentes desconocidas no se convierten en el jugador. No se obtiene visión de un agresor oculto.
- Carroña: reconocimiento visual, obstáculos, memoria temporal y exclusión de congéneres/manada. Carroña no herbívora desactivada por defecto.
- Cobertura de acecho encapsulada en ecología, advertencias de variables corregidas y comprobaciones estrictas reproducibles.
- Se conservan salud, hambre, sed, energía, alimentos curativos, vendaje, natación, brazo físico, equipo en mano/espalda, correcciones de cojera/colisiones y registros.
- Documentación: docs/historial/fase_10/FASE_10_2_2_NOTAS.md y docs/auditorias/AUDITORIA_FASE_10_2_2.md.
- Pendientes: confirmación gráfica y jugable en Windows/Intel UHD; verificar manualmente las prioridades y distancias de amenazas; animación esquelética, planificación avanzada de manada, olfato ambiental y persistencia.
