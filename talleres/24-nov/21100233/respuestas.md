# Taller 8 · Actualización perdida

Nombre: Victor Armando Lucio Hernandez
Número de control: 21100233
Equipo: 03

## Qué pasa cuando dos procesos leen el mismo valor

En la versión con `:ets`, `incrementar/2` primero lee el valor actual, luego corre el callback y hasta el final escribe `actual + 1`. Si dos procesos entran al mismo tiempo pasa esto:

1. El proceso 1 lee el total actual de la tabla, que es `0`.
2. Antes de que el proceso 1 alcance a escribir, el proceso 2 también lee el total y recibe `0`.
3. Ambos corren su callback.
4. El proceso 1 escribe `0 + 1` y deja el total en `1`.
5. El proceso 2 escribe `0 + 1` encima y vuelve a dejar el total en `1`.

Como los dos leyeron `0` antes de que alguno escribiera, el resultado final queda en `1` en lugar de `2` y se pierde uno de los incrementos.

## La prueba que falla (`motor/test/carrera_test.exs`)

En `carrera_test.exs` lancé dos procesos (`p1` y `p2`) que llaman a `Contador.incrementar/2`. Usando el callback `despues_de_leer`, cada proceso le avisa al test que ya leyó (`send(prueba, {:leyo, self()})`) y se queda esperando el mensaje `:continuar` con `after 1_000` (sin `Process.sleep`). Cuando el test recibe los dos avisos, suelta a ambos procesos al mismo tiempo, espera a que terminen con `Process.monitor` y revisa que `Contador.total(contador) == 2`. Con `:ets` falla porque da `1`.

## Cómo se corrigió (`motor/lib/cotizador/contador.ex`)

Cambié `Cotizador.Contador` para usar un `GenServer` que sea el único dueño del total. `nuevo/0` arranca el proceso en `0` y devuelve su `pid`, `total/1` pide el valor con `GenServer.call(pid, :total)` y `incrementar/2` primero ejecuta `despues_de_leer.()` afuera y luego manda `GenServer.call(pid, :incrementar)` para sumar `1` de forma ordenada dentro del proceso. Así no se pierden incrementos y el callback tampoco bloquea al proceso del contador.

## Commit de la prueba que falla

- https://github.com/VictorLucioHdz/cotizador-e03/commit/dd2014b
