# Cambios 10.1 respecto a 9.1.3
- Nuevo núcleo de supervivencia: scripts/survival/survival_settings.gd y survival_vitals.gd, recursos de equilibrio, datos de ConsumableData y estado físico PhysicalConsumable.
- Integración: player_core.gd, player_survival.gd, player_controller.gd, player_movement.gd, player_swimming.gd, player_arm_grab.gd, player_arm_interaction.gd; dinosaur_ai.gd usa daño localizado aproximado en modo nuevo.
- Interfaz: scripts/interface/hud.gd, survival_indicator.gd; nueva acción inspect_health (H).
- Mundo: scripts/world/island_survival.gd, fase10_survival_lab.gd, scenes/fase10.tscn, scenes/fase10_survival_lab.tscn; cuatro escenas físicas en scenes/items/ y cuatro fichas en resources/consumables/.
- project.godot: escena principal nueva; renderer, versión, autoload y acciones previas conservados.
- Pruebas: survival_vitals_test.gd, survival_integration_test.gd, test_project.py, run_all.ps1. UID nuevos generados por Godot, UID existentes conservados.
- Información: docs/historial/fase_10/FASE_10_1_NOTAS.md, ESTADO_ACTUAL.md, HOJA_DE_RUTA.md, REGISTRO_DE_BUGS.md, docs/auditorias/AUDITORIA_FASE_10_1.md, README actualizado.

## 10.1.1 — Parche de estabilidad
- scripts/player_arm_grab.gd: comprobación centralizada de nodos activos, limpieza de referencias y excepciones de colisión para cuerpos retirados o pendientes de borrado.
- scripts/player_arm_interaction.gd, player_arm_visuals.gd, player_arm_equipment.gd: integración de la misma condición en input, física, postura y soporte de espalda.
- scripts/interface/hud.gd y scripts/world/island_runtime.gd: no consultan objetos inactivos.
- tests/arm_lifecycle_test.gd y su UID, tests/test_project.py, tests/run_all.ps1: regresión nueva y registro de comprobaciones.
- project.godot: comentario de versión 10.1.1; sin cambios en configuración, escenas, recursos, controles o balance.

## 10.1.2 — Correcciones de supervivencia y contacto
- scripts/survival/survival_vitals.gd: método recover_from_health para sincronizar lesiones con la curación efectiva.
- scripts/player_survival.gd: integra recuperación natural y por consumibles, sin alterar el sangrado ni los efectos ya acordados.
- scripts/items/consumable_contacts.gd (nuevo) y physical_consumable.gd: excepciones mutuas con los dinosaurios mientras se sostiene un suministro, seguimiento de reemplazos y limpieza al separar/eliminar. Colisiones normales con terreno, paredes y demás objetos.
- scripts/player_arm_grab.gd: notifica al consumible al agarrar y al liberar, restaura pares de jugador al salir de escena. El coordinador conserva su tamaño anterior.
- scenes/creatures/dinosaur.tscn: desactiva herencia de velocidad de plataformas en la cápsula de dinosaurio; suelo, navegación y daño de contacto se conservan.
- tests/survival_contact_regression_test.gd y UID, registro en run_all.ps1 y validación estática.
- project.godot: comentario de versión 10.1.2; sin nuevos plugins ni cambios de renderer o controles.
- scripts/interface/hud.gd y survival_indicator.gd: el indicador solo muestra 100 al alcanzar la vida completa real; el anillo no omite el último cambio.

## 10.2
- Nueva selección dinámica y memoria limitada, comportamiento según hambre, riesgo, cautela, resistencia y territorio.
- Módulos ai/target_utility.gd y ai/dynamic_targeting.gd; perfiles por especie en DinosaurData.
- Isla actual activa la IA dinámica; escenas anteriores preservadas y nueva escena independiente fase10_ai_lab.tscn.
- Se reutilizan locomoción, percepción, alimentación, señales de grupo y físicas anteriores.
- Regresiones nuevas: dynamic_ai_test.gd y dynamic_ecosystem_test.gd.

## 10.2.1 — Defensa y estabilidad de transiciones
- Nuevo módulo scripts/creatures/ai/defensive_policy.gd: elegibilidad, distancia de aviso, ataque y liberación, manada y territorialidad.
- Nuevo módulo scripts/creatures/ai/defense_behavior.gd: amenaza, ataque defensivo, retorno y abandono por distancia, pérdida visual o presupuesto.
- ai/target_utility.gd y ai/dynamic_targeting.gd: intenciones separadas, limpieza de transiciones, reevaluación por saciedad, salida de búsqueda/investigación y coordinación con navegación.
- dinosaur_core.gd, dinosaur.gd, dinosaur_targeting.gd, dinosaur_ai.gd, dinosaur_health.gd, dinosaur_ecology.gd: integración modular; daño y alimentación anteriores reutilizados.
- dinosaur_movement.gd: control de recálculo, fallos y progreso efectivo de ruta; abandono sin teletransporte.
- dinosaur_debug.gd: motivo, intención y diagnóstico de navegación.
- scripts/resources/dinosaur_data.gd y nueve perfiles .tres: configuración de defensa por especie.
- scripts/world/fase10_ai_lab.gd: escenarios 9/0, seguimiento de defensor y registro de motivo/intención.
- tests/dynamic_defense_test.gd y UID; tests/run_all.ps1, tests/test_project.py: validaciones integradas.
- project.godot: comentario de versión, sin cambio de renderer, escena principal ni acciones.
- Notas, auditoría, registros y guía de usuario actualizados.

## 10.2.2 — Identidad, relaciones y advertencias
- Nuevo scripts/creatures/ai/entity_relations.gd: Identity, Relation y reglas de elegibilidad independientes de la intención; tipo real, dieta, especie, manada, agresor y carroña.
- ai/target_utility.gd, defensive_policy.gd, dynamic_targeting.gd, defense_behavior.gd: políticas centralizadas, limpieza de aliado, altura alcanzable, pausas de conflicto independientes y distancias defensivas 3D.
- dinosaur_core.gd, dinosaur.gd, dinosaur_targeting.gd, dinosaur_ecology.gd, dinosaur_ai.gd: búsqueda por clase real, filtros de grupos, selección de amenaza del huidizo, manadas por especie y grupo, cobertura encapsulada, tratamiento de presa exclusivamente durante caza.
- dinosaur_movement.gd, perception.gd: altura navegable y percepción tridimensional, altura de ojos por tamaño visual y punto de mira dentro de cápsula física; visión de cadáveres sin collider.
- dinosaur_health.gd, hitbox.gd: identidad del agresor, daño localizado, fuentes desconocidas, no reiniciar advertencia por cada golpe.
- scripts/weapons/weapon.gd, firearm.gd y melee.gd: despacho genérico compatible con blancos de tres argumentos; transmite el origen al receptor que lo admite. No modifica balance, trayectoria, sonido ni controles.
- dinosaur_ecology.gd: carroña visible y seguimiento temporal con parada ante obstáculo; nueva propiedad scavenge_carnivores (false) en DinosaurData, sin cambiar perfiles antiguos.
- dinosaur_debug.gd, scripts/world/fase10_ai_lab.gd y phase7_lab.gd: relación/identidad en F3, R/T, protección de tipos del laboratorio y corrección de cadena de texto; scripts/world/island_survival.gd actualiza mensaje de fase.
- project.godot: comentario 10.2.2 y seis advertencias relacionadas con variables elevadas a errores. Renderer, escena principal y controles globales intactos.
- tests/relations_ai_test.gd/.uid, tests/run_all.ps1, tests/test_project.py y nuevo tests/run_strict.py (auditoría aislada de 42 categorías).


## 10.2.3 — Banco de desarrollo
- Nuevos módulos `scripts/development/` y UIDs: fichas, interfaz de perfiles/matriz, telemetría, coordinador del panel y laboratorio.
- Escenas `fase10_dev_lab.tscn`, `fase10_dev_island.tscn` y `development/dev_workbench.tscn`: sólo para desarrollo. Se mantienen scene F5, recursos y controles anteriores.
- `entity_relations.gd`: se extrae la elegibilidad por perfil compartida entre matriz e IA; reglas de identidad, manada, vida, distancia y carroña conservadas.
- `project.godot`: declara explícitamente la ruta del registro, que antes dependía del valor predeterminado del motor.
- `tests/dev_workbench_test.gd` y UID, `tests/run_qa.py`, catálogo PowerShell y pruebas estáticas actualizados. `tools/audit_assets.py`: inventario de recursos externos.
- Notas, auditoría y documentación de flujo; ningún recurso original modificado ni ningún archivo eliminado.

## 10.2.4 — Consolidación del núcleo
- `dinosaur_ecology.gd`, `objects/meat.gd`: validez de las fuentes y cantidades consumidas, agotamiento normal sin carne negativa o infinita.
- `ai/dynamic_targeting.gd`, `dinosaur_health.gd`, `dinosaur_ai.gd`: memoria de agresor vigente, protección de aliados durante búsqueda y limpieza al iniciar/terminar huida. La capa de vida delega en un método de IA, no depende de sus variables privadas.
- `dinosaur_movement.gd`: reinicio de progreso al completar ruta, conservando caché e intervalo.
- `development/dev_telemetry.gd`: desconecta señales de actores que dejan la muestra, sin conservar referencias a actores ni callables auto-referentes.
- `player_survival.gd`: una sola notificación para el daño letal/respawn.
- `tests/core_stability_test.gd` y .uid, runners globales y grupo nucleo, validación estática y documentos de auditoría. Se conserva todo archivo existente; ninguna escena, ficha, recurso de audio/visual o ajuste de project.godot fue modificado.

## 10.2.4.1 — Amenazas y represalias
- `defensive_policy.gd`: distingue intruso pasivo de agresor confirmado y centraliza su distancia de escalada.
- `defense_behavior.gd`: permite iniciar y conservar el ataque defensivo ante daño confirmado dentro del radio de liberación, sujeto a todos los límites anteriores.
- `dinosaur_health.gd`: amplía la identificación a la distancia de defensa de especies grandes sin conceder visión.
- `dynamic_targeting.gd`: reconsidera a un nuevo agresor visible y conserva presupuesto y origen del conflicto.
- Suite `defensive_retaliation_test.gd` con UID; integración en los tres comprobadores existentes. Sin cambios en escenas, perfiles ni controles.

## 10.2.4.2 — Represalia en juego real
- `dinosaur_core.gd`, `dinosaur_health.gd`: memoria temporal de radio asociado al autor del daño. Reconocimiento separado de visión y avance.
- `defensive_policy.gd`: límite de respuesta por perfil y desplazamiento necesario para acercarse al agresor confirmado, sin alterar la defensa de proximidad.
- `dynamic_targeting.gd`, `defense_behavior.gd`: propagan y limpian el radio; preferencia por agresor válido visible, preparación corta solo ante daño real, límite de conflicto anterior conservado.
- `dinosaur_debug.gd`: F3 muestra identidad del agresor, memoria y límite; los motivos distinguen preparación de enfriamiento.
- Nueva suite `retaliation_gameplay_test.gd` y UID; integrada en los runners y validación estática. Opera sobre escenas y recursos originales del juego. No se modifica el equipo, el balance de las especies ni los ajustes del proyecto.
- Se preserva sin cambios el commit del usuario cf12158fd9c0356470a5dd1ed462082752f7f636 (espera de navegación en injury_test.gd).

## Mantenimiento previo a 10.2.5
- Se elimina una escena duplicada (fase8.tscn) y el prototipo de interacción no referenciado con su UID; las pruebas utilizan los escenarios preservados.
- Cinco escenas de regresión, tres scripts exclusivos con sus UID y el perfil de herbívoro de pruebas se trasladan a tests/fixtures/; las referencias y comprobaciones estáticas se ajustan sin cambiar sus expectativas.
- Se retiran 191 registros antiguos de main, disponibles en el respaldo backup/pre-limpieza-10.2.5. Se mantienen cuatro logs recientes y todos los resúmenes; se organizan notas, guías y auditorías.
- No se modifican project.godot, escenas actuales, perfiles oficiales, lógica de IA, físicas, recursos de juego ni la imagen del mapa.

- Validación posterior a la limpieza: Godot 4.8, 32/32 comprobaciones QA y 97 scripts válidos, 42 categorías de advertencia comprobadas. [Auditoría](docs/auditorias/AUDITORIA_LIMPIEZA_10_2_5.md).

## 10.2.5 — Prioridad y estabilidad de la IA
- ai/dynamic_targeting.gd: presupuesto y origen compartidos entre presas, búsqueda incluida, memoria de daño independiente, puntuación y retirada conservadora en la cadencia de decisión.
- ai/transition_guard.gd y UID: separa guardias de validez, saciedad, presupuesto, ausencia de progreso y expiración de investigación/búsqueda, sin ampliar el límite de tamaño de los módulos.
- dinosaur_ai.gd, dinosaur_targeting.gd: espera de percepción, transición de pérdida visual a búsqueda, recuperación protegida, descanso finito (20 s si recuperó resistencia, sin curar de golpe), avisos de manada no sustituyen seguimiento activo.
- dinosaur_core.gd, dinosaur.gd, ai/entity_relations.gd: seguridad frente a referencias liberadas y tipos reales, antes de consultar percepción, manada o diagnóstico.
- ai/defense_behavior.gd: valida relación tras expiración de represalia; preserva umbrales y daño.
- ai/risk_assessment.gd y development/dev_telemetry.gd: riesgo visible; solo al considerar una presa, umbral 70–88 según cautela; conserva pesos y actualiza etiqueta.
- tests/ai_transition_stability_test.gd y UID, runners QA y PowerShell, validación estática. Se mantienen escenas, perfiles, proyecto, recursos, controles, físicas y regresiones anteriores.
- Validación final Godot 4.8: 33/33 QA, 23/23 transiciones, 99 scripts válidos y 42 categorías de advertencias comprobadas. [Auditoría](docs/auditorias/AUDITORIA_FASE_10_2_5.md).


## 10.2.5.1 — Encuentros defensivos y navegación
- ai/encounter_tracking.gd separa relojes, transiciones y memoria de la selección; ai/dynamic_targeting.gd conserva arbitraje y riesgo.
- ai/encounter_memory.gd: dos memorias locales acotadas (avisos y rutas); no retienen nodos.
- ai/defense_behavior.gd y defensive_policy.gd: aviso pasivo breve, separación, respuesta al agresor visible con plazo único y pausa ante conflicto agotado.
- ai/transition_guard.gd, dinosaur_movement.gd y dinosaur_targeting.gd: recordar rutas imposibles, detectar camino parcial al objetivo visible, reutilizar proyecciones, no reincidir por avisos de manada.
- dinosaur_ecology.gd y dinosaur_ai.gd: calcular lado de flanco en la actualización existente de manada y reducir el desplazamiento lateral cerca de contacto.
- dinosaur_debug.gd: información del plazo de respuesta defensiva en F3. Nueva suite ai_encounter_recovery_test.gd integrada en los runners de Windows y Python; UID generados por Godot.
- Escenas, perfiles, física del jugador, audio, recursos, controles y UID previos conservados. Ver notas y auditoría de fase.
