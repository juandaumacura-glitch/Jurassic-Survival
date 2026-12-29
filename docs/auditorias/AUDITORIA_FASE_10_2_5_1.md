# Auditoría — Fase 10.2.5.1
Base c7aa4f1461fee15c53b2239510a80a473fab35d3. Respaldo [backup/pre-ia-10.2.5.1](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/backup/pre-ia-10.2.5.1).
## Hallazgos y pruebas
La auditoría anterior (26 ejecuciones) reprodujo avisos pasivos repetidos, represalias tardías truncadas y reintentos de ruta. Se corrigió cada causa en sus módulos sin modificar escenas, recursos oficiales, físicas del jugador, perfiles ni controles. 20 nuevas observaciones de 497 s acumulados, Godot 4.8, 60 FPS fijos, con malla sincronizada, semillas 83017/99173, estímulos controlados (daño por API de salud; no arma física en esta instrumentación), jugador fijo salvo escenario de retirada/ocultación, y una corrida de Isla Bruma original.
| Caso | 10.2.5 | 10.2.5.1 |
|---|---|---|
| Aviso pasivo Triceratops, 30 s | 20 s | 3,017 s, sin daño |
| Aviso pasivo Raptor, 30 s | 18 s | 2,517 s, sin daño |
| Daño tardío Raptor | ATTACK 0,283 s; ningún contacto | estímulo 8,867 s, contacto a 11,183 s (2,316 s después) |
| Daño tardío Triceratops | ATTACK 0,283 s; ningún contacto | estímulo 9,833 s, contacto a 13,083 s (3,250 s después) |
| Paso estrecho | abandono 4,350 s y 22,667 s | abandono 2,800 s, sin reintento en 24 s |
| Plataforma sin rampa | abandono 6,933 s; nuevo acecho | abandono 2,800 s, sin reintento en 24 s |
| Barrera física no horneada | abandona 10,433 s, vuelve a acechar 23,350 s | abandona 10,433 s, sin reintento en 24 s; contacto estático 8,017 s, sin falsa promesa de atravesar obstáculo |
| Caza plana / roca / pendiente | 3,317 / 4,050 / 3,283 s | mismos tiempos |
| Pérdida visual / ruido | búsqueda 8,883 s / investigación 10,2 s | conserva salidas |
| Isla Bruma, 60 s | 18 animales activos, pausa máxima con destino 2,617 s | 18 activos, 1,750 s; 13 con algún fallo de navegación, uno alcanza tres (mismo recuento) |
| Manada de 3 raptores | primer contacto con jugador 3,317 s | mismo tiempo; contactos mutuos/pause máximas iguales en esta muestra |
Nota metodológica: el estímulo tardío se mantiene en el mismo tiempo desde primer aviso. En la versión nueva normalmente el aviso ya terminó; por eso la suite específica usa presupuesto de 2,5 s y registra el estímulo con 0,3 s restantes para comprobar la extensión real. Ambos animales pasan y alcanzan al objetivo. Se verifica también que impactos continuos no renueven el plazo, que la pausa no se interrumpa por daño repetido y que acercamiento real pueda reactivar defensa. En los 20 registros finales no se detectaron ERROR/WARNING ni muestras inválidas. La isla no tuvo THREATEN en esta corrida; no extrapolar a todos los lugares/semillas.
## Regresiones detectadas durante implementación
Una primera aproximación al aviso corto permitió que el propio recorrido acercara el dinosaurio al intruso inmóvil. Se distingue ahora desplazamiento del intruso y posición propia, con memoria de 30 s, y se elige separación breve. Otra regresión (suite dinámica de ecosistema) mostró que la separación podía apartar al carnívoro de su presa recién abatida. Se reutiliza la elección de carroña visible al terminar un aviso sin escalada. La suite confirma caza, muerte, alimentación y reducción de hambre. No se modificaron las condiciones de las pruebas anteriores.
## Validaciones finales
- Godot 4.8.stable.official.6b1d9928d; importación real y validación estricta de 102 scripts, 0 inválidos, 42 categorías de advertencias.
- 34/34 comprobaciones de QA consolidadas: 32 suites GDScript + importación + comprobación estática; 33/34 en la corrida concurrente, una suite antigua (dinosaur_test) tuvo 0 fallos de sus comprobaciones pero el runner rechazó un aviso interno de Jolt Physics sobre máximo de jobs. Repetición aislada sin suprimir advertencias, 3/3 (importación, estática y dinosaur_test). Preservar ambos registros y advertencia; no inferir que Jolt jamás pueda repetirla.
- Nueva suite 37/37, incluida en ambos runners; las demás suites y regresiones de agarre, lesiones, natación, ecosistema y herramientas pasan. Estática ampliada con comprobaciones de módulos, UID, runners, ejecutada correctamente después de la corrida principal.
- [Consolidado](../validacion/validacion_fase10_2_5_1/qa_consolidado.json), [corrida original](../validacion/validacion_fase10_2_5_1/qa_resumen.json), [repetición](../validacion/validacion_fase10_2_5_1/qa_repeticion_aislada.json), [estricta](../validacion/validacion_fase10_2_5_1/strict_resumen.txt), [37 comprobaciones](../validacion/validacion_fase10_2_5_1/encuentros_resumen.txt), [comparativa](../validacion/validacion_fase10_2_5_1/observaciones.csv).
## Arquitectura y rendimiento
Sin nuevas dependencias. Separación encounter_tracking (relojes/memoria/transiciones) y dynamic_targeting (selección). Memorias de 16 entradas por tipo y expiración; proyección de meta reutilizada; no se hacen consultas de ruta extra para detectar una parcial; lado del flanco en ecología y no por cada frame. No se miden porcentajes de FPS con headless. El experimento de manada no mostró reducción de contactos; mantener separación física y ajustar con mayor evidencia en fase posterior.
## Limitaciones
No prueba gráfica/manual en Windows/Vulkan, ni todas las especies/escenarios/semillas. La navegación frente a un obstáculo dinámico no horneado todavía utiliza el detector de progreso existente: no se promete rodear un camino imposible. Las salidas se verifican sin teletransporte. No garantiza ausencia de bugs. Siguiente paso: confirmar en partida las advertencias, amenazas y F3 con el usuario.
