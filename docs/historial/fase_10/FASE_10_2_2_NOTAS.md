# Fase 10.2.2 — Reconocimiento inteligente de entidades

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.

Base: copia exacta de la Fase 10.2.1. Sin cambios de renderer, sistema de supervivencia, escenarios, física del brazo ni recursos gráficos o sonoros.

## Identidad y relación
- Identity describe la entidad: UNKNOWN, PLAYER, HERBIVORE, CARNIVORE, OMNIVORE o CORPSE. Los cuerpos vivos deben pertenecer al árbol y admitir ser objetivo; el nombre, el modelo y la pertenencia a un grupo no sustituyen su tipo.
- Relation describe su relación con el observador: SELF, ALLY, SAME_SPECIES, PLAYER, PREY, HERBIVORE, TERRITORIAL, PREDATOR, COMPETITOR, AGGRESSOR, CORPSE o UNKNOWN. No es una acción ni implica conocimiento visual ilimitado.
- Intent continúa separando HUNT, DEFEND, COMPETE y NONE. El herbívoro territorial no caza al jugador. El carnívoro saciado puede defenderse, pero no convierte un rival o aliado en alimento.
- Ser de la misma especie no implica ser compañero: el identificador de manada debe ser no vacío y coincidir además la especie. Cambiar de rival a aliado cancela la agresión.
- Huidizos: ante amenazas visibles eligen por proximidad y peligrosidad; el jugador no tiene prioridad automática.
- El daño transporta su emisor real cuando está disponible. Golpes desconocidos todavía informan a la IA de una dirección aproximada, no del jugador. El agresor cercano se considera para defensa con visión confirmada; recibir daño no revela la posición actual de alguien oculto.
- El consumo de carroña exige visibilidad inicial, objetivo muerto y carne restante; no se ataca a un cadáver ni se come a través de obstáculos. La pérdida de visibilidad tiene presupuesto breve. No se comen miembros de la misma especie/manada; carroña no herbívora deshabilitada por defecto, configurable con scavenge_carnivores.
- Navegación: las alturas no accesibles por malla dejan de ser objetivo de persecución. Las pendientes y regiones accesibles pueden seguir siendo seleccionadas. Las pausas de conflicto son independientes por objetivo.

## Laboratorio
Importa project.godot y abre scenes/fase10_ai_lab.tscn; F6. F5 sigue abriendo la isla.
- R: escenario 6, dos raptores saciados de la misma manada a corta distancia, jugador apartado.
- T: cambia al compañero entre aliado y rival. El panel debe mostrar ALLY o SAME_SPECIES; como rival puede advertir, como aliado cancela el conflicto activo. El escenario limita la marcha para observar la reacción.
- 9: raptor saciado. 0: Triceratops territorial. 1/7/8: caza, alternativa herida, ocultación. 3: territorialidad y rivalidad. 2/4/5/6: controles anteriores.
- F3 muestra especie, vida, hambre, objetivo, motivo, identidad/relación, intención y fallos de ruta. F11 abre logs y F12 recrea el escenario.

## Advertencias y reproducción
`_cover_goal` ahora pertenece a dinosaur_ecology.gd, que la calcula, lee y reinicia. No se ha ocultado la advertencia. Se dejan seis categorías de advertencias de variables elevadas a error en project.godot, para detectar errores nuevos al editar.
- `python tests/test_project.py`: revisión estática de rutas, módulos, sintaxis estructural y registros de pruebas.
- `python tests/run_strict.py --godot godot`: crea una copia temporal, activa 42 categorías habilitadas de Godot 4.8 como error, importa y valida los scripts. El proyecto original no se altera por esta prueba. Produce registros en test_reports/.
- PowerShell: `powershell -ExecutionPolicy Bypass -File tests/run_all.ps1 -Godot godot` (o ruta al ejecutable Godot 4.8). Ejecuta todas las suites.
- Los registros de la validación realizada para esta entrega están en docs/validacion/validacion_fase10_2_2/.

## Límites
IA de juego, no simulación biológica exacta. Visión por rayos y cápsulas físicas, sin un sistema anatómico/esquelético nuevo; las distancias, prioridad de peligro y tiempos son parámetros ajustables. La prueba de matriz valida reglas dirigidas de los nueve perfiles, no simula físicamente todos los combates posibles ni cubre cada situación del ecosistema. La prueba headless no sustituye una sesión Windows/Vulkan, la comprobación de FPS ni la revisión visual/audio.
