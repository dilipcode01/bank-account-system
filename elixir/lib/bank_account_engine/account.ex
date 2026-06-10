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
  def deposit(server, amount), do: GenServer.call(server, {:deposit, amount})

  @doc "Withdraws a positive amount. Returns the new balance."
  @spec withdraw(GenServer.server(), number()) :: non_neg_integer()
  def withdraw(server, amount), do: GenServer.call(server, {:withdraw, amount})

  @doc "Closes the account when the balance is zero."
  @spec close(GenServer.server()) :: :ok
  def close(server), do: GenServer.call(server, :close)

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
    new_state = deposit_state(state, amount)
    {:reply, new_state.balance, new_state}
  end

  def handle_call({:withdraw, amount}, _from, state) do
    new_state = withdraw_state(state, amount)
    {:reply, new_state.balance, new_state}
  end

  def handle_call(:close, _from, state) do
    new_state = close_state(state)
    {:reply, :ok, new_state}
  end

  # -- Private ------------------------------------------------------------------

  defp assert_open!(%{state: @state_closed}), do: raise(AccountClosedError)
  defp assert_open!(_), do: :ok

  defp validate_amount!(amount) when is_number(amount) and amount > 0, do: :ok
  defp validate_amount!(_), do: raise(InvalidAmountError)

  defp deposit_state(%{state: account_state, balance: balance} = state, amount) do
    assert_open!(%{state: account_state})
    validate_amount!(amount)
    %{state | balance: balance + amount}
  end

  defp withdraw_state(%{state: account_state, balance: balance} = state, amount) do
    assert_open!(%{state: account_state})
    validate_amount!(amount)

    if balance < amount do
      raise InsufficientFundsError
    end

    %{state | balance: balance - amount}
  end

  defp close_state(%{state: @state_closed}), do: raise(AccountAlreadyClosedError)

  defp close_state(%{balance: balance}) when balance != 0, do: raise(AccountNotEmptyError)

  defp close_state(state), do: %{state | state: @state_closed}
end
