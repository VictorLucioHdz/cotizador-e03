# Taller 01-dic: Comparación de paradigmas en el cotizador

**Numero de Control:** `21100233`

---

## Comparación general de los tres enfoques

**Funciones puras con datos inmutables:** Transforman valores de entrada en nuevos valores de salida sin efectos secundarios ni mutación. El estado es inmutable (cada paso produce una nueva estructura), el determinismo es total (misma entrada siempre produce la misma salida) y su facilidad de prueba es muy alta mediante pruebas unitarias simples sin mocks ni sincronización.

**Reglas declarativas:** Describen _qué_ condiciones y relaciones deben cumplirse y el motor de inferencia resuelve _cómo_. No manejan estado mutable sino hechos y reglas del dominio; su determinismo depende del orden de las cláusulas y hechos, y son fáciles de probar de forma aislada aunque hay que cuidar el orden de evaluación y los cortes (`!`).

**Procesos concurrentes:** Dividen el trabajo en unidades independientes (actores o procesos) que se comunican por mensajes. Cada proceso encapsula su propio estado (por ejemplo, un `GenServer`), el determinismo depende de la planificación si no se coordina explícitamente el orden, y probarlos requiere considerar concurrencia, orden de mensajes y posibles condiciones de carrera.

---

## Escenario 1: Agregar un recargo

### Enfoque elegido: **Reglas declarativas** (con respaldo de funciones puras para el cálculo aritmético)

**Justificación:**
Agregar un recargo nuevo (por tipo de carga, zona o condición especial) es un cambio puramente de **reglas de negocio**, no de flujo de control ni de concurrencia. En un enfoque declarativo basta con declarar el nuevo hecho o cláusula (por ejemplo, porcentaje y cuota fija por tipo) sin modificar algoritmos imperativos ni coordinar procesos. Esto mantiene la regla legible, auditable y desacoplada del resto del sistema.

**Limitación:**
El orden de las cláusulas y el uso de cortes (`!`) en Prolog pueden introducir dependencias implícitas: si dos reglas coinciden o una regla nueva se coloca después de una cláusula general con corte, la nueva regla puede quedar inalcanzable o producir resultados inesperados.

**Ejemplo breve del repositorio** (`reglas/cotizador.pl`):
En `reglas/cotizador.pl`, el recargo se consulta de forma declarativa según el tipo de embarque y la base configurada:

```prolog
% base_para_recargo(+BaseTipo, +Flete, +Cuota, -Base)
base_para_recargo(flete, Flete, _, Flete) :- base_recargo(flete), !.
base_para_recargo(subtotal, Flete, Cuota, Base) :-
    base_recargo(subtotal),
    Base is Flete + Cuota.
```

_(De forma complementaria, en `src/cotizador.ts` la función pura `cargo(kg: number)` muestra cómo un cálculo tarifario sin estado también puede expresarse sin mutar datos.)_

---

## Escenario 2: Procesar mil embarques conservando el orden de los rechazos

### Enfoque elegido: **Funciones puras con datos inmutables** (o procesos concurrentes _solo_ si se recopilan resultados en el orden original mediante índices/`Task.async_stream` ordenado)

**Justificación:**
Para mil embarques, el volumen de datos es pequeño y el requerimiento clave es **conservar el orden exacto de los rechazos**. Una tubería de funciones puras (`map` / `filter` / `reduce` sobre una lista inmutable) procesa cada embarque de forma determinista y preserva el orden de entrada de manera natural, sin necesidad de sincronización, colas ni reordenamiento posterior. Si se usaran procesos concurrentes libres (como múltiples `GenServer` o tareas sin ordenamiento), los mensajes de rechazo podrían llegar desordenados según la planificación del runtime.

**Limitación:**
Al ejecutarse de forma secuencial en un solo flujo, no aprovecha múltiples núcleos de CPU si el cálculo por embarque creciera mucho en costo computacional o si los embarques aumentaran en varios órdenes de magnitud.

**Ejemplo breve del repositorio** (`src/cotizador.ts` y contraste con `motor/lib/cotizador/contador.ex`):
En `src/cotizador.ts`, `cargo` transforma la entrada sin mutar estado compartido, lo que permite aplicarla en orden sobre una lista de embarques:

```ts
export function cargo(kg: number): number {
  const bruto = kg * TARIFA_BASE;
  return kg >= 1000 ? bruto * 0.92 : bruto;
}
```

En contraste, cuando sí se requiere estado compartido concurrente, `motor/lib/cotizador/contador.ex` serializa las actualizaciones mediante un `GenServer`:

```elixir
defmodule Cotizador.Contador do
  @moduledoc "Contador concurrente respaldado por un proceso dueño del estado."
  use GenServer

  def incrementar(pid, despues_de_leer \\ fn -> :ok end) do
    despues_de_leer.()
    GenServer.call(pid, :incrementar)
  end

  @impl true
  def handle_call(:incrementar, _from, total), do: {:reply, :ok, total + 1}
end
```
