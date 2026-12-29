# Auditoría de estabilidad — Jurassic Survival 9.1.3

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.


**Base:** JurassicSurvival_Fase9_1_2_Corregida.zip, versión que el jugador confirmó funcional.
SHA-256 base: 646ebbc50575576dd0f89cfbc38654911486d3d35d0a34f61342619db8022452.
**Entorno:** Godot 4.8.stable.official.6b1d9928d para Linux, sin pantalla, 60 pasos físicos/s simulados. Objetivo de distribución: Windows 10/11, Vulkan Forward+.

## Hallazgos y cambios

La nueva prueba de regresión reprodujo **6 aserciones fallidas en 4 problemas** sobre el código anterior. Sobre el código corregido pasó las 11 aserciones sin errores.

| Hallazgo | Causa | Corrección |
|---|---|---|
| F12 dejaba cadáveres con vida numérica restaurada | Estado DEAD bloquea _change; colisiones y grupos quedaban desactivados para el animal | En el laboratorio se recrea exclusivamente su población de prueba; se conservan F3, nombres, fichas y posiciones iniciales. No se reinicia la isla ni se duplican los actores. |
| Caída fuera del escenario | El jugador no tenía una red de seguridad en el eje vertical | Si cae por debajo de -20 metros se usa el respawn existente, con vida y protección de aparición; el laboratorio no queda bloqueado por una caída infinita. El umbral corresponde a los escenarios actuales. |
| F3 provocaba creación continua de recursos | Se creaba un ImmediateMesh por dinosaurio por cada actualización, incluso cuando la geometría anterior podía reutilizarse | Reutiliza la malla durante la sesión de depuración. No se altera su contenido. Es una mejora de asignaciones, no una medición de incremento de FPS. |
| Ascenso y buceo disponibles con movimiento deshabilitado | can_move solo bloqueaba el desplazamiento horizontal al nadar | La misma bandera bloquea las entradas verticales manuales; la flotación permanece activa. |

Los ajustes de control, las escenas, los modelos, la natación, las nueve especies, la IA de caza/territorio, los efectos, el equipo, el daño localizado, la generación de Isla Bruma y los puntos de entrada modulares se conservan. Se eliminaron los datos del antiguo reinicio parcial del laboratorio porque ya no se usan. No se introdujeron nuevos contenidos de juego.

## Arquitectura

- 48 scripts de producción; 18 suites GDScript; 66 scripts validados en total.
- Módulo de producción más largo: island_foliage.gd (293 líneas). El límite estático es 350.
- Controladores principales delgados; rutas de herencia, contratos, identificadores de clase y recursos comprobados. Las capas heredadas siguen siendo la arquitectura; no se ha migrado a componentes por nodos para no introducir una refactorización de alto riesgo.
- Se modificaron seis scripts de producción, dos pruebas nuevas y los scripts del ejecutor de pruebas. No se alteraron las fichas de especie, escenas ni recursos gráficos.

## Evidencia de prueba

Se ejecutaron las 16 suites originales antes del cambio. Todas pasaron; esto demuestra que las pruebas anteriores no cubrían los cuatro hallazgos.
Después de aplicar las correcciones se completaron las 18 suites (16 originales + 2 nuevas), las comprobaciones estáticas y una importación limpia. En los resultados finales no se detectaron errores, advertencias ni aserciones fallidas.
- audit_regression_test: muerte, reinicio múltiple, restauración de colisiones/grupos, F3 y conservación de su estado, entrada/salida real del Area3D, bloqueo de desplazamiento vertical y recuperación tras caída.
- audit_stress_test: 2.400 pasos en laboratorio con 10 animales y 2.400 en isla con 18; verifica posiciones, velocidades, salud, hambre, resistencia y apoyos, así como limpieza de actores al cerrar las escenas. Son 80 s simulados adicionales.
- Las pruebas heredadas también verifican comportamiento prolongado de IA (5 min simulados) y ecología (90 s simulados) en escenarios existentes.
- Evidencia por prueba disponible en auditoria_9_1_3/; código de retorno 0 y búsqueda de mensajes de error/advertencia/fallo. Los archivos de salida de una importación inicial usando una ruta de datos aislada mostraron dos errores del editor relacionados con la carpeta de snapshots y una imagen nula. Se conservó ese registro; una importación posterior desde copia limpia, sin esa configuración de entorno, salió 0 sin errores ni advertencias.

## Pendiente / límites de la auditoría

| Área | Estado |
|---|---|
| Compilación y módulos | Comprobados con el motor real; advertencias habilitadas durante la validación. |
| Navegación, locomoción, lesiones, IA y físicas | Pruebas automatizadas aprobadas; no cubren cada posición, combinación o duración posible. |
| Guardado y carga de partidas | Todavía no implementados: no pueden probarse. |
| Rendimiento | No se midieron FPS ni GPU en Windows/Vulkan. Los tiempos headless no equivalen a FPS del usuario. |
| Animaciones | Poses y apoyos numéricamente válidos; pendiente juicio visual y naturalidad en juego. |
| Audio/controles físicos y PowerShell | Las suites del motor fueron ejecutadas en Linux. El lanzador PowerShell fue revisado, no ejecutado en Windows. |

La ausencia de errores en estas pruebas no demuestra ausencia absoluta de bugs.

## Prueba manual recomendada (Windows)

1. Conserva la versión anterior e importa esta copia con Godot 4.8.
2. En tests/fixtures/ecosystem_swimming.tscn pulsa F6: prueba F3, F4/F7/F8, vuelve a F3 y reinicia con F12; deben volver las diez muestras, incluidas las que hayan muerto.
3. Entra y sal del agua por la rampa; nada, bucea y sube. Salta, agáchate, agarra objetos e intercambia equipo.
4. F5: explora Isla Bruma, cambia la hora con F9 y observa manadas, huida, heridas y colisiones con terreno.
5. Si algo falla, F11 abre los logs normales. Para las pruebas completas, abre PowerShell en la raíz del proyecto:
   powershell -ExecutionPolicy Bypass -File .\tests\run_all.ps1 -Godot "C:\ruta\Godot_v4.8-stable_win64_console.exe"
   El lanzador escribe un archivo por prueba y resumen.txt en test_reports\fecha_hora. Ajusta la ruta al ejecutable real y ten Python disponible.
