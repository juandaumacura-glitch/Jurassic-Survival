# Escenarios históricos de regresión

Escenarios aislados de las pruebas automatizadas, trasladados sin alterar sus nodos ni su diseño. Los nombres describen su función.

| Antes | Ahora |
|---|---|
| scenes/main.tscn | player_physics.tscn |
| scenes/fase6.tscn | basic_ai.tscn |
| scenes/fase7.tscn | ecology_equipment.tscn |
| scenes/fase9.tscn | island_base.tscn |
| scenes/fase9_lab.tscn | ecosystem_swimming.tscn |

La fase 8 era byte por byte idéntica a la fase 9; ambas pruebas usan ahora island_base.tscn. Los tres scripts exclusivos y el perfil de herbívoro genérico viven bajo scripts/ y resources/ de este directorio, con sus UID originales. El perfil no es una de las nueve especies oficiales. Las capas compartidas de isla y laboratorio siguen en scripts/world/ del proyecto.

Los 30 tests GDScript permanecen en tests/ y se ejecutan desde la raíz con `python tests/run_qa.py --godot godot --jobs 2`. No se modificaron las expectativas de las pruebas por el traslado.
