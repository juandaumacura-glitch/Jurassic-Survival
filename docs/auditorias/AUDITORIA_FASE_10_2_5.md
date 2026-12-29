# Auditoría — Fase 10.2.5

Base verificada: commit 39f6a8c02c14d2feef682cef729629d993d43d54. Respaldo de la base antes de publicar: [backup/pre-ia-10.2.5](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/backup/pre-ia-10.2.5).
Alcance: correcciones localizadas de IA dinámica y ciclo de vida de sus referencias. Se preservan mecánicas, recursos, perfiles, escenas, UID anteriores y controles. No hay nuevos plugins.

## Evidencia
- En la base original, la primera versión de la nueva suite reprodujo nueve fallos de sus 13 comprobaciones.
- La ampliación de la suite detectó otro fallo de tipo al pasar una referencia ya liberada a _valid(Node3D). Se normalizan referencias y se protege la frontera de validación sin desactivar advertencias.
- La prueba final de 23 comprobaciones verifica rutas, presupuestos, memoria, reposo, pérdida/recuperación visual, riesgo visible y liberación de referencias.
- Importación y validación estricta: Godot 4.8.stable.official.6b1d9928d, 99 scripts válidos, 0 inválidos, 42 categorías.

## Regresión final
- QA: **33/33**, 31 suites GDScript más importación y estática. No hubo fallos, errores ni advertencias detectados por el runner.
- Prueba de estrés: 40 s simulados en laboratorio de 10 animales y 40 s en isla de 18, con limpieza de actores al cerrar. 0 fallos de estabilidad.
- Verificación de entrega: 101 UID únicos (99 scripts y dos shaders), 23 escenas. No se elimina ningún archivo de la base; escenas, fichas oficiales, audio, shaders y project.godot coinciden por contenido. Se preservan los UID existentes.
- Archivos: [QA](../validacion/validacion_fase10_2_5/qa_resumen.json), [estricta](../validacion/validacion_fase10_2_5/strict_resumen.txt) y [23 comprobaciones específicas](../validacion/validacion_fase10_2_5/transiciones_resumen.txt).
- Comandos: `python tests/run_qa.py --godot godot --jobs 3 --timeout 240` y `python tests/run_strict.py --godot godot`. Las únicas ediciones posteriores a estos procesos fueron documentación y resúmenes.

## Arquitectura
ai/transition_guard.gd separa la validación previa a la acción; dynamic_targeting conserva selección, memoria y arbitraje. El criterio de retirada usa el evaluador de riesgo de solo lectura (la decisión es externa). Mantener pruebas antiguas de comportamiento histórico y las nuevas de IA dinámica. No se cambian los perfiles ni límites oficiales.

## Limitaciones
Los resultados headless no representan el rendimiento gráfico bajo Vulkan, el audio o la experiencia jugable de Windows. El riesgo usa pesos de prototipo y el nuevo umbral es deliberadamente conservador, no una simulación biológica exacta. Las pruebas no garantizan inexistencia de otros bugs. La siguiente fase y los ajustes de balance requieren confirmación del usuario.
