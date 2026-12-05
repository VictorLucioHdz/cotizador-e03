defmodule Cotizador.Lote do
  @moduledoc """
  Procesamiento concurrente de lotes de embarques para cotización.
  """

  @doc """
  Cotiza un lote de embarques de forma concurrente preservando el orden
  de los rechazos y el formato exacto del resumen de `Cotizador.resumen/2`.
  """
  def resumen(lote, reglas) do
    acumulador_inicial = %{
      cotizados: 0,
      rechazados: [],
      total: 0,
      por_puente: %{}
    }

    lote
    |> Task.async_stream(
      fn embarque ->
        {embarque, Cotizador.cotizar(embarque, reglas)}
      end,
      ordered: true,
      on_timeout: :kill_task
    )
    |> Enum.reduce(acumulador_inicial, fn
      {:ok, {embarque, resultado}}, acc ->
        acumular(resultado, acc, embarque)

      {:exit, reason}, _acc ->
        raise "Error en tarea de cotización: #{inspect(reason)}"
    end)
    |> Map.update!(:rechazados, &Enum.reverse/1)
  end

  defp acumular({:ok, cotizacion}, acc, embarque) do
    nuevo_desglose =
      Map.update(acc.por_puente, embarque.puente, cotizacion.total, &(&1 + cotizacion.total))

    %{
      acc
      | cotizados: acc.cotizados + 1,
        total: acc.total + cotizacion.total,
        por_puente: nuevo_desglose
    }
  end

  defp acumular({:error, motivo}, acc, embarque) do
    %{
      acc
      | rechazados: [{embarque.id, motivo} | acc.rechazados]
    }
  end
end
