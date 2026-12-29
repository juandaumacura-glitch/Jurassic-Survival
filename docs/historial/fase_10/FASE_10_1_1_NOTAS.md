# Fase 10.1.1 — Corrección del ciclo de vida del brazo

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.

Base: Fase 10.1 Supervivencia completa; no se reconstruye ni se cambia de fase de contenido.

El error que comunicó el jugador ocurre cuando un objeto sigue existiendo en memoria pero ya fue separado de la escena. Un objeto así no permite consultar su transformación global. Esto se puede producir al reiniciar el laboratorio con F12.

## Corrección
- Una única comprobación exige instancia válida, pertenencia al árbol y ausencia de borrado pendiente.
- Si un objeto soltado deja de estar activo, se limpia de la lista y se elimina la excepción de colisión sin consultar su posición.
- Si el cuerpo sujeto se retira o se elimina, se libera la mano y se evita calcular fuerzas; el equipo separado del soporte recupera su estado físico si aún existe.
- El brazo, HUD, equipo y rescate de límites de isla consultan la misma condición. Los objetos normales conservan el agarre y la excepción de colisión hasta alejarse.
- Conserva las cuatro escenas de suministros, sus efectos curativos, todos los dinosaurios, armas ficticias, natación y controles.

## Comprobación manual
1. Importa esta copia en Godot 4.8. Abre scenes/fase10_survival_lab.tscn y F6.
2. Agarra una botella o pan con E, pulsa F12 con el objeto sujeto y comprueba que la mano queda vacía.
3. Agarra otro suministro, suéltalo cerca con E y pulsa F12 inmediatamente.
4. Repite varias veces; deben reaparecer cuatro suministros sin mensajes rojos.
5. Reduce necesidades con 3, agarra y consume alimentos; verifica H, F3 y el registro con F11.
6. F5 para comprobar Isla Bruma. Si queda un error, comparte el log completo y qué acción lo desencadena.

Resultado automatizado: consulta docs/auditorias/AUDITORIA_FASE_10_1_1.md. Pendiente validación gráfica/externa del propietario en Windows/Vulkan.
