# Fase 10.2.1 — IA defensiva y estabilidad de transiciones

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.

Base: JurassicSurvival_Fase10_2_IA_Dinamica.zip, confirmada por el usuario. No se reconstruyó el proyecto. Se modificó una copia de la Fase 10.2 y se conservó el ZIP anterior.

## Comportamiento
- HUNT: hambre, dieta, riesgo, objetivo visible y memoria limitada; puede acechar o perseguir y buscar tras perder contacto. La saciedad puede detener la caza o convertirla en defensa personal si sigue existiendo una intrusión.
- DEFEND: elegibilidad independiente del hambre o de la habilitación de caza humana. El carnívoro saciado puede advertir y atacar a un jugador o rival próximo; los herbívoros territoriales hacen lo mismo ante humanos y depredadores. No se considera alimento al agresor por el mero hecho de defenderse.
- THREATEN: avisa mediante orientación y postura de amenaza. Si el intruso está demasiado cerca y transcurre la advertencia, puede atacar. Si se retira, se deja de atacar; si sale del radio de liberación, se abandona la defensa. No se busca a un intruso defensivo oculto.
- Un depredador dominante puede provocar retirada en lugar de combate; el compañero de la misma manada no se trata como invasor ordinario.
- COMPETE: mantiene el comportamiento previo de competencia por alimento. NONE: explora, investiga, descansa o regresa según la situación.
- La defensa no es inofensiva: el animal puede provocar heridas reales y repetir ataques mientras exista una intrusión. No implica invulnerabilidad del jugador.
- Los tiempos y distancias son parámetros de jugabilidad, por especie, sujetos a balance; no se pretende reproducir con exactitud la etología de animales extintos.
- Búsqueda, investigación, defensa y navegación cuentan con condiciones de salida, y se limpia el objetivo/intención al abandonar. Si el animal no progresa en su ruta, deja la acción sin teletransportarse. Podrá decidir una acción nueva más tarde.

## Pruebas manuales sugeridas
1. Extraer todo el ZIP en otra carpeta e importar project.godot en Godot 4.8.
2. Abrir scenes/fase10_ai_lab.tscn y pulsar F6. F3 muestra intención, motivo y fallos de navegación.
3. Pulsar 9: raptor saciado. Acercarse de frente despacio, observar THREATEN / DEFEND, invadir espacio cercano y luego retroceder. Debe dejar de perseguir al abandonar su zona personal. No quedarse a su alcance: las mordidas causan daño.
4. Pulsar 0: Triceratops territorial. Repetir aproximación y retirada; el raptor está apartado.
5. Pulsar 1, después 8 y esperar: comprobación de pérdida visual y búsqueda. Pulsar 7 para ofrecer presa alternativa visible. Pulsar 3 para territorialidad/rivalidad/dominancia.
6. F12 reinicia el escenario. F11 abre el directorio de logs. Buscar líneas [JURASSIC][AI_LAB] y revisar las transiciones. F5 inicia la isla con la IA actual.
7. No cambiar el equilibrio de los animales para confirmar primero el comportamiento por defecto.

Los laboratorios antiguos y el de supervivencia conservan sus reglas anteriores. No se añaden modelos, animaciones esqueléticas ni audios nuevos en este parche lógico.
