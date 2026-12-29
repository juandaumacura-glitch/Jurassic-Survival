# Fase 10.2 — IA dinámica y ecosistema

> Documento histórico: describe la fase en que fue escrito. Algunas rutas se actualizaron para esta reorganización. Los registros completos y las rutas originales de la entrega anterior se conservan en el [respaldo de GitHub](https://github.com/juandaumacura-glitch/Jurassic-Survival/tree/56c691cec3a66ffdd09870cd9e61296e5441df18); consulta el [índice de validación](../../validacion/README.md) para los resúmenes disponibles.

Base: JurassicSurvival_Fase10_1_2_Corregida.zip, confirmada por el usuario. Se extrajo el ZIP original y se modificó una copia. No se eliminan escenas, armas, consumibles, recursos ni el brazo físico.
 
## Cómo probar (Godot 4.8)
- F5: Isla Bruma, supervivencia 10.1 y 18 animales con IA dinámica (nueve especies).
- F6 desde scenes/fase10_ai_lab.tscn: patio cerrado, cinco dinosaurios, cobertura opaca, inspección en vivo.
- La escena scenes/fase10_survival_lab.tscn sigue siendo el laboratorio histórico de supervivencia, con el comportamiento previo para regresiones. Lo mismo ocurre con los laboratorios y escenas históricos. Se pueden activar dinámicas por instancia con la propiedad dynamic_ai, junto con advanced_ecology.
 
### Controles exclusivos del nuevo laboratorio
| Tecla | Función |
|---|---|
| 1 | Reiniciar en persecución del humano |
| 2 | Reiniciar con presa herida visible y compañero |
| 3 | Reiniciar con defensor territorial y depredador dominante |
| 4 | Saciar al cazador y compañero |
| 5 | Agotar resistencia del cazador |
| 6 | Alternar caza humana del cazador |
| 7 | Colocar a la presa viva herida delante del cazador, sin reiniciar el escenario |
| 8 | Mover al jugador al lado opuesto de la pared (según posición del cazador) |
| F3 | Depuración de IA, objetivo, ruta, pista, estado y personalidad |
| F12 | Reiniciar escenario y jugador |
| F11 | Abrir los registros de Godot |
| H | Consultar condición de supervivencia |
 
Prueba recomendada: 1, espera que el cazador te detecte, escóndete detrás del muro (o pulsa 8), observa SEARCH y después pulsa 7. Si ve una presa adecuada y tiene hambre, puede cambiar de objetivo. Si no hay nuevos indicios, deja de buscar. Pulsa 4 o 5 para comprobar saciedad/fatiga; 3 para defensa y rivalidad. F11 contiene transiciones de estado del cazador etiquetadas AI_LAB.

## Diseño
- Selección por utilidad: distancia, hambre, salud y lesión de la presa, riesgo, dieta, defensa y rivalidad. Se puntúan solo candidatos visibles.
- La memoria visual usa la última observación real. El acecho, la orientación y la mordida no siguen un cuerpo oculto en la nueva IA.
- Compromiso temporal y margen configurable antes de cambiar entre candidatos visibles. La pérdida de contacto permite reevaluar.
- Búsqueda con puntos locales y tiempo total limitado; oído, sangre y avisos aportan una posición, no seguimiento omnisciente. Abandono con pausa para la misma presa.
- Rasgos por especie y variación individual reproducible por nombre: cautela, curiosidad, persistencia y cooperación. Los herbívoros mantienen roles territoriales o huidizos.
- Descanso/retirada por fatiga, heridas, saciedad, peligro o presupuesto de persecución. Los territoriales regresan a su territorio y pueden advertir al intruso próximo.
- Manada: avisos solo cuando la presa se ve, coordenadas de la observación; líder y flancos, sin conocer la posición oculta. Disputa de alimento por superioridad local y evitación de competidores peligrosos; no se añaden carnívoros a la lista de presas.
- Reutiliza navegación, alimentación/cadáveres, pastoreo, rugidos/ruidos existentes, daños, equilibrio y locomoción procedural.
- Intervalos de evaluación por ficha, escalonados, más espaciados lejos del jugador; actualización de líder cada 0,65 s. No se congelan animales lejanos.

## Arquitectura
- scripts/creatures/ai/target_utility.gd: puntuación e intenciones.
- scripts/creatures/ai/dynamic_targeting.gd: compromiso, memoria, reevaluación, retirada y presupuesto.
- Por compatibilidad, la capa dinámica se inserta entre ecología y targeting; core, salud, ecología, targeting, percepción, decisión y debug conservan sus responsabilidades.
- scripts/resources/dinosaur_data.gd y fichas .tres: parámetros ajustables, perfiles por especie.
- scripts/world/fase10_ai_lab.gd: laboratorio separado.
- tests/dynamic_ai_test.gd, tests/dynamic_ecosystem_test.gd: regresiones dedicadas, integradas en tests/run_all.ps1.

## Límites
Es una primera integración jugable, no un sistema de planificación completo. El flanqueo es una extensión del comportamiento y navegación previos: no implementa emboscadas con predicción avanzada, relevo/guardias coordinados ni planificación global. La percepción olfativa sigue siendo el rastro de sangre existente; no hay viento. No se simulan sed, reproducción, nidos ni sueño complejo. Los modelos siguen siendo procedurales. Headless no permite medir FPS de Intel UHD, resultado gráfico ni calidad audiovisual. Ajustar agresividad, duración de búsqueda y dificultad con pruebas manuales reales.
