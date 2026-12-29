# Jurassic Survival — Fase 10.2.4.2: Represalia en juego real

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.

Proyecto 3D original de supervivencia y exploración, inspirado en la filosofía de los juegos de dinosaurios de finales de los noventa. Godot **4.8**, Windows 10/11, renderizador Forward+ (Vulkan).

## Actualización 10.2.4.2 — Represalia en juego real
- Se reproduce y corrige el bloqueo tras daño del equipo virtual desde fuera del radio territorial: reconocimiento del agresor, radio y desplazamiento de represalia acotados, prioridad al agresor visible.
- La defensa pasiva, la visión, el alcance físico de contacto, el tiempo máximo y la retirada se conservan. F3 muestra el agresor confirmado y el límite de respuesta.
- Nueva regresión integrada con el equipo físico del juego: `python tests/run_qa.py --godot godot --suite retaliation_gameplay_test`. [Notas](fase_10/FASE_10_2_4_2_NOTAS.md) y [auditoría](../auditorias/AUDITORIA_FASE_10_2_4_2.md).

## Actualización 10.2.4.1 — Amenazas y represalias
- Se corrige la advertencia que persistía tras daño confirmado: se conserva la distancia pasiva y se habilita una respuesta limitada al agresor visible.
- Cambiar de agresor no renueva el presupuesto ni el origen del conflicto. Huida, visión, límites, enfriamiento y relaciones se conservan.
- Nueva prueba: `python tests/run_qa.py --godot godot --suite defensive_retaliation_test`. [Notas](fase_10/FASE_10_2_4_1_NOTAS.md) y [auditoría](../auditorias/AUDITORIA_FASE_10_2_4_1.md).

## Actualización 10.2.4 — Consolidación del núcleo
- Correcciones pequeñas comprobadas antes y después: comida, memoria de agresores, transición huida/reposo, navegación, señales de telemetría y respawn.
- Nueva suite `python tests/run_qa.py --godot godot --group nucleo`, incluida en todas las regresiones.
- No se añaden plugins, gráficos, especies ni mecánicas. [Notas](fase_10/FASE_10_2_4_NOTAS.md) y [auditoría](../auditorias/AUDITORIA_FASE_10_2_4.md).

## Actualización 10.2.3 — Herramientas propias
- F5: partida normal sin herramientas. F6 en `scenes/fase10_dev_lab.tscn`: patio de pruebas. F6 en `scenes/fase10_dev_island.tscn`: monitor de la isla.
- F1: abre/cierra panel pausado; Simular permite observar sin controlar al jugador. Ajusta las nueve fichas sobre copias, comprueba matriz, observa transiciones/fallos y mide rendimiento. Exporta borradores sin alterar el repositorio.
- Regresiones: `python tests/run_qa.py --godot godot --jobs 2`; inventario de recursos: `python tools/audit_assets.py`.
- [Guía de uso](fase_10/FASE_10_2_3_NOTAS.md) y [auditoría](../auditorias/AUDITORIA_FASE_10_2_3.md).

## Actualización 10.2.2 — Reconocimiento de entidades
La clase real de una entidad identifica al jugador, un dinosaurio vivo o un cadáver. La dieta, especie, pertenencia a manada y agresor confirmado definen su relación; la intención HUNT/DEFEND/COMPETE sigue separada. Los ruidos desconocidos no son jugadores. Los huidizos ponderan proximidad y peligro de las amenazas visibles. Se limita el acceso a posiciones elevadas sin navegación.
- F5: isla principal; F6 desde `scenes/fase10_ai_lab.tscn`: laboratorio. R inicia el ensayo de dos raptores aliados; T alterna aliado/rival. F3 muestra identidad/relación e intención; 9/0 conservan defensa y 1–8 las pruebas anteriores. F11 registros, F12 reinicia.
- Cadáveres reconocidos por vista y sin comer a través de paredes. Congéneres y manada excluidos de la alimentación; carroña no herbívora desactivada por defecto.
- Se corrigió `_cover_goal` y se elevan seis advertencias de variables a errores de desarrollo. Para la auditoría de 42 categorías sin modificar tu proyecto: `python tests/run_strict.py --godot godot`. El informe queda en test_reports/.
- Consulta [notas](fase_10/FASE_10_2_2_NOTAS.md), [auditoría](../auditorias/AUDITORIA_FASE_10_2_2.md) y `docs/validacion/validacion_fase10_2_2/`.

## Actualización 10.2.1 — Defensa natural
La caza y la defensa del espacio personal tienen intenciones distintas. Un carnívoro saciado puede advertir y atacar a corta distancia, pero abandona la defensa cuando el intruso se aleja. Los herbívoros territoriales defienden también frente al jugador aunque la caza humana esté deshabilitada. Las búsquedas y defensas se limitan; se limpian objetivos obsoletos y se abandona una ruta que no progresa.
- F5: isla principal. F6 desde `scenes/fase10_ai_lab.tscn`: laboratorio de IA.
- 9: carnívoro saciado; 0: Triceratops territorial. Acércate de frente, observa la advertencia, retrocede. F3 muestra intención y fallos de ruta; F12 reinicia el escenario; F11 abre registros.
- Las teclas 1 a 8 anteriores siguen funcionando.
- Consulta [notas](fase_10/FASE_10_2_1_NOTAS.md), [auditoría](../auditorias/AUDITORIA_FASE_10_2_1.md) y `docs/validacion/validacion_fase10_2_1/`.

## Actualización 10.1.2 — Recuperación y contacto de suministros
La curación de vida reduce las lesiones localizadas proporcionalmente; a 100 de vida desaparece la cojera y se recupera el brazo. El contacto entre suministros en mano y dinosaurios está aislado en ambos sentidos; al soltar, sus colisiones vuelven cuando ya no hay solapamiento potencial. Las mordidas siguen haciendo daño. Los dinosaurios no heredan velocidad de cuerpos plataforma. Los suministros mantienen la física de escenario, sus porciones y efectos.
Consulta [notas](fase_10/FASE_10_1_2_NOTAS.md) y [auditoría](../auditorias/AUDITORIA_FASE_10_1_2.md).

## Actualización 10.1.1 — Corrección del ciclo de vida de objetos
Se corrige el error reportado por el jugador: `!is_inside_tree()` en `_restore_player_collisions`. Los objetos retirados, destruidos o en cola de borrado dejan de utilizarse para transformaciones globales y fuerzas físicas, y se restablecen las excepciones de colisión. No se modifican las reglas de supervivencia ni los controles.
Consulta [las notas de corrección](fase_10/FASE_10_1_1_NOTAS.md) y [la auditoría](../auditorias/AUDITORIA_FASE_10_1_1.md).

## Actualización 9.1.3 — Auditoría de estabilidad
Se corrigieron cuatro problemas reproducibles (reinicio F12 de cadáveres, caída sin fin, asignaciones repetidas de F3 y control vertical al bloquear movimiento). La importación limpia y las 18 suites GDScript más las comprobaciones estáticas pasaron en Godot 4.8 headless. Consulta [el informe de auditoría](../auditorias/AUDITORIA_FASE9_1_3.md) y los registros adjuntos. No se ha comprobado el rendimiento en Vulkan de Windows ni existe aún guardado/carga de partidas.
Las pruebas locales guardan su salida en `test_reports/fecha_hora/`.

## Actualización 10.1 — Supervivencia y heridas
Base: Fase 9.1.3 auditada. Tres únicos alimentos/bebidas físicos: agua (+2 vida por trago), pan (+8 vida), atún (+15 vida). El vendaje es un recurso médico puntual, separado de los alimentos. No hay mochila, inventario de cuadrícula, fabricación ni construcción. Conserva una mano y la ranura de espalda original para equipo compatible.
- F5 abre Isla Bruma de Fase 10.1, con los 18 dinosaurios y diez suministros finitos repartidos por la isla.
- Abre `scenes/fase10_survival_lab.tscn` y pulsa F6 para probar las nuevas reglas.
- E agarra/suelta; clic izquierdo consume una porción si la necesitas; G lanza; H mantenido consulta el pulso y necesidades; F3 muestra también lesiones y depuración original.
- En el laboratorio: 1 herida, 2 lesión de pierna, 3 necesidades bajas, 4 caída, 5 alternar caza del raptor, F12 reiniciar jugador y suministros. Estos controles de prueba no se incorporan a Isla Bruma.
- Las escenas fase9 y fase9_lab siguen ejecutables con F6 y las reglas previas.
- Consulta [FASE_10_1_NOTAS.md](fase_10/FASE_10_1_NOTAS.md), [auditoría](../auditorias/AUDITORIA_FASE_10_1.md) y `docs/validacion/validacion_fase10_1/`.

## Abrir
1. Extrae todo el ZIP a una carpeta nueva (conserva tu copia anterior de la Fase 10.2.1 por separado).
2. En Godot 4.8, pulsa Importar, selecciona el `project.godot` de esta carpeta y abre el proyecto.
3. Pulsa **F5**, que ejecuta `scenes/fase10.tscn` y genera la isla. No hace falta instalar complementos. La primera generación puede tardar unos segundos.
4. Apareces en el campamento de la costa sur. Los dos bancos guardan el equipo anterior. Sigue los senderos o pulsa F2 para orientarte. Para abrir el laboratorio más reciente, abre `scenes/fase10_ai_lab.tscn` y pulsa **F6**. El laboratorio de supervivencia independiente se conserva.

## Controles
| Tecla | Acción |
|---|---|
| WASD, ratón | Moverse, mirar |
| Shift, Ctrl, Espacio | Correr, agacharse, saltar |
| E, G | Agarrar/soltar, lanzar objetos |
| Clic izquierdo/derecho | Interacción de juego, apuntar |
| Esc | Liberar/capturar ratón |
| Q | Guardar el equipo de la mano en la espalda, recuperar o intercambiar ambos |
| X | Soltar solo el equipo de la espalda |
| F10 | Vista externa para inspeccionar la espalda; F10 vuelve a primera persona |
| F2 | Abrir/cerrar mapa de la isla y posición del jugador |
| F3 | Mostrar/ocultar estado, vida, hambre, energía, líder, objetivo, rutas, apoyos, lesiones y alerta por ruido |
| F4 | Solicitar un tropiezo al dinosaurio vivo más cercano |
| F7 / Shift+F7 | Activar/desactivar cojera de prueba izquierda/derecha en el dinosaurio cercano (sin restar vida) |
| F8 | Solicitar una caída y recuperación al dinosaurio más cercano |
| F9 | Alternar aproximadamente día/noche |

F4, F7 y F8 son herramientas de demostración de esta fase, no habilidades del jugador. Tienen una pausa de recuperación. El ciclo ambiental también avanza automáticamente.

## Laboratorio sencillo de Fase 9

Para probar natación y el ecosistema sin recorrer Isla Bruma:

1. En el editor, abre `tests/fixtures/ecosystem_swimming.tscn`.
2. Pulsa **F6** para ejecutar solo esa escena. **F5** sigue iniciando la isla completa.
3. El jugador aparece frente a un tanque de agua con rampa de acceso y un campo de observación con diez dinosaurios de nueve especies.

| Tecla | Prueba |
|---|---|
| WASD | Caminar o nadar |
| Shift | Correr / nadar rápido |
| Espacio | Saltar en tierra / subir en el agua |
| Ctrl | Agacharse / bucear |
| F3 | Activar depuración de todos los dinosaurios |
| F4 | Provocar tropiezo al dinosaurio más cercano |
| F7 / Shift+F7 | Activar cojera en pata izquierda / derecha |
| F8 | Provocar caída |
| F9 | Alternar el ciclo de día y noche |
| F12 | Restablecer posición, vida y estado de los dinosaurios de prueba |

El laboratorio desactiva la caza del jugador en las copias de ficha de los carnívoros para aislar la prueba depredador-presa; en Isla Bruma la configuración original se mantiene. Los carnívoros del laboratorio comienzan hambrientos para que puedan buscar presas desde el inicio. La natación usa el mismo `PlayerController` y los mismos parámetros que la isla.

## Fase 8: Isla Bruma
- Mapa original de relieve de 220 × 220 unidades, con mar, playas, laguna interior, colinas, zona elevada y bosque occidental. Senderos de tierra redondeados conectan los cinco lugares de interés.
- Campamento inicial, Bosque de Palmas, Laguna del Silencio, Mirador de Piedra y Cabo norte. Acercarse registra el progreso de exploración; F2 muestra un mapa calculado a partir de la misma función de altura y un indicador de posición.
- El terreno es una malla continua generada por semilla fija, con normales, colores por altura/pendiente, material procedural y colisión triangular. El terreno de la escena vacía del editor se genera en tiempo de ejecución.
- Palmas, árboles frondosos, arbustos, rocas, helechos y pastos con geometría original. La vegetación utiliza lotes MultiMesh por sectores y distancias de visibilidad; solo los troncos, rocas y elementos físicos tienen colisión de movimiento. Los arbustos densos tienen zonas separadas de ocultación.
- Navegación terrestre horneada a partir de la malla de altura: descarta triángulos sumergidos y rodea obstáculos. Los dinosaurios pueden perder la visión de un objetivo tras follaje denso, además de usarlo como cobertura cuando buscan un punto de acecho.
- La escena de la Fase 8 se conserva como base de la isla; la Fase 9 añade natación, ecología ampliada y nuevas especies diferenciadas.
- La Fase 9 sustituye el antiguo retorno al último punto seco por natación en laguna y tramos de costa inundados, con flotación, avance horizontal, inmersión limitada al fondo, cámara bajo la superficie con filtro submarino y salida gradual a tierra.
- Iluminación de día/noche, niebla por distancia y texturas procedurales sin recursos externos. En el Inspector de la raíz `IslaBruma`, ajusta `vegetation_density` (por ejemplo 0.55 en equipos con menos recursos). No se ha medido FPS en hardware de Windows.
- La imagen `docs/Mapa_Isla_Bruma.png` es una vista topográfica calculada desde la altura del juego, no una captura del render 3D.

## Fase 7.1: lesión localizada y equipo
- Cada pata tiene dos zonas de daño que siguen el rig procedural (muslo y parte inferior). Un impacto bajo y lateral sobre la cápsula principal también se asigna al miembro cercano cuando corresponde. Las zonas derechas e izquierdas son independientes y no multiplican el daño general.
- Una lesión unilateral reduce velocidad, longitud y elevación del paso dañado, cambia el ritmo y desplaza el peso hacia el miembro sano. Si ambos miembros se lesionan, se acumula la reducción. El descanso recupera lentamente las lesiones. F3 muestra porcentajes y la alerta auditiva.
- Una ranura en mano y otra en espalda. Q conserva el nodo físico original, incluidos sus recursos de juego, y permite el intercambio. Lo guardado mantiene su malla visible, sigue al cuerpo, queda congelado y sin colisiones hasta recuperarse. X lo devuelve al mundo. Si hay un objeto que no es un arma en la mano, suéltalo con E antes de intercambiar.
- F10 abre una vista de inspección externa con una representación sencilla del cuerpo y del soporte. Es una herramienta de observación, no una cámara de combate: vuelve con F10 para usar la mano.
- Cinco opciones de equipo en total: los dos objetos heredados y tres modelos originales nuevos (Pulsor compacto, Proyector de impacto y Barra de rescate). Los tres se encuentran en el segundo banco al inicio; los dos primeros contienen recursos de juego finitos, mientras que la barra es un objeto de interacción cercano.
- Sonidos espaciales 3D originales y estilizados, con archivos WAV para acción, impacto, vacío e intercambio. No son grabaciones de armas reales.
- Los eventos sonoros alertan durante diez segundos a carnívoros dentro del rango de cada efecto, incluso si estaban calmados; investigan la posición del último evento. Las persecuciones activas y la huida tienen prioridad. Los herbívoros huyen ante eventos de gran alcance. El sistema de IA no depende del volumen de los altavoces.
- El HUD conserva el estado del objeto en mano y muestra el estado de la ranura de espalda.

## Fase 7: locomoción y ecología
- Dos apoyos independientes con rayos sobre cuerpos estáticos, bloqueo de posición y orientación en coordenadas del mundo, trayectoria de paso y solución analítica de rodilla (IK).
- Cuerpo inclinado por la aceleración, la velocidad angular y el suelo; giro limitado con aceleración angular y reducción de velocidad en curvas.
- Mandíbula articulada que abre durante la preparación y cierra al ejecutar la mordida; la IA anterior sigue validando alcance, orientación, visibilidad y pausa.
- Cola segmentada que responde con retraso al giro y contrapesa el cuerpo.
- Capa de equilibrio independiente: estable, tropiezo, caída, levantarse. Se activa ante un aterrizaje duro o una colisión frontal fuerte; durante la recuperación no se inician mordidas.
- Muerte con caída progresiva. El cadáver sigue disponible para la alimentación del sistema anterior.
- Resistencia, personalidad determinista según el nombre, memoria temporal de daño y sustitución del líder por otro miembro más sano.
- Aproximación lateral y búsqueda de cobertura estática en el acecho de los miembros que no lideran. La Fase 8 incorpora follaje denso como cobertura adicional; las emboscadas complejas quedan pendientes.
- Ciclo día/noche con intensidad/tono ambiental variables y alcance de visión reducido de noche.

## Arquitectura modular (Fase 9.1)

El proyecto se reorganizó en capas de scripts con responsabilidades acotadas. Los scripts que ya estaban conectados a escenas conservan su ruta y su clase pública; funcionan como coordinadores delgados. Para evitar cambiar el árbol de nodos y las referencias serializadas, las capas de lógica se encadenan mediante herencia GDScript. No se añadieron nodos obligatorios a las escenas existentes.

### Dinosaurios
- `dinosaur.gd`: punto de entrada de la escena, inicialización y ciclo físico.
- `dinosaur_core.gd`: estado común, datos exportados, señales, referencias compartidas y API estable.
- `dinosaur_movement.gd`: navegación, desplazamiento, giros y equilibrio.
- `dinosaur_health.gd`: vida, daño localizado, cojera y muerte.
- `dinosaur_ecology.gd`: hambre, alimentación, pastoreo, descanso y memoria ecológica.
- `dinosaur_targeting.gd`: selección de objetivos, territorio, manadas y respuesta a sonidos.
- `dinosaur_ai.gd`: máquina de estados, acecho, búsqueda y combate.
- `dinosaur_debug.gd`: etiquetas, rutas y visualización F3.
- `dinosaur_rig_base.gd` + `dinosaur_locomotion.gd`: creación del rig procedural, IK, pasos, mandíbula, cola y hitboxes.

### Jugador y equipo
- `player_controller.gd`: coordinador de la escena del jugador.
- `player_core.gd`: propiedades, señales y referencias compartidas.
- `player_movement.gd`, `player_swimming.gd` y `player_survival.gd`: locomoción terrestre, natación y supervivencia.
- `player_arm_interaction.gd`: ciclo de vida e inputs del brazo.
- `player_arm_core.gd`, `player_arm_grab.gd`, `player_arm_equipment.gd` y `player_arm_visuals.gd`: estado común, agarre físico, equipo y representación visual.
- `scripts/weapons/`: comportamiento de armas y objetivos, separado del controlador del jugador.

### Mundo y laboratorio
- `island.gd`: composición de la escena de Isla Bruma.
- `island_core.gd`, `island_environment.gd`, `island_population.gd` e `island_runtime.gd`: configuración, entorno, navegación/población e interfaz/actualización.
- `island_terrain.gd`, `island_foliage.gd` e `island_map.gd`: terreno, vegetación y mapa como sistemas especializados.
- `fase9_lab.gd`: coordinador del laboratorio. Sus capas separan configuración, construcción del entorno/agua, población y controles.

### Contratos de mantenimiento
- Los nombres públicos usados por escenas, armas y pruebas se conservan en los scripts de entrada o en la API heredada de `DinosaurCore`.
- Los datos por especie siguen viviendo en recursos `.tres`; los scripts no deben guardar parámetros únicos de una especie.
- Los cambios entre módulos deben usar métodos tipados o señales; evitar búsquedas de nodos por nombre cuando exista una referencia estable.
- Mantener los coordinadores pequeños. Como guía, revisar cualquier módulo que supere aproximadamente 300 líneas y dividirlo solo cuando tenga más de una responsabilidad real.
- Cada modificación debe pasar `python tests/test_project.py` y, con Godot 4.8 instalado, `tests/run_all.ps1`. La prueba estática no sustituye la importación del motor ni las pruebas en ejecución.

### Sistemas preservados
Movimiento del jugador (carrera, salto, agachado), brazo e interacción con objetos físicos, los elementos interactivos de las fases previas, IA de percepción, caza en manada, olfato/rastro de sangre, búsqueda, hambre, alimentación, huida y recuperación.

### Ajustar un dinosaurio
Usa una instancia de `scenes/creatures/dinosaur.tscn` con una ficha `resources/dinosaurs/*.tres`. En el Inspector del dinosaurio están `weighted_turns`, `balance_enabled` y `advanced_ecology` para aislar los nuevos sistemas. La geometría del rig se genera al ejecutar el proyecto; su vista estática en el editor todavía muestra el modelo de prototipo anterior.

## Pruebas
Ejecuta las pruebas desde la raíz del proyecto. El motor tiene que estar en PATH o usar la ruta completa a su ejecutable de consola.

```powershell
godot --headless --editor --import --path . --quit
python tests/test_project.py
godot --headless --fixed-fps 60 --path . --script res://tests/island_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/locomotion_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/ecology_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/equipment_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/injury_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/ai_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/dinosaur_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/arm_physics_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/weapons_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/runtime_smoke_test.gd
```
También puedes usar `tests/run_all.ps1` (consulta la ayuda con `Get-Help`).

## Límites del prototipo
- Son animaciones procedurales y mallas low-poly propias, no modelos finales con piel esquelética ni simulación de músculos.
- Los pies muestrean suelo estático; no se anclan a plataformas móviles. La colisión corporal sigue siendo una cápsula y las zonas de daño heredadas son aproximadas.
- Caídas y recuperación son poses controladas por parámetros; no son ragdoll físico de cuerpo completo. La cola no aplica impactos físicos.
- El ajuste visual de la animación a máxima velocidad y la prueba gráfica con Vulkan en Windows quedan para una prueba jugada.

- El ajuste visual de la inspección de la espalda y la escucha de los efectos en altavoces quedan pendientes de comprobación con interfaz gráfica local. El inventario, la creación del emisor 3D y los eventos de ruido sí se comprobaron sin pantalla; el mezclador audible solo se activa en ejecución con pantalla.

- La escena de isla y la colisión se comprobaron sin pantalla; el acabado gráfico de los materiales, el rendimiento medido y el audio audible quedan para ejecución real en Windows.


## Fase 9: natación y ecosistema de especies
- Natación del jugador: movimiento horizontal con aceleración y resistencia, flotación estabilizada por resorte, brazada procedural en primera persona, Espacio para subir y Ctrl para bucear. La inmersión se limita al lecho calculado del terreno; al salir del agua se recuperan la gravedad y la locomoción terrestre.
- Carnívoros: dos velociraptores en manada y un ejemplar norteño solitario, dilofosaurios en pareja, Allosaurus en pareja y T. rex solitario. Cada ficha define velocidad, sentidos, hambre, alcance, daño, estilo de ataque y especies que puede cazar. La caza de herbívoros se activa cuando el hambre supera el umbral configurado; la lista de presas evita que un depredador elija a otro carnívoro como alimento.
- Herbívoros: Parasaurolophus y Gallimimus huidizos en manada; Triceratops territorial con embestida; Stegosaurus territorial con barrido de cola; Ankylosaurus blindado territorial con golpe de maza caudal y defensa en pareja. Los defensores atacan carnívoros que invaden su área, mientras las especies huidizas priorizan escapar.
- Los herbívoros territoriales reaccionan a carnívoros que invaden su área; los huidizos huyen y pueden emitir llamadas de alarma. Los carnívoros cercanos investigan esas llamadas.
- Las manadas intentan mantener cohesión, los miembros separados regresan junto al líder y los compañeros responden a las alertas.
- El hambre de herbívoros activa el pastoreo; los carnívoros conservan la alimentación de cadáveres y presas del sistema anterior.
- Las siluetas procedurales se distinguen mediante tamaño corporal, crestas, cuernos, gola, placas, armadura y cola. Los cuadrúpedos tienen dos extremidades delanteras animadas de forma procedural; estas todavía no usan IK de apoyo completo.
- La escena principal contiene dieciocho ejemplares de nueve especies. F3 conserva la depuración de IA, objetivos y estados.

### Controles de natación
- WASD: desplazamiento en el agua.
- Shift: nado rápido.
- Espacio: subir hacia la superficie.
- Ctrl: bucear hasta el fondo.
- En tierra, Espacio y Ctrl conservan salto y agacharse.

### Validación Fase 9
Ejecuta `tests/run_all.ps1` con Godot 4.8. Incluye las pruebas de regresión anteriores, `swimming_test.gd`, `species_ai_test.gd` y `lab_test.gd`. La natación, la selección de presas y el combate territorial deben comprobarse en el motor; la prueba estática por sí sola no sustituye esa ejecución.

## Corrección de compatibilidad Godot 4.8
- En `scripts/creatures/dinosaur_locomotion.gd`, los elementos cónicos decorativos usan `CylinderMesh` (con radio superior pequeño) porque Godot 4.8 no incorpora una clase `ConeMesh`.
- `tests/test_project.py` incluye una comprobación para evitar que la clase inválida vuelva a introducirse.


## Registro de errores (diagnóstico)
- El proyecto guarda errores, advertencias, errores de GDScript, salida de consola y trazas de llamadas en `user://logs/godot.log`.
- Pulsa **F11** durante el juego para abrir la carpeta de registros en Windows.
- El autoload `Diagnostics` permite etiquetar mensajes por módulo con `log_info`, `log_warning` y `log_error`.
- Consulta `docs/guias/GUIA_REGISTROS.md` para encontrar y compartir el archivo; `tools/recopilar_logs.ps1` crea un ZIP con los registros.
- Ejecuta `godot --headless --path . --script res://tests/diagnostics_test.gd` para comprobar el sistema de registros.

## Corrección de carga de dinosaurios (Fase 9.1.1)

Si estás actualizando sobre una copia anterior, cierra Godot antes de sustituir los archivos. Puedes borrar únicamente la carpeta de caché `.godot` dentro del proyecto para que Godot 4.8 reconstruya su registro de clases y recursos al abrirlo de nuevo. No borres `scenes`, `scripts`, `resources`, `audio` ni `tests`.

La corrección elimina las referencias circulares de tipos entre `DinosaurCore`, `DinosaurLocomotion`, `DinosaurRigBase` y `DinosaurData`; también evita que la población de la isla o el laboratorio intente asignar propiedades a una instancia nula. La prueba dedicada `tests/dinosaur_loading_test.gd` se ejecuta desde `tests/run_all.ps1`.


## Fase 9.1.2

Corrección de advertencias de variables privadas y dependencias entre módulos. Validada con Godot 4.8: 64 scripts y 16 pruebas automatizadas sin mensajes de error/advertencia. Ver [informe de validación](../validacion/historico/VALIDACION_FASE9_1_2.md).

## Fase 10.2: IA dinámica
F5 abre Isla Bruma con nueva IA. Abre scenes/fase10_ai_lab.tscn y pulsa F6 para el laboratorio específico. El laboratorio 10.1 y escenas anteriores continúan disponibles. Consulta docs/historial/fase_10/FASE_10_2_NOTAS.md para los controles, notas de comportamiento y límites.
