# Auditoría de mantenimiento — limpieza previa a continuar 10.2.5

Fecha: 2026-12-29. Alcance: únicamente limpieza autorizada, no una nueva fase de jugabilidad.

## Respaldo
- Base: `56c691cec3a66ffdd09870cd9e61296e5441df18` (509 archivos).
- Rama [backup/pre-limpieza-10.2.5](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/backup/pre-limpieza-10.2.5), verificada antes de modificar.
- [Árbol inmutable original](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18).

## Cambios autorizados
- Retirados 194 archivos: 191 logs históricos, `scenes/fase8.tscn`, `scripts/interaction_probe.gd` y su UID. Los logs antiguos permanecen en el respaldo y el historial. Se mantienen cuatro logs recientes y los once resúmenes anteriores.
- Trasladados 62 archivos (incluidos cinco escenarios, sus tres scripts exclusivos y respectivos UID, un recurso exclusivo y documentación). Las escenas se enumeran en [tests/fixtures](../../tests/fixtures/README.md).
- Referencias a Fase 8 redirigidas al escenario base equivalente. Referencias a los cinco escenarios y dependencias actualizadas en pruebas y documentación.
- Conservadas las 30 suites GDScript, con cambios de ruta únicamente donde corresponden. Actualizada la prueba estática.
- Notas, guías, auditorías y resúmenes clasificados; README principal simplificado y texto anterior conservado en el historial.
- Sin cambios en scripts, escenas, perfiles, recursos y configuración de producción. No se modifica la escena principal ni el mapa de Isla Bruma.

## Validaciones
| Comprobación | Resultado |
|---|---|
| Godot | 4.8.stable.official.6b1d9928d |
| Importación headless | Correcta |
| Scripts GDScript | 97 verificados, 0 inválidos |
| Auditoría estricta | Correcta; 42 categorías de advertencia |
| QA completa | 32/32 comprobaciones correctas (30 suites, importación y estática) |
| Estrés | Correcto |
| Escenas conservadas | 23 |
| UID de scripts y shaders | 99 únicos; sin huérfanos ni scripts sin UID |
| Referencias estáticas y enlaces Markdown relativos | Sin rutas faltantes en la comprobación |
| Archivos de producción | Comparados por contenido con la base, sin cambios fuera de los movimientos y bajas autorizados |

Evidencia: [QA](../validacion/limpieza_10_2_5/qa_resumen.json) y [auditoría estricta](../validacion/limpieza_10_2_5/strict_resumen.txt).

Comandos:
```
python tests/run_qa.py --godot godot --jobs 3 --timeout 240
python tests/run_strict.py --godot godot
```

Las pruebas incluyeron regresiones de IA dinámica, defensa, represalias, relaciones, banco de desarrollo, locomoción, supervivencia, interacción física, navegación y ecología. Los resultados se copiaron a documentación tras completar las pruebas, sin editar posteriormente el código ejecutable.

## Límites y seguimiento
Pruebas ejecutadas en Linux headless; no se validó manualmente Vulkan, audio, rendimiento en GPU ni experiencia gráfica en Windows. No garantizan ausencia absoluta de errores. No se modifica el comportamiento de la IA ni se inicia la siguiente fase. Para evitar restos antiguos, se recomienda extraer el nuevo ZIP a una carpeta nueva y abrir project.godot con Godot 4.8.
