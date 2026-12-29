# Jurassic Survival — Estado actual
**Fase 10.2.4.2 — Represalia en juego real.** Base 10.2.4.1 y mejora del usuario en injury_test.gd conservadas; pendiente confirmación manual en Windows.
- Corrige reconocimiento en daño real fuera de defensa pasiva, aproxima al agresor visible con límites y ofrece diagnóstico F3. Nueva suite de integración: 37 comprobaciones. Ver FASE_10_2_4_2_NOTAS.md y docs/AUDITORIA_FASE_10_2_4_2.md.
- Corrige amenaza persistente tras daño de un agresor confirmado, con respuesta limitada por especie y sin cambiar el balance pasivo; 32 comprobaciones específicas nuevas. Ver FASE_10_2_4_1_NOTAS.md y docs/AUDITORIA_FASE_10_2_4_1.md.
- Corrige casos reproducibles de alimentación inválida, memoria de represalia, huida y recuperación, progreso residual de navegación, conexiones duplicadas de telemetría y notificación de respawn. Nueva suite de núcleo: 32 comprobaciones. Ver FASE_10_2_4_NOTAS.md y docs/AUDITORIA_FASE_10_2_4.md.
- Se conserva sin cambios la escena principal, los recursos de especies, la interfaz, el balance oficial y las físicas de agarre.
- Escenas de desarrollo independientes: `scenes/fase10_dev_lab.tscn` y `scenes/fase10_dev_island.tscn`, F1 para el banco de trabajo. F5 conserva la isla normal.
- Editor de copias de perfiles, matriz de relaciones, inspector de IA, historial acotado, alertas pasivas de bloqueo, monitor de rendimiento, runner QA e inventario de recursos. Ver FASE_10_2_3_NOTAS.md.
- Godot 4.8 Stable, Vulkan Forward+, GDScript; sin plugins nuevos.
- Isla principal: 18 dinosaurios, nueve especies. IA dinámica, defensa independiente de la caza, identificación por clase y relación ecológica.
- Laboratorio scenes/fase10_ai_lab.tscn: escenarios anteriores, nuevo ensayo R/T de aliados y rivales; F3 y panel muestran identidad, relación, intención, motivo y fallos de ruta.
- Identificación por clase real, dieta, especie y manada; desconocidos/objetos y cadáveres no son objetivos vivos. Caza, defensa, rivalidad, huida y alimentación siguen intenciones distintas.
- Daño con origen explícito en cuerpos y hitboxes; las fuentes desconocidas no se convierten en el jugador. No se obtiene visión de un agresor oculto.
- Carroña: reconocimiento visual, obstáculos, memoria temporal y exclusión de congéneres/manada. Carroña no herbívora desactivada por defecto.
- Cobertura de acecho encapsulada en ecología, advertencias de variables corregidas y comprobaciones estrictas reproducibles.
- Se conservan salud, hambre, sed, energía, alimentos curativos, vendaje, natación, brazo físico, equipo en mano/espalda, correcciones de cojera/colisiones y registros.
- Documentación: FASE_10_2_2_NOTAS.md y docs/AUDITORIA_FASE_10_2_2.md.
- Pendientes: confirmación gráfica y jugable en Windows/Intel UHD; afinar distancias y prioridad de amenazas; animación esquelética, planificación avanzada de manada, olfato ambiental y persistencia.
