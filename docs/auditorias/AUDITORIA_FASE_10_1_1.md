# Auditoría de corrección — Fase 10.1.1

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.

Motor ejecutado: Godot 4.8.stable.official.6b1d9928d, Linux headless.
Base exacta: Fase 10.1 Supervivencia, SHA-256 621bad447a99f58c5c1cad5f32fb054b1c8a7e90d22ea2e584f5cfef5f7dbc7d.
    
## Evidencia antes de la corrección
La prueba `arm_lifecycle_test.gd` reprodujo el mensaje de Godot `!is_inside_tree()` en el módulo y línea indicados por el propietario. También reprodujo el acceso al cuerpo sujeto fuera de escena, con error en get_gravity. El log before_lifecycle.log registra el fallo intencional de la versión anterior; no es un fallo final.

## Validación final
- Importación limpia y pruebas estáticas correctas.
- 76/76 scripts válidos; advertencias habilitadas tratadas como errores en el proceso de validación.
- 21/21 suites GDScript superadas (20 previas y la nueva regresión), 29 comprobaciones del ciclo de vida del brazo. Todas las salidas finales sin ERROR, WARNING ni FALLO.
- Prueba de estabilidad: 40 s simulados en el laboratorio de Fase 9 y 40 s en Isla Bruma, con reinicios y comprobación de estado de actores.
- Al separar un cuerpo sin destruirlo, el brazo elimina la excepción de colisión. Si se reinserta, vuelve a poder agarrarse. La prueba también verifica que la protección normal de cuerpos soltados cerca no se pierde prematuramente.
- F12 repetido limpia mano y lista de cuerpos soltados sin duplicar suministros; objetos consumidos o pendientes de eliminación no reciben fuerzas.
- Se comprueban postura visual y soporte de espalda con equipo retirado; preservadas las regresiones de interacción, natación, AI y supervivencia.
- Logs originales y resumen de esa entrega disponibles en el [respaldo](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18/docs/validacion_fase10_1_1); ver el índice de validación.

## Alcance y pendientes
No se cambian escenas, modelos, sonidos, reglas de juego ni configuración Vulkan. Los errores se corrigen en el código, no se ocultan. La validación es real pero headless de Linux, no equivale a una prueba manual en Windows ni garantiza ausencia de otros defectos. Confirmar en Godot 4.8 de Windows; véase docs/historial/fase_10/FASE_10_1_1_NOTAS.md.
