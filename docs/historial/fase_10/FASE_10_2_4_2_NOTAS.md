# Fase 10.2.4.2 — Represalia en juego real

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.


Parche incremental basado en 10.2.4.1 y el commit de usuario `cf12158f`. No modifica escenas, perfiles oficiales, físicas de agarre, equipo virtual, acciones del jugador, supervivencia, colisiones, audio ni renderer.

## IA
- Presencia y daño son estímulos distintos. El autor válido de un daño puede recordarse a una distancia mayor que la zona territorial, sin que eso conceda visión.
- Al recibir daño, se registra el radio de respuesta de ese agresor. El techo se obtiene del radio de liberación, la distancia defensiva y la vista de la especie. No se cambia el radio de amenaza pasiva.
- La IA solo elige o se aproxima al agresor con visión confirmada y altura navegable. El ataque físico conserva el alcance original. El desplazamiento puede ser mayor solo durante una represalia y conserva los límites del perfil.
- La preparación de advertencia por daño real no excede 0.35 s, sin eliminar el enfriamiento físico. No se renueva el presupuesto del conflicto con cada impacto.
- Terminar el conflicto, perder el objetivo o expirar la memoria limpia el radio. F3 muestra el motivo, el agresor, la memoria y el límite; no se añaden mensajes por fotograma al registro.
- Los herbívoros huidizos y dinosaurios gravemente heridos pueden retirarse. Daño lejano, agente oculto, ruta bloqueada y alejamiento no garantizan una respuesta física.

## Validación manual
En tu partida normal, F3 permite verificar la vida y la identificación del agresor tras un evento de daño. Para un defensor saludable y con visión, confirma la transición THREATEN a ATTACK y el avance; comprueba también que el conflicto termina al retirarte. Un THREATEN breve entre ataques sigue siendo normal.

Regresión automatizada en el patio con equipo original virtual: `python tests/run_qa.py --godot godot --suite retaliation_gameplay_test`. Comprueba raptor, triceratops y tiranosaurio. No sustituye la comprobación gráfica en Windows.

[Auditoría](../../auditorias/AUDITORIA_FASE_10_2_4_2.md)
