defmodule Cotizador.CarreraTest do
  use ExUnit.Case, async: true

  alias Cotizador.Contador

  test "dos incrementos concurrentes producen total 2 sin actualización perdida" do
    contador = Contador.nuevo()
    prueba = self()

    tarea = fn ->
      Contador.incrementar(contador, fn ->
        send(prueba, {:leyo, self()})

        receive do
          :continuar -> :ok
        after
          1_000 -> raise "tiempo de espera agotado esperando :continuar"
        end
      end)
    end

    p1 = spawn_link(tarea)
    p2 = spawn_link(tarea)

    ref1 = Process.monitor(p1)
    ref2 = Process.monitor(p2)

    assert_receive {:leyo, ^p1}, 1_000
    assert_receive {:leyo, ^p2}, 1_000

    send(p1, :continuar)
    send(p2, :continuar)

    assert_receive {:DOWN, ^ref1, :process, ^p1, :normal}, 1_000
    assert_receive {:DOWN, ^ref2, :process, ^p2, :normal}, 1_000

    assert Contador.total(contador) == 2
  end
end
