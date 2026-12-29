# Auditoría 10.2.4.2 — Amenaza tras daño de juego real

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.

Fecha: 2026-12-29. Base main: cf12158fd9c0356470a5dd1ed462082752f7f636.

## Reproducción y causa raíz
El usuario confirmó que varios dinosaurios pierden vida al recibir daño y permanecen en THREATEN. La suite de la fase anterior introducía daño directamente y no incluía impactos a distancias mayores que el radio pasivo. Se reprodujo en Godot usando el equipo virtual del jugador, con su agarre y evento de daño, rayos del motor y recepción de vida. Antes del parche: 18 comprobaciones, 9 fallos. Raptor, Triceratops y T. rex perdían vida, pero el autor no se registraba fuera de la liberación pasiva. El raptor y el Triceratops llegaban a INVESTIGATE y luego THREATEN sin aproximarse ni ejecutar el ataque defensivo.

## Decisiones
- Registrar un autor válido hasta la distancia de reconocimiento del perfil, sin convertir una fuente desconocida o aliada en agresor.
- La respuesta registra un radio de conflicto distinto del radio pasivo, limitado por vista y distancia de defensa. Se conserva el presupuesto temporal; la aproximación utiliza un desplazamiento acotado por los parámetros del perfil. La distancia capturada se puede actualizar con daño confirmado, nunca superar el límite por especie.
- Sin visión confirmada, no hay selección nueva ni ataque físico. Conserva memoria limitada, elevación y navegación, enfriamiento, resistencia, huida, hambre y relaciones. Si el agresor se aleja, el conflicto termina. El radio no es un alcance físico de daño.
- F3 ayuda a distinguir advertencia pasiva, preparación y enfriamiento de una represalia, con identidad y radio asociado, sin nueva telemetría continua por consola.
- Se respetó la modificación independiente del usuario en tests/injury_test.gd (commit cf12158f). Sin force push ni eliminación de archivos, y sin cambios en project.godot, escenas, perfiles ni equipo.

## Validación efectiva
- Godot 4.8.stable.official.6b1d9928d headless.
- Nueva integración: 37 comprobaciones, 0 fallos. Comprueba advertencia pasiva previa, pérdida de vida por circuito virtual real, registro del autor, transición a ATTACK, aproximación y daño físico al jugador, intención DEFEND sin cambiar hambre y salida/limpieza. Tres especies, cuatro escenarios. El equipo permanece sostenido durante la respuesta.
- Regresión previa de defensa: 32/32 comprobaciones, incluidas pérdida de visión, daño desconocido, cambio de agresor, impactos repetidos, huida y limpieza.
- Importación/validación estricta: 97 scripts, 0 inválidos, 42 categorías de advertencias elevadas temporalmente a error.
- QA integral: 32/32 comprobaciones (importación, auditoría estática y 30 suites GDScript), sin errores ni advertencias reportados por el runner; incluido estrés y prueba injury_test.gd actualizada por el usuario.

## Limitaciones
La prueba automatizada aísla actores y utiliza posiciones controladas en el laboratorio; no es una sesión gráfica de usuario. La isla completa, balance, distintos obstáculos y rendimiento en Windows/Vulkan requieren validación manual. No se garantiza que un agresor fuera del límite de respuesta, detrás de obstáculos o ante un animal que deba retirarse reciba un ataque. THREATEN breve durante preparación/enfriamiento sigue siendo válido.
