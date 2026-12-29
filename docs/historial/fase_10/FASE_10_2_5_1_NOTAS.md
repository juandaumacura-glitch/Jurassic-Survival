# Fase 10.2.5.1 — Encuentros defensivos y navegación

Base: 10.2.5, commit c7aa4f1461fee15c53b2239510a80a473fab35d3. Corrección incremental de la auditoría de 26 ejecuciones.

## Diseño
- **Avisos:** antes de la escalada, limitar cada advertencia según defense_warning y defense_budget (2,5–5 s, sin superar presupuesto). Al cumplirla, WANDER y pequeño destino de separación de 2,5 m. Se recuerda la posición visible del intruso durante 30 s; nueva posición relevante (2,5 m), aproximación real en zona de ataque o agresión confirmada permite reconsiderar. Acercamiento propio no cuenta como nueva intrusión. Los umbrales de ataque no cambian. Un carnívoro hambriento que tiene carroña visible puede retomar alimentación al terminar una advertencia no escalada; reutiliza las reglas existentes.
- **Respuesta:** una única ventana de 3–5 s determinada por preparación/enfriamiento de ataque, concedida cuando se ve al agresor real. El límite total nunca supera defense_budget + ventana. Se conserva tiempo y origen al cambiar entre objetivos defensivos, se mantiene visión, separación, fatiga, heridas, lealtad y límites de distancia. Agotar la ventana activa pausa de 3 s que no se renueva por daño. El daño sigue entrando durante esa pausa. No altera perfiles oficiales.
- **Rutas:** terminar rápidamente la ruta parcial a un blanco visible si su final no permitiría contacto; no aplicar esa regla a puntos laterales de manada/cobertura. Para rutas fallidas, memoria de 30 s independiente de pausas de combate; liberar por nueva posición observada de 3 m, revisión de NavMesh, expiración o contacto cercano. Las alertas de manada usan el punto comunicado. Los obstáculos dinámicos siguen protegidos por el detector de progreso real.
- **Coste:** dos diccionarios de hasta 16 entradas cada uno por actor, sin referencias de nodos; limpieza con reloj una vez por segundo. Reutilizar proyección de meta de navegación hasta 0,5 m o cambio del mapa. Lado de manada calculado en la actualización de ecología de 0,65 s, no por cada frame de flanqueo. Sin nuevos procesos globales, sin consultas de rutas adicionales en el bucle de decisión.
- **Arquitectura:** encounter_memory (datos), encounter_tracking (relojes y transiciones), dynamic_targeting (selección y riesgo), defensive_policy/defense_behavior (decisión defensiva), dinosaur_movement (navegación/locomoción) separados. Mantener todos los scripts productivos bajo el límite estático de 350 líneas.
- **Depuración:** F3 muestra tiempo restante del límite defensivo al reconocer agresor.

## Validación
Ver auditoría de la fase y carpeta de validación. Nueva suite física y de decisiones: tests/ai_encounter_recovery_test.gd. Mantener pruebas históricas. No se afirma rendimiento gráfico ni ausencia de bugs sin revisión manual.
