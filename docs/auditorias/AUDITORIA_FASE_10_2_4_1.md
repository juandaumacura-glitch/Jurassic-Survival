# Auditoría puntual 10.2.4.1 — THREATEN y daño confirmado

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.

Fecha: 2026-12-29. Base Git: ef4e041f31c30e34ed70324f2e0dc4c89b6e5fe9.

## Hallazgo y reproducción
- Alto: en `defense_behavior.gd`, iniciar y conservar ATTACK siempre exigía el radio de ataque pasivo. Recibir daño con autor confirmado durante THREATEN registraba al agresor, sin modificar dicho umbral. En la prueba de base, el raptor saciado no avanzaba ni mordía tras daño; el Triceratops tampoco reconocía al agresor a 8.5 m. La primera versión de la regresión observó 5 fallos en 26 comprobaciones.
- Medio: la selección de un nuevo agresor en conflicto activo también exigía el radio pasivo; cambiar de objetivo reiniciaba origen y tiempo. Se amplía la reconsideración sin renovar ambos límites.
- El cambio se limita a cuatro módulos de IA/salud. No modifica perfiles, controladores, escena, recursos, físicas, UID preexistentes ni ajustes del motor.

## Validaciones realizadas
- Motor local: Godot 4.8.stable.official.6b1d9928d (headless).
- Nueva suite: 32 comprobaciones superadas, 0 fallos. Raptor saciado y Triceratops territorial: advertencia pasiva, daño de autor desconocido, reconocimiento, escalada, ataque físico real, conservación del hambre y fin del conflicto. También agresor oculto, cambio a nuevo agresor, preservación de presupuesto/origen, impactos reiterados, heridas graves y limpieza de actores.
- Validación estricta: 96 scripts, 0 inválidos, importación correcta y 42 categorías elevadas a error temporalmente sin cambiar configuración oficial.
- Se conservan las pruebas anteriores; la nueva suite se integra a los runners de Windows y Python y a las comprobaciones estáticas.
- QA integral en copia aislada: 31/31 comprobaciones (importación, estática y 29 suites GDScript), incluido estrés, ecosistema, supervivencia y laboratorio. No se detectaron errores ni advertencias en sus registros.

## Límites y decisiones
- El radio ampliado no es un alcance de daño: el ataque físico original exige proximidad, orientación, visión y preparación.
- Se conserva el mínimo histórico de 8 m al registrar al agresor y el radio mayor cuando corresponda. Un autor registrado no es necesariamente visible.
- En la primera ejecución posterior al cambio se observó que un Triceratops podía iniciar ATTACK a 8.5 m y abandonar por el límite de desplazamiento antes de alcanzar al intruso. Es una restricción existente intencional, no se amplió: la prueba final verifica la transición a esa distancia y el daño real al regresar al intervalo pasivo de 5.5 m.
- THREATEN sigue siendo normal durante advertencias y enfriamiento; no se obliga a atacar a un actor oculto, retirado o aliado ni a huir de forma indefinida.
- Pendientes: prueba manual interactiva de las nueve especies en Windows/Intel UHD con Vulkan, y ajuste del comportamiento en la isla si se reportan casos concretos. Headless verifica lógica y física simulada, no sustituye una sesión gráfica ni garantiza ausencia de bugs.
