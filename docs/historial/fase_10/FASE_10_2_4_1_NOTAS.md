# Fase 10.2.4.1 — Corrección de THREATEN y represalias

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.


Parche incremental sobre 10.2.4. No se modifican las escenas, recursos oficiales de especies, físicas, controles, equipo ni renderizador.

## Comportamiento
- Intruso pasivo: mantiene advertencia entre radios de aviso y ataque. Solo escala al entrar al radio de ataque pasivo.
- Agresor confirmado: puede aproximarse y atacar dentro del radio de liberación del perfil; requiere visión y preparación de ataque. El golpe no concede visión, no cambia el hambre ni convierte la defensa en caza.
- Se respetan alcance físico del golpe, presupuesto, origen, altura, navegación, enfriamiento, resistencia y huida por heridas. Alejarse o perder visión termina el conflicto; recibir daño lejano no obliga a perseguirlo.
- Otro agresor confirmado visible puede sustituir al intruso actual sin reiniciar presupuesto ni origen. Las relaciones de manada siguen aplicándose.
- `THREATEN` entre golpes durante el enfriamiento sigue siendo normal.

## Prueba manual (Windows)
Abre `scenes/fase10_ai_lab.tscn` y ejecuta F6: 9 prepara raptor saciado; 0 prepara herbívoro territorial. Observa cambios de estado e intención con F3. Como intruso pasivo, permanece dentro del aviso sin acercarte más; después provoca un evento de daño dentro de la zona defensiva y observa que intenta responder. Retrocede fuera del radio de liberación, verifica que termina el conflicto; prueba también con un obstáculo entre ambos. No esperes represalia a cualquier distancia o cuando deba huir.

Prueba automatizada: `python tests/run_qa.py --godot godot --suite defensive_retaliation_test`.
Resultados y alcance: [auditoría](../../auditorias/AUDITORIA_FASE_10_2_4_1.md).
