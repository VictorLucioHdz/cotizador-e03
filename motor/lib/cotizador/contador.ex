defmodule Cotizador.Contador do
  @moduledoc "Contador concurrente respaldado por un proceso dueño del estado."
  use GenServer

  def nuevo do
    {:ok, pid} = GenServer.start_link(__MODULE__, 0)
    pid
  end

  def total(pid), do: GenServer.call(pid, :total)

  def incrementar(pid, despues_de_leer \\ fn -> :ok end) do
    # El callback corre en el proceso que llama, fuera del proceso dueño del total.
    despues_de_leer.()
    GenServer.call(pid, :incrementar)
  end

  @impl true
  def init(inicial), do: {:ok, inicial}

  @impl true
  def handle_call(:total, _from, total), do: {:reply, total, total}

  @impl true
  def handle_call(:incrementar, _from, total), do: {:reply, :ok, total + 1}
end
