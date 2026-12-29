# Fase 10.1 — Supervivencia minimalista

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.


## Jugar
- Godot 4.8, Windows 10/11, GDScript, Forward+ (Vulkan). No hay dependencias nuevas.
- F5: la nueva Isla Bruma; F6 desde scenes/fase10_survival_lab.tscn: entorno de pruebas.
- E agarra/suelta, clic izquierdo usa lo que está en la mano, G lanza. Q/X/F10 se mantienen para equipo en la espalda. La espalda sigue siendo una ranura de equipo compatible, no un almacén de frutas, botellas ni latas.
- Mantén H para consultar el corazón de pulso original y necesidades. F3 activa la depuración e incluye las lesiones, con el seguimiento anterior de dinosaurios. No hay barras permanentes en la partida. El corazón es un indicador contextual, no un tatuaje copiado ni una animación corporal final.

## Recursos
| Objeto | Cantidad por ejemplar | Vida por uso | Hidratación | Alimento | Energía |
|---|---:|---:|---:|---:|---:|
| Agua | 3 tragos | +2 | +20 | 0 | +2 |
| Pan | 1 | +8 | 0 | +25 | +5 |
| Atún | 1 | +15 | 0 | +45 | +10 |
| Vendaje (médico único) | 1 | 0 | 0 | 0 | 0 |

Son parámetros de juego ajustables, no valores médicos o nutricionales reales. El vendaje detiene el sangrado. Pan y vendaje se consumen, botella y lata vacías siguen siendo cuerpos físicos. No puedes volver a usar un envase vacío. La comida cura aunque no haya hambre, si falta salud. La comida no detiene por sí sola el sangrado: se puede recuperar salud y seguir perdiéndola hasta aplicar un vendaje o terminar el sangrado. Los objetos se usan desde la mano; no se pueden consumir nadando. Si no hay ningún efecto útil, no se gasta la porción. El consumo inmediato por clic es deliberadamente simple; las animaciones de comer o beber se posponen.

## Supervivencia
- Vida general reutiliza PlayerCore.health (0–100); necesidades y lesiones son por instancia.
- La actividad consume resistencia; al agotarse se bloquea correr hasta recuperar un umbral. Saltar gasta resistencia. Nadar rápido también la consume. La hidratación/alimentación bajas ralentizan la recuperación; la energía baja reduce movilidad.
- Sangrado leve/grave dura hasta 15 s por herida con pérdida gradual de salud. El rastro usa el mismo formato anterior y caduca tras 30 s: el vendaje no borra rastros ya existentes.
- Daño/caídas pueden lesionar piernas o brazo, reducir movilidad, fuerza de agarre y alterar el balanceo de cámara. Las mordidas usan una aproximación espacial de contacto, no hitboxes precisas de humano articulado. No hay todavía esqueleto humano, simulación médica ni ragdoll.
- En reposo, sin sangrar, con alimento e hidratación suficientes y tras una pausa desde el daño, la salud y las lesiones se recuperan lentamente.
- Se conserva la reaparición automática original; al reaparecer en Fase 10.1 se restablecen las necesidades y lesiones, se libera el objeto en mano y se conserva el soporte de espalda anterior. Guardado de partidas sigue pendiente.

Los ritmos principales están en resources/survival/default.tres y scripts/survival/survival_settings.gd. Edita los efectos individuales en resources/consumables/*.tres.

## Laboratorio
Un raptor (su caza del jugador arranca deshabilitada), tanque de natación y mesa de suministros. 1 daño leve, 2 lesión en pierna, 3 reducir estados de supervivencia, 4 simular caída, 5 alternar caza del jugador; F12 reinicia el jugador, raptor y cuatro suministros. F3/F4/F7/F8/F9 siguen disponibles. Fuera del laboratorio no existen los atajos 1–5 ni el reinicio de prueba. En la isla hay cuatro objetos en campamento y otros seis en tres lugares de exploración. Los escenarios 9 y anteriores no activan el sistema nuevo.

## Verificación
El ZIP de la Fase 9.1.3 se utilizó como base. Importación real y pruebas en Godot 4.8 headless Linux. Las mallas de alimentos son originales y provisionales. No se ejecutó una prueba visual o auditiva en Windows/Vulkan ni se midieron FPS en Intel UHD. Revisar las cuatro pruebas físicas manuales: agarre de los suministros, clic, H y salida del agua.
