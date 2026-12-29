# Auditoría Fase 10.2.3 — 28/12/2026

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../validacion/README.md) para los resúmenes disponibles.


Base Git: `main` a7115ac20374db9f8fe45631571ce02963f67711. Motor ejecutado: Godot 4.8.stable.official.6b1d9928d, Linux headless.
No se añaden plugins, no se eliminan archivos, no se cambian las fichas originales, ni se altera la escena F5. Se preservan UIDs anteriores.

## Revisión técnica

| Severidad | Riesgo | Mitigación / resultado |
|---|---|---|
| Alto | La matriz podía duplicar reglas o divergir de la IA. | Extraídas funciones de elegibilidad de perfil en DinosaurRelations y usadas por ambos. Se conservan las barreras de identidad, validez, distancia, manada y carroña. Las 81 combinaciones de relaciones y las pruebas de defensa/caza pasan. |
| Alto | Modificar recursos compartidos durante ajuste o sobrescribir proyecto. | Copias profundas, campos acotados, comprobación de coherencia y guardado separado en user://. Probar reconstruye el actor antes de inicializar sentidos y personalidad. |
| Medio | Panel deja escena pausada, cursor capturado, jugador controlable o actor retirado seleccionado. | Restauración de pausa/ratón/entrada, observación por ID, filtrado de nodos retirados, panel exclusivo de escenas de desarrollo. Prueba de integración. |
| Medio | Inferencia de tipo en comparación con Dictionary. | Fallo detectado en ejecución del primer ensayo; corregido con tipo bool explícito; repetición limpia y auditoría estricta. |
| Medio | Historial/métricas sin límite o diagnóstico costoso por frame. | Muestreo 4 Hz, 100 registros, 120 muestras; no hay panel ni muestreo en F5. |
| Bajo | Advertir atasco cuando el actor está detenido intencionalmente. | Requiere ruta, estado de movimiento, estabilidad y ausencia de preparación de mordida. Alerta heurística pasiva; no interviene en la IA. |
| Bajo | Prueba estática exigía ruta literal del registro, antes implícita. | Ruta declarada explícitamente como user://logs/godot.log; se conserva el destino original. |

## Pruebas reales

- `python tests/run_qa.py --godot godot --jobs 3 --timeout 240`: **29/29 verificaciones**, incluyendo importación, estáticas y 27 suites GDScript. Exit 0. El nuevo runner usa copia aislada y registra fallos/advertencias.
- `python tests/run_strict.py --godot godot`: importación y **94 scripts, 0 inválidos**, 42 categorías de advertencias elevadas a errores en copia temporal. Exit 0.
- `dev_workbench_test.gd`: fichas de nueve especies, copia de presas, rechazo de defensa incoherente, exportación/lectura, pausa/entrada de jugador y brazo, simulación, reemplazo y restauración del actor, retiro de referencias, transiciones, alerta de bloqueo activa/inactiva, límites de memoria y monitor de Isla Bruma. Exit 0.
- `relations_ai_test.gd`: 81 pares dirigidos, identidad, caza, defensa, aliados, cadáveres, fuente de daño y cobertura. Exit 0.
- `python tools/audit_assets.py`: 8 recursos externos (183698 bytes), metadatos válidos, cero vacíos, sin duplicados exactos. Exit 0.
- Comparación binaria del árbol de archivos contra la base: ningún archivo anterior ausente; se conserva contenido de todos los archivos no modificados intencionalmente. Los recursos y las escenas normales son idénticos.

Evidencia resumida: `docs/validacion/validacion_fase10_2_3/` contiene JSON del runner QA, resumen estricto, inventario y salidas de las dos pruebas específicas (rutas temporales de datos de usuario normalizadas). Los informes completos se regeneran localmente con los comandos de las notas.

## Pendiente de validación manual
- Aspecto, navegación por pestañas, ubicación del panel, uso del ratón y F1/F6 en Windows y resolución real.
- Verificar 10–15 min de juego y simulación en Isla Bruma, especialmente rendimiento Forward+ Intel UHD, sobrecarga del panel y alertas de bloqueo reales. Los números headless no sustituyen esta medición.
- Revisar externamente licencias, escala/LOD y desempeño de futuros recursos. El inventario sólo valida archivos y metadatos.
- No se garantiza ausencia absoluta de bugs. Esta fase no incorpora animaciones esqueléticas, guardado, editor 3D ni cambios al balance oficial. No existe promoción automática de borradores.
