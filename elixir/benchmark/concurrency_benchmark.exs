# Demonstrates concurrent access under load and checks the final balance.
# Run from the elixir directory:
#
#   mix run benchmark/concurrency_benchmark.exs
#
alias BankAccountEngine.Account

process_count = 50
operations_per_process = 1_000
initial_balance = 10_000

{:ok, pid} = Account.start_link(initial_balance: initial_balance)

{elapsed_us, _} =
  :timer.tc(fn ->
    1..process_count
    |> Task.async_stream(
      fn _ ->
        Enum.each(1..operations_per_process, fn _ ->
          Account.deposit(pid, 1)
          Account.withdraw(pid, 1)
        end)
      end,
      timeout: :infinity,
      max_concurrency: process_count
    )
    |> Stream.run()
  end)

expected = initial_balance
actual = Account.balance(pid)
elapsed_sec = elapsed_us / 1_000_000
total_ops = process_count * operations_per_process * 2

IO.puts("Processes:  #{process_count}")
IO.puts("Operations: #{operations_per_process} per process (#{total_ops} total)")
IO.puts("Expected balance: #{expected}")
IO.puts("Actual balance:   #{actual}")
IO.puts(:io_lib.format("Elapsed: ~.4f sec~n", [elapsed_sec]))

if actual == expected do
  IO.puts("Result: balance correct under concurrent load")
else
  IO.puts(:stderr, "Result: balance mismatch — possible race condition")
  System.halt(1)
end
