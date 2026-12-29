# Jurassic Survival — Fase 9

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../README.md) para los resúmenes disponibles.


## Alcance
- Natación del jugador en agua superficial y zonas inundadas de Isla Bruma.
- Flotación, nado rápido, ascenso y buceo con límite físico de fondo.
- Nueve especies: velociraptor, dilofosaurio, Allosaurus, T. rex, triceratops, estegosaurio, Ankylosaurus, parasaurolophus y Gallimimus.
- Carnívoros con presas configurables y caza condicionada por hambre.
- Herbívoros territoriales que atacan a carnívoros intrusos; herbívoros huidizos que escapan y emiten llamadas de alarma que alertan a vecinos y atraen la atención de depredadores. Hay dos Ankylosaurus que comparten grupo defensivo. Los dos velociraptores de Bruma permanecen en manada; el ejemplar del norte es independiente para evitar que intente atravesar toda la isla para reunirse con ellos.
- Pastoreo, cohesión de manadas, líderes, llamadas de alarma y siluetas procedurales diferenciadas. La pareja de Allosaurus y la manada de Gallimimus buscan reunirse si se separan.

## Pruebas añadidas
- `tests/swimming_test.gd`: entrada al agua, flotación, buceo, subida y salida.
- `tests/species_ai_test.gd`: roles tróficos, lista de presas, defensa territorial, estilos de ataque, cuadrúpedos, pastoreo, cohesión de manada y alarmas.
- `tests/island_test.gd`: población ampliada y nuevo contrato del sistema de agua.
- `tests/test_project.py`: comprobaciones estáticas de archivos y elementos nuevos.

## Ejecución en Windows
Desde PowerShell, en la carpeta del proyecto:

```powershell
powershell -ExecutionPolicy Bypass -File tests/run_all.ps1 -Godot "C:\Godot\Godot_v4.8-stable_win64_console.exe"
```

También se puede ejecutar desde un terminal donde `godot` esté en PATH:

```powershell
powershell -ExecutionPolicy Bypass -File tests/run_all.ps1
```

## Limitaciones conocidas
- Los dinosaurios siguen usando mallas procedurales articuladas y no `Skeleton3D` con animaciones importadas.
- Las extremidades delanteras de las especies cuadrúpedas tienen animación procedural visual, pero aún no un segundo par completo de IK fijado al suelo.
- La embestida y el barrido de cola comparten la lógica de impacto del ataque cercano; no hay todavía simulación completa de físicas de cola.
- No se dispone del ejecutable de Godot en el entorno de empaquetado de esta entrega; por tanto, no se declara una ejecución real de las pruebas GDScript. Deben ejecutarse localmente con Godot 4.8.

- La prueba de natación también verifica que la cámara quede bajo la superficie durante la flotación y que se active el filtro visual submarino. Cada ejemplar recibe una copia de su recurso `DinosaurData`, evitando modificaciones compartidas accidentales.


## Laboratorio de pruebas sencillo

Se añadió `tests/fixtures/ecosystem_swimming.tscn`, independiente de la isla, con tanque de natación, rampa de acceso, volumen de agua y diez dinosaurios de nueve especies. Ejecutar la escena con F6. Las pruebas específicas están en `tests/lab_test.gd` y se incluyen en `tests/run_all.ps1`. El laboratorio desactiva la caza al jugador en las fichas duplicadas para aislar la interacción entre especies.

## Refactorización modular — Fase 9.1

Los scripts conectados a las escenas (`dinosaur.gd`, `player_controller.gd`, `player_arm_interaction.gd`, `island.gd` y `fase9_lab.gd`) conservan sus rutas públicas. La lógica se distribuyó en capas especializadas de GDScript. Consulta `docs/arquitectura/ARQUITECTURA_MODULAR.md` para el mapa de responsabilidades.

La prueba estática ahora comprueba que las capas existan, que las rutas de herencia y referencias literales `preload/load` sean válidas, que no haya clases globales duplicadas, ciclos de herencia, indentación mixta ni scripts de lógica de más de 350 líneas.

La validación estática se ejecutó en el entorno de empaquetado. La importación del editor y la batería GDScript de `tests/run_all.ps1` deben ejecutarse localmente con Godot 4.8; no se declara esa validación como realizada desde este entorno.
