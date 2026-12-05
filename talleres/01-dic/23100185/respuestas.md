# Taller 9 · Elegir el modelo correcto

Nombre: Diego Alonso Molina Gaytán
Número de control: 23100185
Equipo: cotizador-e03

## Las tres formas de resolverlo

Antes de elegir, así entiendo cada forma:

| Forma | Cómo funciona | Lo bueno | Lo malo |
|---|---|---|---|
| Funciones puras con datos inmutables | Una función recibe datos, calcula y devuelve un resultado nuevo. No cambia nada por fuera. | Es fácil de probar y de entender. Con las mismas entradas siempre da lo mismo. | Si la regla cambia, hay que cambiar el código. Por sí sola no aprovecha varios núcleos. |
| Reglas declarativas | Se escriben hechos y reglas. El motor decide cómo usarlos. Ejemplo: `recargo(refrigerada, 12, 15000).` | Cambiar una regla es cambiar un dato, no el algoritmo. Se lee como el negocio. | Hay que integrar otro lenguaje o motor. Puede ser más difícil de depurar. |
| Procesos concurrentes | Varios procesos trabajan al mismo tiempo y luego se juntan los resultados. | Aprovecha varios núcleos del procesador. Sirve para mucho trabajo repetido. | Hay que cuidar el orden, los errores y los tiempos de espera. Es más difícil de probar. |

## Escenario 1 · Agregar un recargo

### Cómo lo resolvería cada forma

- **Funciones puras:** agregaría el recargo en el mapa de reglas y una función lo leería. En mi repositorio ya pasa algo así: `recargo_cfg = Map.fetch!(reglas.recargo, embarque.tipo)`. Es simple y directo.
- **Reglas declarativas:** agregaría un hecho `recargo(nuevo_tipo, Pct, Fija).` y una regla que lo use. El cálculo no cambia.
- **Procesos concurrentes:** podría tener un proceso que guarde la tabla de recargos, pero sería usar una herramienta complicada para un dato que casi no cambia.

### Mi elección

**Reglas declarativas.**

### Por qué

Un recargo es una regla del negocio, no un paso del programa. Si mañana cambia el porcentaje de la carga refrigerada o aparece un tipo nuevo, lo natural es agregar o modificar un hecho, no reescribir la función de cálculo. En mi repositorio los recargos ya están separados como datos en `reglas/variante.pl`, y la regla que los usa está en `reglas/cotizador.pl`. Eso hace que el cambio sea pequeño y fácil de revisar.

En el motor de Elixir también se leen como datos con `Map.fetch!(reglas.recargo, embarque.tipo)`, pero la versión declarativa expresa la regla de forma más directa.

### Limitación

El sistema queda en dos lenguajes: Elixir para el motor y Prolog para las reglas. Hay que integrarlos y mantenerlos sincronizados. Si alguien cambia una regla en un lado y olvida el otro, los resultados pueden no coincidir. Además, depurar Prolog es más difícil para quien no lo conoce.

### Ejemplo de mi repositorio

```prolog
% reglas/variante.pl
recargo(refrigerada, 12, 15000).
recargo(peligrosa, 25, 50000).
```

```prolog
% reglas/cotizador.pl
calcular_recargo(Tipo, Flete, Cuota, Recargo) :-
    base_recargo(BaseTipo),
    base_monto(BaseTipo, Flete, Cuota, Base),
    recargo(Tipo, Pct, Fija),
    pct(Base, Pct, PRec),
    Recargo is PRec + Fija.
```

Para agregar un recargo nuevo, solo agrego otro hecho `recargo(...)`. La regla `calcular_recargo` no cambia.

## Escenario 2 · Procesar mil embarques y conservar el orden de los rechazos

### Cómo lo resolvería cada forma

- **Funciones puras:** recorro la lista con `Enum.reduce`. Como voy uno por uno, el orden se conserva. Al final invierto la lista de rechazos porque los voy guardando al inicio. Es la forma más simple y segura.
- **Reglas declarativas:** en Prolog, `resumen/2` recorre la lista con recursión y `rechazados/2` va sacando los errores en orden. También conserva el orden, pero para mil embarques puede ser más lento y la integración con Elixir es más trabajo.
- **Procesos concurrentes:** reparto la lista en varias tareas. Cada tarea cotiza una parte. Para no perder el orden, cada resultado lleva el índice original del embarque. Al final se juntan y se ordenan por índice antes de armar el resumen.

### Mi elección

**Procesos concurrentes, guardando el índice original de cada embarque.**

### Por qué

Mil embarques son muchos y cada uno se puede cotizar sin depender de los demás. La concurrencia puede repartir el trabajo entre varios núcleos del procesador y terminar más rápido. Para conservar el orden no necesito que las tareas terminen en orden: necesito saber de qué embarque salió cada resultado. Por eso guardo el índice y rearmo la lista antes de reducir.

En el taller 8 ya trabajé con un proceso dueño del total (`Cotizador.Contador`). La misma idea de procesos se puede usar aquí, pero ahora necesito juntar muchos resultados y conservar su orden.

### Limitación

Es más complejo que la versión secuencial. Hay que manejar tareas que fallan, tiempos de espera y el orden de los resultados. Si se olvida el índice, los rechazos pueden salir en cualquier orden. Además, para solo mil embarques la ganancia puede ser pequeña; hay que medir antes de complicar el código. Si el orden fuera lo único importante, la versión secuencial sería más segura.

### Ejemplo de mi repositorio

```elixir
# motor/lib/cotizador.ex
def resumen(lote, reglas) do
  acumulador_inicial = %{cotizados: 0, rechazados: [], total: 0, por_puente: %{}}

  lote
  |> Enum.reduce(acumulador_inicial, fn embarque, acc ->
    acumular(cotizar(embarque, reglas), acc, embarque)
  end)
  |> Map.update!(:rechazados, &Enum.reverse/1)
end

defp acumular({:error, motivo}, acc, embarque) do
  %{acc | rechazados: [{embarque.id, motivo} | acc.rechazados]}
end
```

Esta es mi versión secuencial. `Enum.reduce` recorre en orden y `Enum.reverse` deja los rechazos en el orden en que llegaron. Para la versión concurrente, la idea es la misma: cada resultado lleva su índice y al final se ordena por índice antes de reducir. Así el resultado es igual, pero repartiendo el trabajo.

## Resumen de mis decisiones

| Escenario | Enfoque elegido | Por qué | Limitación principal |
|---|---|---|---|
| Agregar un recargo | Reglas declarativas | El recargo es una regla de negocio y se cambia como dato, no como código. | Hay que integrar y mantener Prolog y Elixir. |
| Procesar mil embarques | Procesos concurrentes con índice | Aprovecha varios núcleos y el índice conserva el orden. | Más complejo; hay que manejar errores y tiempos de espera. |

## Conclusión

No hay una forma que sea mejor para todo. Para una regla que cambia seguido, lo declarativo es más claro. Para mucho trabajo repetido, los procesos ayudan, pero solo si se cuida el orden. Las funciones puras son la base del cálculo: no guardan estado y por eso son fáciles de probar y de usar desde otros modelos.
