# Taller 8 · Actualización perdida

Nombre: Diego Alonso Molina Gaytan
Número de control: 23100185
Equipo: cotizador-e03

## Qué pasa cuando dos procesos leen el mismo valor

El contador guarda el total en una tabla ETS. La función `incrementar/2` hace tres cosas:

1. Lee el total actual.
2. Ejecuta el callback `despues_de_leer`.
3. Escribe el total leído más uno.

Si dos procesos hacen esto al mismo tiempo, puede pasar lo siguiente:

1. El proceso 1 lee el total: `0`.
2. El proceso 2 lee el total antes de que el proceso 1 escriba también `0`.
3. Los dos ejecutan su callback.
4. El proceso 1 escribe `0 + 1 = 1`.
5. El proceso 2 escribe `0 + 1 = 1` encima.

Al final el total queda en `1`, no en `2`. Se perdió un incremento porque los dos leyeron el mismo valor antes de escribir.

## La prueba que falla

La prueba está en `motor/test/carrera_test.exs`. Hace esto:

- Crea un contador nuevo.
- Lanza dos procesos con `spawn_link`.
- Cada proceso llama a `Contador.incrementar/2`.
- El callback del contador avisa a la prueba que ya leyó y espera el mensaje `:continuar`.
- La prueba espera los dos avisos y hasta entonces libera a los dos procesos.
- Espera a que los dos terminen con `Process.monitor` y `assert_receive`.
- Al final comprueba que `Contador.total(contador) == 2`.

No usa `Process.sleep/1`. Todas las esperas tienen límite de tiempo con `after` y `assert_receive`.

Con la versión de ETS, la prueba falla porque el total queda en `1`

## La corrección

Cambié `Cotizador.Contador` para que use un `GenServer`. Ahora un solo proceso es dueño del total:

- `nuevo/0` arranca el proceso en `0` y devuelve su `pid`.
- `total/1` pide el total con `GenServer.call(pid, :total)`.
- `incrementar/2` ejecuta primero el callback `despues_de_leer.()` y después manda `GenServer.call(pid, :incrementar)`.

El callback se ejecuta antes de la llamada al `GenServer`, en el proceso que está incrementando. Así el proceso dueño del total no se queda esperando a la prueba. Los incrementos llegan uno por uno, se suman de forma ordenada y ninguno se pierde.

La firma pública no cambió: siguen siendo `nuevo/0`, `total/1` e `incrementar/2`. Por eso la misma prueba sirve antes y después de la corrección.

## Resultado

- Con la versión de ETS: `1 test, 1 failure` (total `1` en lugar de `2`).
- Con la corrección: `1 test, 1 passed`.
- Suite completa: `17 tests, 0 failures`.

## Enlaces

- Commit de la prueba que falla: https://github.com/VictorLucioHdz/cotizador-e03/commit/09dad1f3f543666a0e17e5158b5c9607ba18a233
- Commit de la corrección: https://github.com/VictorLucioHdz/cotizador-e03/commit/83d5cb313a8c3c66cf70d06f0ac58ef43ab5db2a
