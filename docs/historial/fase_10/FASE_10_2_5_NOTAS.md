# Fase 10.2.5 — Prioridades y transiciones de IA

Esta entrega consolida el comportamiento actual de la isla, no añade estados ni modifica fichas oficiales. Parte de la limpieza anterior (commit 39f6a8c02c14d2feef682cef729629d993d43d54).

## Decisiones
- Seguridad de actor: muerto, liberado, retirado o aliado no se conserva como objetivo. No se confunde con el jugador.
- Peligro y retirada tienen prioridad; agresor confirmado visible conserva su política y límites. Una presa nueva no borra una memoria de daño vigente.
- La caza conserva presupuesto y origen al cambiar de víctima. El reconocimiento previo y la búsqueda consumen ese presupuesto, incluso si el primer objetivo vuelve a aparecer.
- La pérdida visual usa solamente la última pista y el margen de la especie. SEARCH termina por tiempo, presupuesto, saciedad o invalidez. La defensa no deriva a una búsqueda de caza.
- El hambre no interrumpe un descanso obligatorio ni la alimentación válida. Ruidos sin agresor identificado no reinician esa recuperación; una amenaza real todavía puede provocar reacción.
- Al recuperarse resistencia (65) y vencer la pausa de retirada, REST termina cuando sana o tras 20 s; lesiones y salud restante se conservan. Curación deshabilitada no induce reposos inútiles repetidos.
- Una ruta bloqueada causa pausa de exploración de 2 s; una carroña inaccesible se excluye temporalmente 8 s. Las rutas siguen dependiendo de la navegación real.

## Riesgo
Se conserva el cálculo existente de heridas, diferencia de tamaño, depredadores y aliados observables. Se aplica un umbral conservador entre 70 (cauteloso) y 88 (audaz) en la cadencia de selección, para la presa realmente visible considerada. No se consultan intenciones privadas ajenas. Si supera el umbral, abandona y se retira sin daño adicional, teletransporte ni visión de posiciones ocultas. No aplica este umbral a defensa territorial/represalia; estas conservan sus presupuestos, visibilidad, enfriamiento y retirada ya implementados.

## Verificación manual recomendada
En Godot 4.8 abre scenes/fase10_ai_lab.tscn y pulsa F6:
- 1, 7, 8: detectar jugador, presentar presa alternativa y ocultarse; observar límite de caza y salida de búsqueda.
- 4, 5: saciar y cansar; comprobar reposo y retorno a exploración.
- 9, 0: advertencia/defensa de carnívoro saciado y herbívoro territorial, sin convertir una defensa en caza.
- R/T: aliados frente a rivales; F3 muestra motivo, objetivo e intención; F12 reinicia.
- F5: isla principal con simulación habitual. En scenes/fase10_dev_lab.tscn, F1 abre inspector de riesgo y telemetría.

No se alteran los controles, escenas, recursos, perfiles de especie ni el sistema de daño. Ver [auditoría](../../auditorias/AUDITORIA_FASE_10_2_5.md).
