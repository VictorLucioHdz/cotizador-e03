cat <<'EOF' > talleres/10-nov/23100185/respuestas.md
# Taller 6 · Unificación paso a paso

Número de control: 23100185
Equipo: cotizador-e03

## Paso 2 · Trazar a mano

| # | ¿Unifican? | Ligaduras, o la regla que lo impide |
|---|---|---|
| 1 | Si | `Id = 'EMB-1'`, `P = 5000`, `T = general` |
| 2 | No | Regla 3: mismo nombre (`cotizacion`), pero distinta aridad (2 argumentos contra 3) |
| 3 | Si | `X = a`, `R = [b, c]` |
| 4 | No | Regla 3/4: `[X, Y]` tiene exactamente 2 elementos, mientras que `[a, b, c]` tiene 3 |
| 5 | Si | `Colombia = colombia` (`colombia` es atomo/constante; `Colombia` es variable) |
| 6 | No | Regla 2: `X` se liga a `a` en el primer argumento y luego `a` no unifica con `b` en el segundo |
| 7 | Si | `X = Y` y luego `Y = a`, por lo que `X = a` y `Y = a` |
| 8 | Si | `Id = 'EMB-2'`, `T = 950150` (`_` unifica con `950150` sin generar ligadura nombrada) |
| 9 | No | Regla 2: `T` se liga a `1` en el primer argumento y falla al unificar `1` con `2` en el segundo |
| 10 | No | Regla 4: `[C \| R]` requiere al menos un elemento y no unifica con la lista vacia `[]` |

## Paso 4 · El trazo

`?- aplica_descuento(8000, descuento(8000, 5, mas_de)).`

Primera cláusula que intenta:
`aplica_descuento(PesoKg, descuento(UmbralKg, _, a_partir_de)) :- PesoKg >= UmbralKg.`

Qué pasa en su cabeza:
`PesoKg` se liga con `8000` y `UmbralKg` con `8000`, pero el atomo `a_partir_de` no unifica con `mas_de`. La cabeza falla de inmediato y no se evalua el cuerpo.

Segunda cláusula:
`aplica_descuento(PesoKg, descuento(UmbralKg, _, mas_de)) :- PesoKg > UmbralKg.`

Qué pasa en su cabeza y en su cuerpo:
Prolog hace backtracking a la segunda clausula: `PesoKg = 8000`, `UmbralKg = 8000` y `mas_de` unifica con `mas_de` en la cabeza. Al pasar al cuerpo, se evalua `8000 > 8000`, que resulta falso.

Respuesta final de Prolog:
`false.`
EOF