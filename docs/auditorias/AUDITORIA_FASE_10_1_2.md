# Auditoría de correcciones — Fase 10.1.2

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.

Motor ejecutado: Godot 4.8.stable.official.6b1d9928d, Linux headless.
Base exacta: Fase 10.1.1 Corregida, SHA-256 10f4a7311c8fad51be922175446a55e1fc7729f6d3b59048b5a032b9f790b224.
    
## Evidencia previa (fallos deliberados de la versión anterior)
- Vida 100.0, lesión izquierda 0.307692, derecha 0.076923, brazo 0.046154, factor de movilidad 0.867692. El modelo permitía que la vida y las lesiones evolucionaran independientemente.
- La cápsula de dinosaurio detectaba como obstáculos físicos agua, pan, atún y venda sostenidos por el resorte. La máscara de plataforma del CharacterBody3D permitía que cuerpos encontrados como suelo transmitieran velocidad. En headless no se reprodujo la distancia extrema de vuelo descrita por el jugador; se comprobó el contacto causante y se bloqueó la interacción física peligrosa.
- Prueba previa `before_regression.log`: seis fallos (dos de recuperación, cuatro de contacto), no son fallos de la versión corregida.

## Resultado
- Importación y comprobación estática correctas; la primera comprobación de tamaño detectó que la función de limpieza estaba en el coordinador del brazo, por lo que se trasladó al módulo de agarre (no se relajaron límites).
- 78/78 scripts válidos con advertencias habilitadas como errores durante la validación.
- 22/22 suites GDScript superadas (21 anteriores y una nueva). Tras precisar el redondeo del HUD: reimportación, validación estática, compilación, regresión específica (48 comprobaciones), supervivencia y prueba de humo reejecutadas sin errores. Salidas finales sin ERROR, WARNING ni FALLO.
- Recuperar vida con pan, atún y agua reduce lesiones hasta cero. La prueba comprueba marcha física y balanceo de cámara además de la recuperación natural y el HUD; 100 de vida solo aparece cuando es real.
- En las cuatro variantes de suministro sostenido se verifica excepción mutua, desplazamiento controlado bajo contacto y mordida automática que daña al jugador sin lanzar al raptor. No se retiran las colisiones con escenario u otros objetos.
- Al soltar superpuesto se conserva temporalmente la excepción; al separar se restablecen ambas y la cápsula detecta el cuerpo suelto. Se verifica el reemplazo del dinosaurio mientras se sostiene un suministro y F12 con limpieza.
- La prueba de estabilidad simula 40 s en laboratorio y 40 s en isla de Fase 9; se preservan pruebas de IA, armas ficticias, natación, agarre, lesiones de dinosaurios, etc.

## Alcance y limitaciones
No se cambia configuración Vulkan, balance de suministros, controles, IA de mordida, diseño de escenas ni modelos. Solo la escena común de dinosaurio modifica tres propiedades de herencia de velocidad de plataforma. Los objetos sostenidos no bloquean físicamente a las criaturas; esto es una decisión de estabilidad específica de consumibles. Colisión restaurada al separarse por margen de 1.5 m adaptado a las cápsulas actuales. No se pretende simular plataformas móviles de dinosaurios todavía. Linux headless no sustituye la prueba gráfica/física interactiva en Windows/Vulkan; comprobar el caso comunicado, según docs/historial/fase_10/FASE_10_1_2_NOTAS.md.
