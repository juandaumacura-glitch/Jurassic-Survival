# Fase 3 — Brazo e interacción física

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.


## Cambios
- Se conserva el proyecto y el controlador de movimiento de la Fase 2.
- Se añade `PlayerArmInteraction` como hijo de la cámara.
- El brazo y la mano se construyen mediante mallas procedurales al iniciar la escena.
- El rayo excluye el `CharacterBody3D` del jugador y consulta las capas físicas disponibles.
- `E` agarra o suelta cuerpos dinámicos dentro del alcance y del límite de masa.
- La sujeción utiliza fuerza de resorte, amortiguación relativa al movimiento del jugador y amortiguación de giro.
- `G` aplica un impulso físico para lanzar el objeto.
- No se congela ni se reparenta el cuerpo sujetado.

## Pruebas
- `tests/test_project.py`: integridad estática del proyecto y de los nuevos sistemas.
- `tests/runtime_smoke_test.gd`: carga de escena y comprobación en motor de brazo, rayo, agarre, suelta y lanzamiento.

## Estado de validación
Las pruebas estáticas se ejecutan en el entorno de empaquetado. No hay un ejecutable de Godot disponible aquí; por tanto, no se afirma que la prueba de humo del motor ya se haya ejecutado. Debe correrse con Godot 4.8 en Windows.

## Corrección del agarre
- Se compensa el peso del objeto sujetado; el resorte se escala con su masa.
- Fuerza máxima del brazo: de 180 N a 600 N.
- El agarre se rompe si el objeto queda a más de 1,2 m del punto de sujeción durante 0,5 s.
- `spring_strength` y `spring_damping` se sustituyen por `hold_frequency` y `angular_damping`.
- Nueva prueba: `tests/arm_physics_test.gd`.
- Verificado en Godot 4.8 (Linux, sin pantalla). Falta probar la sensación de juego en Windows.
