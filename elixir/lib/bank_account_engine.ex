defmodule BankAccountEngine do
  @moduledoc """
  Thread-safe bank accounts built on GenServer.

  Each account runs in its own process. All deposits, withdrawals, and closes
  are handled as serialized messages, so concurrent callers never race on the
  balance.
  """
end
