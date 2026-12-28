# Arquitectura modular — Jurassic Survival Fase 9.1

## Objetivo

Separar responsabilidades para que una modificación localizada (por ejemplo, natación, daño en patas o percepción auditiva) no obligue a editar un script monolítico. La refactorización conserva los scripts públicos asignados a escenas y no requiere alterar el árbol de nodos de los archivos `.tscn`.

## Estrategia adoptada

Las capas se implementan como scripts GDScript heredados. El script de escena sigue siendo el último descendiente y conserva la clase pública. Esta estrategia es una transición conservadora: minimiza cambios en escenas, recursos y pruebas existentes. No es todavía una arquitectura de componentes independientes por nodos; una migración posterior a composición solo debe hacerse con pruebas de integración específicas.

## Mapa de módulos

### Actor dinosaurio

| Archivo | Responsabilidad |
|---|---|
| `scripts/creatures/dinosaur.gd` | Entrada de escena, inicialización y ciclo físico. |
| `dinosaur_core.gd` | Estado compartido, exports, referencias, señales y API pública estable. |
| `dinosaur_movement.gd` | Navegación, giro, movimiento y equilibrio. |
| `dinosaur_health.gd` | Salud, daño, daño por pata, cojera y muerte. |
| `dinosaur_ecology.gd` | Necesidades, alimentación, pastoreo y descanso. |
| `dinosaur_targeting.gd` | Percepción táctica, selección de objetivos, defensa territorial y manadas. |
| `dinosaur_ai.gd` | Máquina de estados, acecho, búsqueda y ataques. |
| `dinosaur_debug.gd` | Depuración F3 y visualización de rutas/apoyos. |
| `dinosaur_rig_base.gd` | Construcción de mallas, materiales, geometría y cadenas IK. |
| `dinosaur_locomotion.gd` | Actualización de pasos, poses, mandíbula, cola y hitboxes. |

### Jugador

| Archivo | Responsabilidad |
|---|---|
| `player_controller.gd` | Entrada de escena y coordinación del ciclo de movimiento. |
| `player_core.gd` | Propiedades exportadas, estado compartido, señales y referencias. |
| `player_survival.gd` | Vida, daño y rastros de sangre. |
| `player_swimming.gd` | Flotación, buceo y desplazamiento acuático. |
| `player_movement.gd` | Movimiento terrestre, salto, carrera, agachado y cámara. |

### Brazo, equipo e interacción

| Archivo | Responsabilidad |
|---|---|
| `player_arm_interaction.gd` | Entrada y actualización del brazo. |
| `player_arm_core.gd` | Referencias, estado y parámetros compartidos. |
| `player_arm_grab.gd` | Selección, agarre, liberación, lanzamiento y resorte físico. |
| `player_arm_equipment.gd` | Ranura de espalda, intercambio y uso del arma. |
| `player_arm_visuals.gd` | Malla procedural y postura de mano/antebrazo. |
| `scripts/weapons/` | Comportamiento particular de cada arma y sus objetivos. |

### Isla y laboratorio

| Grupo | Responsabilidad |
|---|---|
| `island.gd` + `island_core.gd` | Entrada de escena y estado/configuración de Isla Bruma. |
| `island_environment.gd` | Atmósfera, campamento, señales y elementos ambientales. |
| `island_population.gd` | Navegación y aparición de actores. |
| `island_runtime.gd` | HUD, agua, zonas y actualizaciones. |
| `island_terrain.gd`, `island_foliage.gd`, `island_map.gd` | Terreno, vegetación y mapa, cada uno como sistema propio. |
| `fase9_lab.gd` + capas `fase9_lab_*` | Construcción del entorno de pruebas, agua, navegación, especies y controles. |

## Reglas para futuras modificaciones

1. Un módulo debe tener una responsabilidad cohesionada; no se divide solo por alcanzar cierto número de líneas.
2. Mantener los scripts públicos conectados a escenas para no romper rutas serializadas.
3. Mantener los recursos `.tres` como fuente de configuración de las especies.
4. Evitar duplicar lógica entre isla y laboratorio: ambos deben instanciar los mismos actores y recursos.
5. Las interfaces entre capas deben ser explícitas y tipadas siempre que sea razonable. Los métodos puente dinámicos de `DinosaurCore` se conservan únicamente para mantener compatibilidad con llamadas existentes mientras las implementaciones viven en capas especializadas.
6. Si una capa necesita demasiados detalles internos de otra, considerar pasar a componentes por composición en una refactorización separada, con pruebas de integración antes de retirar la API anterior.
7. Ninguna modificación se considera validada solo por pasar las pruebas estáticas: debe importarse y ejecutarse en Godot 4.8, y pasar las pruebas automatizadas.

## Validación

Desde la raíz del proyecto:

```powershell
python tests/test_project.py
.\tests\run_all.ps1 -Godot "C:\ruta\a\Godot_v4.8-stable_win64_console.exe"
```

El primer comando comprueba estructura, archivos, herencia y contratos estáticos. El segundo importa el proyecto con el motor y ejecuta las pruebas de regresión y los casos de natación, IA, daño, armas, isla y laboratorio.

## Estado de esta entrega

- Revisión estática de módulos y puntos de entrada: realizada.
- Comprobación de que las rutas de herencia y los `preload/load` literales existen: realizada.
- Comprobación de nombres `class_name` duplicados, indentación mixta y módulos excesivamente grandes: realizada.
- Prueba estática del proyecto: superada.
- Importación de escenas y pruebas en ejecución con Godot 4.8: pendiente en el equipo de desarrollo/usuario, porque el ejecutable Godot no está disponible en el entorno de empaquetado.

No se puede garantizar ausencia absoluta de bugs a partir de análisis estático. La refactorización conserva las rutas de los scripts asignados a las escenas precisamente para reducir el riesgo, pero la validación final requiere ejecutar `tests/run_all.ps1` con el motor 4.8.

## Extensión Fase 10.2.2
- `ai/entity_relations.gd`: funciones estáticas de identidad y relaciones; no decide estados ni mueve cuerpos.
- `ai/target_utility.gd`: intención y puntuación, consume relaciones sin depender del nombre del actor.
- `ai/defensive_policy.gd` y `ai/defense_behavior.gd`: elegibilidad, umbrales y transición de defensa.
- `ai/dynamic_targeting.gd`: memoria de objetivos, pausas de conflicto y guardias de transición.
- `dinosaur_ecology.gd`: posee toda la memoria de cobertura y alimentación; `_flank_with_cover` ofrece una meta de cobertura y `_clear_cover` restablece esta memoria.
- `perception.gd`: visibilidad de actores vivos y de cadáveres con verificación de obstáculos. `dinosaur_core.gd`: identifica nodos activos y ofrece API base de actor.
- `weapon.gd` y `hitbox.gd`: adaptadores de daño con origen opcional, compatibles con receptores anteriores.
- Se mantienen las capas heredadas y los puntos de entrada de escenas; no hay migración destructiva a otro diseño.
