defmodule Cotizador.CarreraTest do
  use ExUnit.Case, async: true

  alias Cotizador.Contador

  @espera 1_000

  test "dos incrementos concurrentes dan 2 sin actualización perdida" do
    contador = Contador.nuevo()
    prueba = self()

    trabajo = fn ->
      Contador.incrementar(contador, fn ->
        send(prueba, {:leyo, self()})

        receive do
          :continuar -> :ok
        after
          @espera -> raise "la prueba no liberó al proceso"
        end
      end)
    end

    p1 = spawn_link(trabajo)
    p2 = spawn_link(trabajo)

    ref1 = Process.monitor(p1)
    ref2 = Process.monitor(p2)

    assert_receive {:leyo, ^p1}, @espera
    assert_receive {:leyo, ^p2}, @espera

    send(p1, :continuar)
    send(p2, :continuar)

    assert_receive {:DOWN, ^ref1, :process, ^p1, :normal}, @espera
    assert_receive {:DOWN, ^ref2, :process, ^p2, :normal}, @espera

    assert Contador.total(contador) == 2
  end
end
