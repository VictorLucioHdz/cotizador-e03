# Taller 6 · Unificación paso a paso

Número de control: 21100233
Equipo: Victor Armando Lucio Hernandez

## Paso 2 · Trazar a mano

| # | ¿Unifican? | Ligaduras, o la regla que lo impide |
|---|---|---|
| 1 | Sí | `Id = 'EMB-1'`, `P = 5000`, `T = general` |
| 2 | No | Regla 3: mismo nombre (`cotizacion`), pero distinto número de argumentos (2 contra 3) |
| 3 | Sí | `X = a`, `R = [b, c]` |
| 4 | No | Regla 4: `[X, Y]` exige exactamente 2 elementos y `[a, b, c]` tiene 3 |
| 5 | Sí | `Colombia = colombia` (`colombia` es constante y `Colombia` es variable) |
| 6 | No | Regla 1 y 2: `X` se liga a `a` en el primer argumento; en el segundo `X` ya vale `a` y `a` no unifica con `b` |
| 7 | Sí | `X = a`, `Y = a` (primero `X = Y`, luego `Y = a`) |
| 8 | Sí | `Id = 'EMB-2'`, `T = 950150` (`_` unifica con `950150` sin ligarse) |
| 9 | No | Regla 1 y 2: `T` se liga a `1` en el primer argumento de `cotizacion`; en el segundo `T` (`1`) no unifica con `2` |
| 10 | No | Regla 4: `[C \| R]` requiere al menos un elemento y la lista vacía `[]` no tiene ninguno |

## Paso 4 · El trazo

`?- aplica_descuento(8000, descuento(8000, 5, mas_de)).`

Primera cláusula que intenta:
`aplica_descuento(Peso, descuento(U, _, a_partir_de)) :- Peso >= U.`

Qué pasa en su cabeza:
Intenta unificar `Peso` con `8000` (éxito), `U` con `8000` (éxito), `_` con `5` (éxito), y el átomo `a_partir_de` con `mas_de` (falla porque son constantes distintas). Como la cabeza falla, no evalúa el cuerpo y hace backtracking a la siguiente cláusula.

Segunda cláusula:
`aplica_descuento(Peso, descuento(U, _, mas_de)) :- Peso > U.`

Qué pasa en su cabeza y en su cuerpo:
En la cabeza unifica `Peso = 8000`, `U = 8000`, `_ = 5` y `mas_de = mas_de` (éxito). Luego pasa al cuerpo y evalúa `8000 > 8000`, lo cual es falso.

Respuesta final de Prolog:
`false.`
