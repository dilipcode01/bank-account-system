defmodule BankAccountEngine.Account do
  @moduledoc """
  A bank account backed by a GenServer.

  Each account runs in its own process. Deposits, withdrawals, and closes are
  handled as `GenServer.call/2` messages, which are processed one at a time.
  Concurrent callers — from any process — never race on the balance.

  ## Example

      {:ok, account} = BankAccountEngine.Account.start_link(initial_balance: 100)
      BankAccountEngine.Account.deposit(account, 50)
      BankAccountEngine.Account.balance(account)
      # => 150

  Accounts are open on creation. Close is only allowed when the balance is zero.
  """
  use GenServer

  alias BankAccountEngine.Errors.{
    AccountAlreadyClosedError,
    AccountClosedError,
    AccountNotEmptyError,
    InsufficientFundsError,
    InvalidAmountError,
    InvalidInitialBalanceError
  }

  @state_open :open
  @state_closed :closed

  # -- Client API --------------------------------------------------------------

  @doc "Starts an open account with an optional initial balance (default 0)."
  @spec start_link(keyword()) :: GenServer.on_start()
  def start_link(opts \\ []) do
    {initial_balance, opts} = Keyword.pop(opts, :initial_balance, 0)
    GenServer.start_link(__MODULE__, initial_balance, opts)
  end

  @doc "Returns the current balance."
  @spec balance(GenServer.server()) :: non_neg_integer()
  def balance(server), do: GenServer.call(server, :balance)

  @doc "Returns true while the account accepts deposits and withdrawals."
  @spec open?(GenServer.server()) :: boolean()
  def open?(server), do: GenServer.call(server, :open?)

  @doc "Returns true after the account has been closed."
  @spec closed?(GenServer.server()) :: boolean()
  def closed?(server), do: GenServer.call(server, :closed?)

  @doc "Deposits a positive amount. Returns the new balance."
  @spec deposit(GenServer.server(), number()) :: non_neg_integer()
  def deposit(server, amount) do
    server
    |> GenServer.call({:deposit, amount})
    |> unwrap!()
  end

  @doc "Withdraws a positive amount. Returns the new balance."
  @spec withdraw(GenServer.server(), number()) :: non_neg_integer()
  def withdraw(server, amount) do
    server
    |> GenServer.call({:withdraw, amount})
    |> unwrap!()
  end

  @doc "Closes the account when the balance is zero."
  @spec close(GenServer.server()) :: :ok
  def close(server) do
    server
    |> GenServer.call(:close)
    |> unwrap!()
  end

  # -- Server -------------------------------------------------------------------

  @impl true
  def init(initial_balance) do
    if initial_balance < 0 do
      raise InvalidInitialBalanceError
    end

    {:ok, %{balance: initial_balance, state: @state_open}}
  end

  @impl true
  def handle_call(:balance, _from, %{balance: balance} = state) do
    {:reply, balance, state}
  end

  def handle_call(:open?, _from, %{state: account_state} = state) do
    {:reply, account_state == @state_open, state}
  end

  def handle_call(:closed?, _from, %{state: account_state} = state) do
    {:reply, account_state == @state_closed, state}
  end

  def handle_call({:deposit, amount}, _from, state) do
    reply(state, deposit_state(state, amount))
  end

  def handle_call({:withdraw, amount}, _from, state) do
    reply(state, withdraw_state(state, amount))
  end

  def handle_call(:close, _from, state) do
    reply(state, close_state(state))
  end

  # -- Private ------------------------------------------------------------------

  defp reply(_state, {:ok, new_state, value}), do: {:reply, {:ok, value}, new_state}

  defp reply(state, {:error, exception}), do: {:reply, {:error, exception}, state}

  defp unwrap!({:ok, value}), do: value
  defp unwrap!({:error, exception}), do: raise(exception)

  defp deposit_state(%{state: account_state, balance: balance} = state, amount) do
    with :ok <- assert_open(account_state),
         :ok <- validate_amount(amount) do
      new_state = %{state | balance: balance + amount}
      {:ok, new_state, new_state.balance}
    end
  end

  defp withdraw_state(%{state: account_state, balance: balance} = state, amount) do
    with :ok <- assert_open(account_state),
         :ok <- validate_amount(amount),
         :ok <- assert_sufficient_funds(balance, amount) do
      new_state = %{state | balance: balance - amount}
      {:ok, new_state, new_state.balance}
    end
  end

  defp close_state(%{state: @state_closed}) do
    {:error, AccountAlreadyClosedError.exception([])}
  end

  defp close_state(%{balance: balance}) when balance != 0 do
    {:error, AccountNotEmptyError.exception([])}
  end

  defp close_state(state) do
    new_state = %{state | state: @state_closed}
    {:ok, new_state, :ok}
  end

  defp assert_open(@state_closed), do: {:error, AccountClosedError.exception([])}
  defp assert_open(@state_open), do: :ok

  defp validate_amount(amount) when is_number(amount) and amount > 0, do: :ok
  defp validate_amount(_), do: {:error, InvalidAmountError.exception([])}

  defp assert_sufficient_funds(balance, amount) when balance >= amount, do: :ok
  defp assert_sufficient_funds(_, _), do: {:error, InsufficientFundsError.exception([])}
end
