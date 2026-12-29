# Corrección de errores del registro Godot 4.8

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.


## Errores observados

1. `Could not resolve class res://scripts/creatures/dinosaur_debug.gd` al compilar `dinosaur.gd`.
2. `Invalid assignment ... 'name' ... base object ... Nil` en `island_population.gd` durante `_spawn_actors()`.

## Causa raíz encontrada en el código

Había dependencias de tipo circulares:

- `DinosaurCore` declaraba `locomotion: DinosaurLocomotion`.
- `DinosaurLocomotion` heredaba de `DinosaurRigBase`.
- `DinosaurRigBase` tipaba su propietario como la clase derivada `Dinosaur`.
- `DinosaurLocomotion` también consultaba `Dinosaur.State`.
- `DinosaurData.apply_to()` recibía `Dinosaur`, aunque `DinosaurCore` ya depende de `DinosaurData`.

Esta cadena impedía que Godot resolviera de forma estable el script derivado `Dinosaur`.

## Cambios aplicados

- La referencia al rig en `DinosaurCore` usa `Variant` para mantener la API ya consumida por las escenas y pruebas, sin acoplar la clase base a la implementación concreta.
- El rig se tipa contra `DinosaurCore`, nunca contra `Dinosaur`.
- Los estados utilizados por el rig se consultan desde `DinosaurCore.State`.
- `DinosaurData.apply_to()` recibe `Node` y busca sus nodos hijos por ruta, rompiendo la dependencia de vuelta hacia la clase derivada.
- Isla y laboratorio validan la escena instanciada, el tipo Dinosaur y la ficha de especie antes de acceder a propiedades. Los fallos quedan registrados con el módulo correspondiente.
- Se añadió `tests/dinosaur_loading_test.gd` y se incorporó a `tests/run_all.ps1` para comprobar la carga del dinosaurio y la creación de los 18 ejemplares en la isla.

## Validación

Las pruebas estáticas `python tests/test_project.py` pasan después de la corrección. La importación y la prueba GDScript deben ejecutarse con Godot 4.8 mediante `tests/run_all.ps1`; el ejecutable del motor no está disponible en el entorno donde se preparó este paquete.
