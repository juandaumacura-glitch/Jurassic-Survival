# Jurassic Survival — Estado actual
**Fase 10.2.2 — Identidad ecológica y auditoría de variables.** Base 10.2.1 conservada; nueva versión pendiente de confirmación manual del jugador.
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
