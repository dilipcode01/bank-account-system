defmodule BankAccountEngine.Bank do
  @moduledoc """
  Opens and looks up bank accounts supervised by OTP.

  Each account runs under a `DynamicSupervisor` and is registered in a
  `Registry` by a unique account id. This is the typical production pattern for
  managing many short- or long-lived processes safely.

  ## Example

      {:ok, account_id, pid} = BankAccountEngine.Bank.open_account(initial_balance: 100)
      {:ok, pid} = BankAccountEngine.Bank.lookup(account_id)
      BankAccountEngine.Account.deposit(pid, 50)

  Start the application before calling these functions:

      Application.ensure_all_started(:bank_account_engine)
  """

  @registry BankAccountEngine.AccountRegistry
  @supervisor BankAccountEngine.AccountSupervisor

  @doc """
  Opens a new account and returns `{:ok, account_id, pid}`.

  Options:

    * `:initial_balance` - starting balance (default `0`)
  """
  @spec open_account(keyword()) :: {:ok, pos_integer(), pid()} | {:error, term()}
  def open_account(opts \\ []) do
    account_id = System.unique_integer([:positive])
    initial_balance = Keyword.get(opts, :initial_balance, 0)

    child_spec = %{
      id: account_id,
      start: {
        BankAccountEngine.Account,
        :start_link,
        [[initial_balance: initial_balance, name: via_name(account_id)]]
      }
    }

    case DynamicSupervisor.start_child(@supervisor, child_spec) do
      {:ok, pid} -> {:ok, account_id, pid}
      error -> error
    end
  end

  @doc "Looks up an account process by id."
  @spec lookup(pos_integer()) :: {:ok, pid()} | {:error, :not_found}
  def lookup(account_id) do
    case Registry.lookup(@registry, account_id) do
      [{pid, _}] -> {:ok, pid}
      [] -> {:error, :not_found}
    end
  end

  @doc "Returns all open account ids currently registered."
  @spec list_account_ids() :: [pos_integer()]
  def list_account_ids do
    Registry.select(@registry, [{{:"$1", :_, :_}, [], [:"$1"]}])
  end

  defp via_name(account_id), do: {:via, Registry, {@registry, account_id}}
end
