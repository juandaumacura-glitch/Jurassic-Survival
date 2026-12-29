# Validación de la Fase 8 - Isla Bruma

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../README.md) para los resúmenes disponibles.


Motor: Godot 4.8 stable (6b1d9928d), Linux, ejecución sin pantalla a 60 FPS fijos.
Se verificaron física, navegación, cobertura, mapa, densidad y lógica; no se verificó el render de Vulkan en Windows ni se midieron los FPS reales.

## Resultados

### runtime_smoke_test: correcta (1 comprobaciones)

~~~text
OK: prueba de humo de Fase 3 superada: escena, brazo, rayo, agarre, suelta y lanzamiento.
~~~

### arm_physics_test: correcta (9 comprobaciones)

~~~text
OK    2 kg: agarrar
OK    2 kg: sostenido a 0.00 m del punto de sujeción
OK    10 kg: agarrar
OK    10 kg: sostenido a 0.00 m del punto de sujeción
OK    20 kg: agarrar
OK    20 kg: sostenido a 0.00 m del punto de sujeción
OK    35 kg: agarrar
OK    35 kg: sostenido a 0.00 m del punto de sujeción
OK    objeto atrapado tras una pared: se suelta
Fallos: 0
~~~

### weapons_test: correcta (20 comprobaciones)

~~~text
OK    armas apoyadas en la mesa
OK    agarrar el rifle desde la mesa
OK    agarrar el rifle
OK    cañón orientado al frente (5.4 grados)
OK    HUD: Rifle: 12 balas
OK    cadencia: dos clics seguidos gastan una bala
OK    disparo daña el blanco (vida 60)
OK    disparo apuntando (vida 20)
OK    sin munición no dispara
OK    soltar el rifle no empuja al jugador
OK    volver a agarrar el rifle
OK    lanzar libera el arma
OK    lejos del jugador vuelve a chocar
OK    agarrar el garrote
OK    sostenerlo en reposo no hace daño
OK    un golpe daña una sola vez (vida 65)
OK    el garrote sigue en la mano tras golpear
OK    fuera de alcance no golpea
OK    soltar
OK    HUD vacío sin arma
Fallos: 0
~~~

### dinosaur_test: correcta (37 comprobaciones)

~~~text
OK    deambula (133 m en 2 min)
OK    no se aleja de su zona (máx. 8.1 m)
OK    no se hunde ni flota
OK    gira sin saltos (máx. 4.0 rad/s)
OK    camina hacia donde mira (desvío máx. 1 grados)
OK    sin estímulos no cambia de estado
OK    no ve a través de la pared
OK    no ve a 23 m
OK    no ve a su espalda
OK    ve al jugador y amenaza primero
OK    después ataca
OK    alcanza y muerde (4 mordiscos)
OK    respeta la pausa entre mordiscos
OK    no se mete dentro del jugador (1.00 m)
OK    al morir el jugador reaparece y el dinosaurio deja de atacar (WANDER)
OK    no oye fuera del radio del ruido
OK    oye y va a investigar
OK    llega al ruido (0.7 m)
OK    se rinde y vuelve a deambular
OK    rodea la pared hasta x=8 (7.7 s)
OK    rodea la pared hasta x=6 (7.0 s)
OK    rodea la pared hasta x=11 (6.8 s)
OK    con poca vida huye
OK    se aleja (8 -> 21 m)
OK    se calma
OK    no vuelve a atacar enseguida
OK    sale de la esquina (11 m)
OK    muerto no se mueve ni reacciona
OK    la cabeza recibe disparos
OK    un disparo real quita 40 (vida 40)
OK    agarrar el garrote frente al dinosaurio
OK    un golpe de garrote cuenta una vez (vida 85)
OK    el ruido del objeto lo distrae (INVESTIGATE)
OK    jugador en alto: lo sigue encarando (ATTACK, 1.6 m)
OK    estrés: posición siempre válida
OK    estrés: nunca atascado (peor caso 1 s)
OK    estrés: sin parpadeo de estados (50 cambios, 0 rápidos)
Fallos: 0
~~~

### ai_test: correcta (15 comprobaciones)

~~~text
OK    el raptor acecha primero
OK    y después ataca
OK    si te pierde, busca
OK    y termina rindiéndose
OK    huele la sangre
OK    sigue el rastro
OK    la manada se avisa
OK    el herbívoro huye del raptor
OK    el raptor hambriento lo caza
OK    y se lo come
OK    comer quita el hambre (97 -> 0)
OK    come la carne que dejas
OK    herido y en calma, descansa
OK    y se recupera
OK    cinco minutos con todos a la vez sin errores de posición
Fallos: 0
~~~

### locomotion_test: correcta (24 comprobaciones)

~~~text
OK    rig articulado creado
OK    pie apoyado a la altura del suelo
OK    pie quieto en coordenadas mundiales
OK    camina alternando apoyos (27 pasos)
OK    apoyos sin deslizamiento mientras están plantados
OK    giro limitado y continuo (0.72 rad/s)
OK    detecta pendiente y alturas distintas
OK    normal de pendiente válida
OK    los dos pies se ajustan al suelo elevado
OK    cola segmentada compensa el giro
OK    mandíbula abierta antes del impacto
OK    cierre de mordida
OK    tropiezo solicitado
OK    no muerde mientras tropieza
OK    recupera equilibrio
OK    caída solicitada
OK    caída con inclinación visible
OK    transición a levantarse
OK    vuelve a caminar tras levantarse
OK    una caída desde altura activa pérdida de equilibrio
OK    F3 muestra geometría de depuración
OK    muerte con caída procedural
OK    pose final finita
OK    noche reduce la visibilidad
Fallos: 0
~~~

### ecology_test: correcta (9 comprobaciones)

~~~text
OK    ecología activa en la escena jugable
OK    manada elige líder
OK    personalidad individual estable según nombre
OK    memoria de encuentro peligroso
OK    liderazgo pasa a compañero más sano
OK    correr consume resistencia
OK    al parar recupera resistencia
OK    líder muerto no sigue dirigiendo
OK    90 segundos simulados en la escena Fase 7: posiciones y poses válidas
Fallos: 0
~~~

### equipment_test: correcta (42 comprobaciones)

~~~text
OK    F7 activa demostración de cojera sin dañar vida
OK    F7 desactiva cojera de demostración
OK    efectos distintos en los dos equipos de pulsos
OK    tercer objeto nuevo disponible
OK    agarra el pulsor usando el rayo de interacción
OK    uso del pulsor emite audio 3D y consume recurso de juego
OK    nodo de audio espacial con recurso válido
OK    carnívoro cercano investiga incluso si estaba calmado
OK    carnívoro fuera del radio no reacciona
OK    herbívoro cercano huye del sonido fuerte
OK    tecla Q vinculada al intercambio
OK    Q guarda el arma real en la espalda
OK    guardada sin colisiones ni física activa
OK    arma guardada no se usa
OK    arma física visible sigue al soporte
OK    puede recoger otra sin perder la de la espalda
OK    una en mano y otra en espalda simultáneamente
OK    Q intercambia ambas posiciones
OK    intercambio conserva identidad y recursos
OK    recuperar restaura la física original
OK    intercambio consecutivo 1
OK    intercambio consecutivo 2
OK    intercambio consecutivo 3
OK    intercambio consecutivo 4
OK    intercambio consecutivo 5
OK    intercambio consecutivo 6
OK    intercambio consecutivo 7
OK    intercambio consecutivo 8
OK    intercambio consecutivo 9
OK    intercambio consecutivo 10
OK    intercambio consecutivo 11
OK    intercambio consecutivo 12
OK    ningún arma duplicada o perdida
OK    tecla F10 vinculada a inspección
OK    F10 cámara de inspección
OK    equipo sigue al cuerpo al girar y agacharse
OK    F10 vuelve a primera persona
OK    tecla X vinculada a soltar espalda
OK    X suelta espalda sin afectar mano
OK    objeto de espalda devuelve física al mundo
OK    recoge la nueva barra
OK    objeto de golpe reproduce su sonido
Fallos: 0
~~~

### injury_test: correcta (14 comprobaciones)

~~~text
OK    dos zonas animadas por pata
OK    dinosaurio sano camina
OK    rayo alcanza zona de pierna izquierda animada
OK    daño localizado solo en la izquierda
OK    daño general contado una sola vez
OK    lesión reduce capacidad de marcha
OK    marcha herida realmente más lenta (1.80 -> 1.25)
OK    cojera asimétrica: paso lesionado corto y lento
OK    un golpe corporal no daña automáticamente la otra pata
OK    rayo normal del juego detecta miembro derecho
OK    lesiones en ambas patas se acumulan
OK    descanso recupera lentamente el miembro
OK    F3 informa las lesiones individuales
OK    cadáver desactiva zonas de daño de patas
Fallos: 0
~~~

### island_test: correcta (29 comprobaciones)

~~~text
Jurassic Survival Fase 8 — Isla Bruma. { "trees": 283, "rocks": 70, "bushes": 220, "ferns": 327, "grass": 1116, "instances": 3183, "batches": 274 } | generación 3434 ms
OK    malla de terreno y geometría terrestre generadas
OK    jugador aparece sobre la colisión correcta
OK    colisión reproduce la pendiente
OK    relieve diferenciado: mirador y cuenca de laguna
OK    malla de navegación con 3299 polígonos
OK    ruta transitable hasta Campamento
OK    ruta transitable hasta Bosque
OK    ruta transitable hasta Laguna
OK    ruta transitable hasta Mirador
OK    ruta transitable hasta Cabo norte
OK    la navegación excluye un tronco (despeje 1.21 m)
OK    vegetación tropical y arbustos distribuidos
OK    instancias agrupadas en lotes espaciales
OK    el rayo de percepción reconoce un arbusto real
OK    el claro no bloquea la vista por follaje
OK    carnívoro reconoce al jugador en claro
OK    la cobertura interrumpe la visión completa
OK    la visión regresa al retirar cobertura
OK    marcha del jugador sobre terreno natural
OK    agua poco profunda reduce velocidad
OK    agua profunda regresa al último punto seco
OK    F2 abre mapa de altura real
OK    F9 alterna ciclo ambiental
OK    cinco opciones de equipo conservadas en campamento
OK    siete dinosaurios pueblan la isla
OK    30 segundos simulados de ecosistema sin posiciones inválidas ni caída al mar
Jurassic Survival Fase 8 — Isla Bruma. { "trees": 218, "rocks": 44, "bushes": 121, "ferns": 181, "grass": 658, "instances": 2014, "batches": 253 } | generación 3444 ms
OK    ajuste de densidad reduce instancias (3183 -> 2014)
OK    semilla conserva terreno aunque cambie densidad
OK    modo de menor densidad mantiene física y navegación
Fallos: 0
~~~

### Prueba estática: correcta

OK: pruebas estáticas de Fase 8 superadas.
NOTA: ejecuta también el test de humo con Godot 4.8 para validar la escena y la física en tiempo real.

### Escena principal: correcta

Arranque y 240 fotogramas de simulación sin errores registrados.
