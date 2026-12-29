# Registro de bugs 10.1
| Nivel | Hallazgo | Resolución |
|---|---|---|
| Medio | Primera prueba de integración: el reposo no alcanzaba el umbral de resistencia durante deshidratación crítica. | Error de expectativa de la prueba, no del cálculo de supervivencia: el diseño reduce recuperación con necesidades bajas. Se separó el ensayo de recuperación lenta del de recuperación normal. Ambos pasan. |
| Alto (riesgo preventivo) | Consumir el mismo recurso repetidamente o duplicar estado entre ejemplares. | Porciones por instancia, comprobación previa de efecto útil, decremento antes de aplicar efectos y eliminación diferida únicamente si procede. Verificado para los cuatro objetos. |
| Alto (riesgo preventivo) | Estado inválido tras muerte dentro del agua o reset de consumibles. | Reutilización de respawn, limpieza de mano, supervivencia y sangre; pruebas repetidas de F12 y cierre. |
| Medio (limitación) | La localización de daño es una aproximación geométrica, no colisión por hueso. | Pendiente rig humano real; el modelo actual ya permite distinguir piernas/brazo en la simulación. |
| Bajo (limitación) | Mallas de suministros e indicador de salud provisionales. | Pendiente revisión visual en Windows y animaciones físicas de consumo. |

## 10.1.1 — Errores reproducidos el 27/12/2026
| Nivel | Hallazgo | Estado |
|---|---|---|
| Alto | `get_global_transform`: condición `!is_inside_tree()`; player_arm_grab.gd línea 62, desde player_arm_interaction.gd línea 53 en la versión 10.1. La lista de cuerpos soltados podía contener nodos vivos ya separados de la escena (por ejemplo F12 antes de su liberación diferida). | Corregido mediante comprobación de pertenencia al árbol y borrado pendiente ANTES de consultar posiciones, restaurando las excepciones de colisión. |
| Alto | Al retirar un cuerpo mientras estaba agarrado, el resorte consultaba `global_position` y `get_gravity()` fuera del árbol. Reproducido además del error comunicado. | Corregido: se libera la mano, no se aplican fuerzas y se restaura la colisión. |
| Medio (preventivo) | El soporte de espalda y la postura del brazo dependían también de `is_instance_valid` sin comprobar pertenencia al árbol. | Misma comprobación central y restauración física del equipo separado. |

## 10.1.2 — Reportes del jugador (28/12/2026)
| Nivel | Hallazgo | Resolución |
|---|---|---|
| Medio | Vida a 100, lesiones de piernas/ brazo aún presentes. | Reproducido: vida 100, pierna izquierda 0.3077, derecha 0.0769, brazo 0.0462, factor de movilidad 0.8677. La curación parcial reduce lesión y vida completa la elimina exactamente. |
| Alto | Dinosaurios expulsados hacia atrás al acercarse a suministros en la mano. | Reproducido el contacto incorrecto de las cuatro cápsulas con los suministros en mano. No se reprodujo el extremo de desplazamiento largo de Windows en el ensayo previo headless. Se eliminó el contacto mutuo solo mientras se sujetan/solapan al soltar, y se anuló la herencia de velocidad de plataformas por dinosaurios. Pruebas finales de contacto y mordida real. |
| Medio (preventivo) | Restaurar colisión durante solapamiento o conservar pares de cuerpos destruidos/reemplazados. | Excepciones gestionadas por par y propietario, restauración tras separar, limpieza al salir del árbol y nueva protección para dinosaurios recreados. |
| Bajo | El HUD redondeaba 99.x a 100, dando impresión de recuperación total. | El 100 queda reservado a vida realmente completa y el anillo alcanza el extremo exacto. |

## 10.2 — Riesgos y correcciones
- Alto: prioridad fija del jugador y bloqueo de cambio de objetivo durante persecución. Nueva selección ponderada en la escena actual; prueba de cambio visible y al perder al jugador.
- Alto: acecho y preparación de mordida consultaban la posición actual de un objetivo oculto. La nueva IA cancela la mordida y usa solo la última posición observada; prueba con pared.
- Medio: memoria/estado compartidos al cambiar de objetivo. Reinicio de atención y camino; compromiso temporal y límite de persecución.
- Medio: falta de criterio de saciedad, fatiga y amenaza dominante en la caza. Retirada y recuperación verificadas.
- Medio: aviso de manada transfería objetivo directamente. En la nueva IA solo se investiga la posición comunicada.
- Pendiente: validación manual en Windows; equilibrar dificultad y rendimiento, ampliar planificación de manada en futuras versiones.

## 10.2.1 — Auditoría de IA
| Nivel | Hallazgo | Corrección |
|---|---|---|
| Alto | La condición de caza humana se aplicaba asimismo al ataque territorial. | La defensa tiene elegibilidad independiente; mordida real de Triceratops con caza humana deshabilitada y alcance de caza reducido. |
| Alto | Saciedad/cambio de objetivo podía conservar intención o preparación de ataque anterior. | Limpieza coherente y reevaluación de la intención con percepción actual; regresión de misma víctima HUNT a DEFEND y salida posterior. |
| Alto | Ruta físicamente bloqueada podía alternar posiciones sin avanzar y pedir caminos repetidamente. | Muestreo de progreso respecto a ruta, límite de fallos, liberación de acción y objetivo. Reproducido y comprobado con obstáculos físicos bajos fuera de la malla previamente horneada. |
| Medio | Investigación podía prolongarse por estímulos reiterados y defensa podía mantener una persecución innecesaria. | Presupuestos de acción, reglas de liberación y no seguir un intruso defensivo oculto. |
| Medio | Falta de distinción visible entre amenaza territorial, caza y rivalidad. | Intención y motivo en F3/panel de laboratorio; escenarios controlados 9/0. |
| Pendiente | Equilibrio por especie, sensación de locomoción y rendimiento en la configuración Windows del jugador. | Validación manual con F3, escenarios 9/0, 1/7/8 y observación de isla. |

## 10.2.2 — Identidad ecológica y auditoría de variables
| Nivel | Hallazgo | Resolución |
|---|---|---|
| Advertencia | Reporte de Godot: dynamic_targeting.gd:20, UNUSED_PRIVATE_CLASS_VARIABLE, _cover_goal. Reproducido elevando la advertencia a error antes de cargar el proyecto. | La propiedad pertenece al cálculo de cobertura del módulo ecológico; _clear_cover y _flank_with_cover encapsulan lectura, escritura y reinicio. No se silencia. |
| Advertencia | Ternario de etiqueta del laboratorio mezclaba StringName y String bajo validación estricta INCOMPATIBLE_TERNARY. | Conversión explícita de nombre a String. |
| Alto | Grupos de nodos erróneos podían causar una conversión de tipo no válida, incluido el controlador anterior del laboratorio. | La IA resuelve actores por clase y árbol activo; filtros de tipo en búsquedas y controlador de laboratorio. Reproducido insertando Node3D etiquetado como jugador/dinosaurio. |
| Alto | Algunos receptores de daño perdían la identidad del emisor en el contrato de tres argumentos. | Nuevo contrato opcional apply_damage_from, cuerpo, hitboxes y pata. Fuentes no reconocidas no se atribuyen al jugador; visión necesaria para seleccionar agresor. |
| Medio | Variable is_prey consideraba cualquier dinosaurio atacado como presa para alcance y preparación. | En IA dinámica solo se aplica el ajuste de caza si la intención es HUNT. |
| Medio | Pausa de conflicto única podía sobrescribirse con otra víctima. | Registro de pausas independientes por ID, caducidad y limpieza; agresión nueva confirmada puede reactivar defensa. |
| Medio | Descubrimiento de carroña por distancia, aunque oculta, o consumo de congéneres/compañeros. | Línea de visión, memoria breve, validación del cadáver y política por dieta/especie/manada. |
| Medio | Huidizo daba prioridad al jugador frente a un depredador visible. | Ponderación de proximidad y peligro en IA dinámica; el comportamiento histórico se conserva. |
| Medio | Distancia horizontal invadía espacio personal desde desniveles sin ruta alcanzable. | Percepción/distancia defensiva 3D y guardia de altura proyectada sobre navegación. |
| Pendiente | El motor sigue usando cápsulas físicas y mallas procedurales; la visión no es un modelo anatómico exacto. | Validación de alturas, rutas y visibilidad simplificada; futura fase esquelética. |


## 10.2.3 — Banco propio de desarrollo
| Nivel | Hallazgo | Resolución |
|---|---|---|
| Alto (durante implementación) | El tipo de una comparación con Dictionary en dev_telemetry.gd no se pudo inferir; la carga de los scripts dependientes fallaba. | Declaración bool explícita y comprobación estricta. |
| Medio (preventivo) | Edición accidental de fichas compartidas, aplicación sin reinicializar sentidos/personalidad, sobrescritura de recursos. | Copias profundas, validación, escenario controlado y borradores únicos fuera del proyecto. |
| Medio (preventivo) | Actor recreado con ID obsoleto, panel con jugador activo o pausa persistente tras cerrar. | Seguimiento por ID, actualización de selección, suspensión temporal de entrada y restauración de pausa/ratón. |
| Bajo (limitación) | Una alerta de bloqueo no equivale a error confirmado; métricas headless no representan Vulkan. | Sólo telemetría, historial acotado, ajuste y verificación gráfica pendientes. |

## 10.2.4 — Consolidación del núcleo
| Nivel | Hallazgo reproducido en la base | Corrección |
|---|---|---|
| Alto | API de alimento admite consumo sobre actor vivo y cantidades negativas/no finitas; puede crear o agotar carne de forma incoherente. | Validar estado/grupo/cantidad, conservar consumo y agotamiento normal. |
| Medio | La represalia sigue apuntando a un cadáver o a un aliado. | Limpiar la referencia y el temporizador; conservar agresor válido. |
| Medio | Una búsqueda de caza puede conservar un objetivo convertido en aliado. | Abandonar acción y limpiar referencias usando la relación existente. |
| Medio | Huida sin objetivo válido y su final conservan intención, comida o temporizadores de otra acción. | Limpieza centralizada y diagnóstico de reposo. |
| Medio | Una ruta completada hereda su progreso anterior en la siguiente. | Reiniciar el historial sin invalidar caché ni frecuencia de recálculo. |
| Medio | Un actor reobservado provoca error al conectar una señal ya conectada. | Desconectar al salir y comprobar al volver. |
| Bajo | Daño letal emite dos veces la señal de cambio tras respawn. | Una notificación tras restauración, sin cambiar daño ni reaparición. |
| Alto (durante implementación) | Referencia temporal a campo de subclase desde la capa de salud no compilaba. | Se encapsula la preparación de huida en la capa propietaria y se comprueba el código final con el motor. |

## 10.2.4.1 — Amenazas y represalias
| Nivel | Hallazgo | Corrección |
|---|---|---|
| Alto (comportamiento) | Daño confirmado durante THREATEN no habilitaba una respuesta al agresor fuera del radio de ataque pasivo. | Escalada y avance limitados al radio de liberación del perfil; conserva visión, preparación, enfriamiento, fatiga y retirada. |
| Medio | Límite fijo de 8 m para reconocer un atacante, incluso en especies con defensa de mayor radio. | Conservar mínimo anterior y permitir reconocimiento hasta el radio de liberación de la especie. |
| Medio (relacionado) | Durante defensa activa, otro agresor visible fuera del radio de ataque pasivo no se reconsideraba; cambiar de objetivo renovaba el tiempo y origen. | Reconsideración acotada por visión, altura, distancia y presupuesto original. |
| Limitación | La distancia de liberación no garantiza llegar a atacar: la distancia desde el origen de defensa puede detener antes al dinosaurio. | Se conserva este límite intencional; no se fuerza la persecución ni se aumenta el daño. |

## 10.2.4.2 — Represalia en juego real
| Nivel | Hallazgo | Corrección |
|---|---|---|
| Alto | El daño que llegaba desde más allá de la zona de liberación se aplicaba, pero no registraba al autor. Tras investigar, la IA podía advertirle como intruso pasivo sin atacar. Reproducido con equipo virtual en tres especies. | Registrar autor en un radio de reconocimiento separado; valorar agresor con visión y alcance de respuesta acotado. |
| Medio | Aunque un atacante se confirmase, el límite de desplazamiento pasivo podía interrumpir la aproximación mucho antes del alcance físico. | Límite de desplazamiento derivado del radio de respuesta, topado por el perfil; permanece el límite de tiempo. |
| Bajo | El motivo de THREATEN no distinguía espera de represalia de advertencia normal. | Diagnóstico explícito F3 y preparación corta únicamente para agresor confirmado. |
| Limitación | No se garantiza una mordida si el actor se oculta, sale del límite, se agota la resistencia o hay heridas graves. | Mantener retirada, percepción y navegación; no otorgar visión ni ataque omnisciente. |


## 10.2.5 — Estabilidad de transiciones
| Nivel | Hallazgo | Corrección |
|---|---|---|
| Alto | Cambiar de presa renovaba tiempo y origen; buscar no consumía presupuesto y podía reiniciar el encuentro. | Un presupuesto de caza continuo, con límites evaluados también durante búsqueda y reconocimiento. |
| Alto | Referencia a objetivo ya liberado causaba SCRIPT ERROR antes de comprobar su validez por parámetro Node3D tipado. | Aceptar Variant en frontera de validación, comprobar identidad y árbol; normalización antes de percepción. |
| Medio | Cambiar de víctima borraba el agresor válido; una presa eliminada antes de activar ataque conservaba intención. | Memoria independiente limitada; guardia para intención activa, incluso en WANDER. |
| Medio | Visión perdida en THREATEN de caza derivaba a INVESTIGATE y la selección podía anticipar pérdida con percepción anterior. | Buscar desde la última posición conocida después de actualizar percepción. |
| Medio | Ruidos interrumpían recuperación obligatoria; descanso con curación nula podía durar indefinidamente. | Protección del reposo frente a ruido no identificado y salida finita sin curación instantánea. |
| Medio | Carroña inaccesible se olvidaba sin pausa al fallar ruta; retorno al territorio o grupo podía reintentar inmediatamente. | Pausa de comida existente (8 s) y pausa de ruta (2 s), sin teletransportar. |
| Bajo | Diagnóstico de riesgo contaba la intención interna de otros actores, no solo datos observables. | Solo candidatos visibles y perfiles de peligro; retirada de alto riesgo únicamente durante decisiones de caza. |
| Limitación | Una alerta de bloqueo no demuestra fallo; la navegación procedural y el ajuste de riesgo necesitan pruebas visuales. | Conservar límites, telemetría y QA; validar en Windows antes de ajustar balance. |


## 10.2.5.1 — Auditoría experimental y correcciones
| Nivel | Hallazgo reproducido | Resolución |
|---|---|---|
| Alto | Una agresión a 0,3 s del final de defensa solo permitía 0,283 s de ATTACK. | Plazo defensivo único para reacción visible, conservando tiempo/origen y límite máximo; 3 s de pausa tras agotarlo. |
| Medio | Aviso pasivo repetido de 9–10 s sin obstáculo. | Aviso por perfil de 2,5–5 s (si no hay escalada), memoria por contacto observado y pequeño recorrido de separación. |
| Medio | Al volver a explorar, el animal podía acercarse a un intruso inmóvil y atacarlo por su propio movimiento. | La memoria diferencia aproximación observada del intruso de movimiento del observador. Una agresión nueva o aproximación real no se suprime. |
| Medio | Hueco, desnivel o barrera no horneada: reintentos del mismo blanco tras abandono. | Recuerdo local por posición, expiración y revisión del mapa; abandonar rutas parciales que no permiten contacto sin repetir recorridos. |
| Bajo | El cálculo del flanco recorría el grupo por frame de persecución y los compañeros convergían a la vez. | Reutilizar actualización de manada; transición gradual del flanco al contacto. No alterar capas/máscaras ni masas. |
| Medio | Regresión intermedia: la separación tras una advertencia hacía perder de vista una presa recién abatida. | Retomar alimentación solo si la selección existente confirma carroña apta y visible. Regresión dinámica de ecosistema verificada. |
| Pendiente | Calidad visual de advertencia, encuentros prolongados en isla y rendimiento gráfico Windows/Vulkan. | Prueba manual de F3 y seguimiento, no inferir ausencia de fallos. |
