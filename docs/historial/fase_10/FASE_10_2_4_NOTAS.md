# Fase 10.2.4 — Consolidación del núcleo

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.


Base: Fase 10.2.3, commit e04fd72449e2873389b0e903290e288a5f59e0be. Correcciones pequeñas guiadas por pruebas; ninguna mecánica, especie, escena, configuración, ficha, recurso visual o sonoro nueva.

## Qué cambia

- **Consumo:** sólo los cadáveres activos del grupo food ofrecen carne; los trozos físicos respetan su existencia y pertenencia al grupo. Cantidades negativas, NaN e infinito se rechazan. Las fuentes agotadas dejan de ser alimento, las válidas continúan consumiéndose con la misma tasa.
- **Memoria:** un agresor muerto, retirado o aliado deja de representar represalia. El temporizador permanece para agresores válidos. Durante una búsqueda de caza se abandona un objetivo que pasó a ser aliado.
- **Huida y reposo:** una presa inválida no deja restos de intención ni referencia a comida. Al terminar la huida, el reposo parte sin objetivo, prioridad, tiempo de persecución ni búsqueda anterior. Conserva la causa de la retirada durante la huida, la duración y los mecanismos existentes.
- **Navegación:** al alcanzar la meta se limpian los contadores de esa ruta, manteniendo la caché y el intervalo de recálculo. No aumenta la frecuencia de consultas ni se añade teletransporte.
- **Telemetría:** si un actor sale del conjunto observado, se desconecta su señal; si vuelve se conecta una sola vez. No se cambian la UI ni el muestreo.
- **Supervivencia:** el daño letal ya no emite dos notificaciones del mismo respawn; el daño no letal sigue emitiendo una. La vida, heridas, penalizaciones y tiempos mantienen sus reglas.

## Cómo probar

F5: partida normal. F6 en `scenes/fase10_dev_lab.tscn`, F1 panel, F3 depuración, F12 reinicio, R/T escenario de manada. Buscar cambios de presa, sobrevivir una huida, observar liberación de objetivos y reactivar el panel. Probar consumo normal, muerte y reaparición. F11 para registros. No hay controles nuevos.

Desde la raíz del proyecto, con Python 3 y el ejecutable de Godot 4.8:

```
python tests/run_qa.py --godot godot --group nucleo
python tests/run_qa.py --godot godot --jobs 2
python tests/run_strict.py --godot godot
```

La nueva suite de núcleo incluye 32 comprobaciones, y el runner PowerShell también la ejecuta. Se mantienen todas las suites anteriores. La prueba reproduce deliberadamente estados inválidos mediante la API interna en un patio controlado, no afirma que cada caso ocurriera espontáneamente en una sesión jugable. Se preservan pruebas físicas, de combate y ecología ya existentes.

## Próximas fases (no implementadas)

- 10.2.5: consolidar arbitraje, duración/compromiso de decisiones, percepción y transiciones frente a estímulos simultáneos.
- 10.2.6: segunda revisión del jugador y ciclo de vida del agarre/colisiones.
- 10.2.7: optimización basada en medición; escalonar sólo cálculos cuya reducción no altere las decisiones observables.
- 10.2.8: verificación prolongada, medición real de Vulkan y regresiones antes del cuerpo físico de Fase 10.3.

No se garantiza inexistencia absoluta de fallos; la validación gráfica y el rendimiento en Windows/Intel UHD siguen pendientes.
