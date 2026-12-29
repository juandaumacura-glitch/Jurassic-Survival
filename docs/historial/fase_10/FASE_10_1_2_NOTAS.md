# Fase 10.1.2 — Recuperación y contacto de suministros

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.

Base preservada: Fase 10.1.1 (confirmada corregida por el jugador).
Godot 4.8, Windows 10/11, configuración Vulkan Forward+ sin cambios.

## Heridas
- Las heridas de piernas y brazo son proporcionales a la vida que falta al empezar la curación. Por ejemplo, si se recupera la mitad de la vida perdida, se reduce la mitad de la lesión existente.
- Al llegar a 100 de vida por alimentos o descanso, las lesiones pasan exactamente a cero, el factor de movilidad por lesión vuelve a 1 y la cámara vuelve suavemente a su balanceo normal.
- H/F3 solo indica 100 con vida realmente completa, no al redondear 99.x.
- Hambre, sed, fatiga y sangrado siguen siendo independientes. La comida no sustituye el vendaje; si aún sangras, la vida puede volver a disminuir. No hay curación de necesidades no contempladas en los efectos originales.

## Contactos
- Agua, pan, atún y vendaje siguen siendo cuerpos físicos. El resorte del brazo y las colisiones con suelo y paredes permanecen.
- Solo se ignora el contacto físico entre el suministro sostenido y las cápsulas de dinosaurios. El contacto no puede dar velocidad hacia atrás al dinosaurio ni convertir el objeto en una plataforma. La mordida de la IA continúa causando daño y sangrado.
- Al soltar o lanzar, se restablece la colisión con cada dinosaurio una vez que haya separación suficiente; los pares activos se eliminan cuando el recurso o dinosaurio se retira. El margen (1.5 m desde el centro de la cápsula) es deliberadamente conservador para las formas actuales.
- Los dinosaurios no heredan velocidad de plataformas; si más adelante se diseñan plataformas móviles reales para criaturas, habrá que definir una capa explícita. No se cambian sus velocidades ni colisiones normales con terreno, jugador u otros dinosaurios.

## Prueba manual (Windows)
1. F6 desde scenes/fase10_survival_lab.tscn. Pulsa 2 para lesionar la pierna; H/F3 para consultar.
2. Usa el vendaje para detener sangrado, come pan y atún y bebe agua hasta que la vida llegue a 100. Comprueba que ambas piernas y brazo marcan 0 y que caminar vuelve a ser normal. Si hay fatiga, descansa.
3. Pulsa F12. Recoge el pan, activa la caza con 5 y deja acercarse al raptor. Debe poder morder sin salir despedido. Repite con agua, lata y vendaje.
4. Suelta o lanza lejos del raptor: el cuerpo vuelve a colisionar normalmente. Pulsa F12 con un objeto en la mano y repite.
5. Abre registros con F11. No olvides descomprimir en una carpeta nueva.

Los resultados headless y la evidencia previa/posterior de esa entrega están en el [respaldo](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18/docs/validacion_fase10_1_2). En este entorno no se ejecutó el render de Windows.
