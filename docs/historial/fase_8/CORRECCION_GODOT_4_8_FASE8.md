# Corrección de avisos GDScript — Fase 8

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.


Se corrigieron los avisos `SHADOWED_GLOBAL_IDENTIFIER` y
`SHADOWED_VARIABLE_BASE_CLASS` reportados durante la recarga de scripts en Godot 4.8.

Cambios:
- `island_terrain.gd`: los parámetros `seed` ahora se llaman `map_seed`.
- `island_foliage.gd`: los parámetros `basis` y `scale` de `_put()` ahora se llaman
  `orientation` e `instance_scale`.
- Las variables locales `scale` ahora se llaman `canopy_scale` y `grass_scale`.
- El parámetro `seed` de `IslandFoliage.build()` ahora se llama `map_seed`.
- `tests/test_project.py` comprueba que estos identificadores no vuelvan a introducirse.

Los cambios son de nombres: conservan el orden de argumentos, los valores, la semilla
determinista del mapa y las transformaciones de vegetación.

Validación disponible en este paquete:
`python tests/test_project.py`

La ejecución del editor/motor Godot debe confirmarse también en el equipo donde esté
instalado Godot 4.8.
