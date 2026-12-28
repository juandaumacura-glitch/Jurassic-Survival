# Bucle de juego (propuesta para revisar)

**Objetivo:** escapar de la isla.

**Bucle:** explorar una zona → escuchar y observar a los dinosaurios → conseguir un objeto o arma del entorno → evitar, distraer o ahuyentar → abrir el paso a la siguiente zona.

## Reglas
1. Todo lo que se agarra es físico.
2. La munición es escasa: el combate es el último recurso.
3. Un dinosaurio herido puede huir; matarlo no es la meta.
4. Se lleva un solo objeto en la mano.
5. La información en pantalla es mínima.

## Para la Fase 5
- Estados: deambular, investigar, amenazar, atacar, huir.
- Cada estado dura un mínimo antes de poder cambiar.
- Vista (con línea de visión) y oído por separado.
- El daño entra por `apply_damage(cantidad, punto, direccion)`.
