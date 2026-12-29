# Fase 10.2.3 — Banco propio de desarrollo

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.


Base: Fase 10.2.2 de GitHub (a7115ac20374db9f8fe45631571ce02963f67711). No se modifica el balance original de las nueve fichas, ni se añaden dependencias/plugins.

## Acceso

- F5: partida normal, sin panel de desarrollo ni coste de telemetría.
- Abre `scenes/fase10_dev_lab.tscn` y pulsa F6. F1 abre/cierra el banco; se abre pausado. Pulsa **Simular** para ver la IA mientras el jugador no recibe controles, y **Pausar** para inspeccionarla.
- Abre `scenes/fase10_dev_island.tscn` y pulsa F6 para observar la isla original (sin aplicación de perfiles). En ambos casos F11 sigue siendo el acceso al registro de Godot.
- En el laboratorio se conservan F12 y los escenarios 1–8, 9/0, R/T del laboratorio anterior cuando el panel está cerrado. El panel es un entorno de diagnóstico, no un menú del juego.

## Herramientas

1. **IA en vivo:** actor seleccionado, especie, estado y duración, intención, prioridad, motivo, objetivo y relación tipada, visión, memoria, salud, hambre, resistencia, manada, búsqueda, persecución, ruta y fallos. Muestreo a 4 Hz.
2. **Transiciones:** historial de hasta 100 eventos reales de la señal de estado y alertas de posible bloqueo. Los actores retirados se eliminan del selector y del detector. Los tiempos son aproximados, no marcas de tiempo forenses.
3. **Perfiles:** nueve fichas clonadas, 22 parámetros numéricos, tres indicadores de conducta y lista de presas. Se validan intervalos y la relación ataque ≤ aviso < liberación. Probar recrea el actor principal en escenario 1, con la copia antes de inicializar rig, sentidos y personalidad. Otros actores continúan con sus fichas normales. Restaurar ficha descarta el borrador seleccionado; Actor original reinicia el patio original. Las teclas de escenarios posteriores pueden alterar hambre o caza, igual que en el laboratorio anterior.
4. **Relaciones:** nueve especies más jugador. Filas = observadores. C = caza posible; D = defensa posible. Se usa la política de elegibilidad de la IA, no una clasificación duplicada. Incluye el borrador activo. No predice una decisión: contexto, hambre, visión, distancia, daño, manada y cadáver modifican la conducta efectiva. En diagonal se consideran congéneres distintos no aliados.
5. **Bloqueo:** alerta pasiva si hay intento de movimiento, ruta activa, distancia restante y falta de desplazamiento o fallos de navegación. No se marca una pausa deliberada, caída, ataque en preparación, actor muerto o actor sin ruta. Es una heurística y puede necesitar ajuste; no aplica correcciones ni cambia IA.
6. **Rendimiento:** FPS, proceso/física en ms, medias y picos de 120 muestras (unos 30 s de simulación), memoria estática de Godot, nodos y draw calls. Sin muestras durante pausa; los FPS y draw calls instantáneos no son una medición del equipo Windows en ejecución headless.
7. **Pruebas/recursos:** lista de comandos; el juego no lanza ejecutables arbitrarios. Los borradores se exportan con nombres únicos a `user://jurassic_dev/profiles` (no en Git). Para incorporar uno al juego, abrirlo en el editor Godot, comparar cambios y revisar manualmente antes de sustituir una ficha oficial.

## Regresiones y recursos

Desde la raíz, con Python 3 y Godot 4.8 (en Windows usa el ejecutable de consola):

```
python tests/run_qa.py --godot godot --jobs 2
python tests/run_qa.py --godot godot --group ia
python tests/run_qa.py --godot godot --group desarrollo
python tests/run_qa.py --list
python tests/run_strict.py --godot godot
python tools/audit_assets.py
python tools/audit_assets.py --json
```

El nuevo runner importa y valida una copia temporal, separa los datos de usuario por prueba, aplica timeout, registra salida y marca los errores/advertencias como fallo. Conserva el runner PowerShell anterior como catálogo de suites. Los registros están en `test_reports/qa_*/`, ignorados por Git. El informe JSON identifica cualquier prueba omitida si falla la importación.

`tools/audit_assets.py` enumera los archivos externos conocidos, tamaño, SHA-256, importación y duplicados por contenido, sin mover ni borrar nada. No valida licencias ni la calidad del modelo. Para futuros recursos: documentar autor/licencia y origen, probar escala/colisión/LOD/materiales en escena separada, importar en Godot 4.8, comprobar regresiones y luego integrar incrementalmente.

## Límites
La interfaz y la navegación se prueban con Godot headless. Aún falta confirmar en Windows/Intel UHD el aspecto de paneles, ratón, teclas y rendimiento Vulkan real, incluida la sobrecarga de monitorización. No se implementa un editor de modelos 3D ni un sistema de guardado; los borradores son recursos editables, no partidas.
