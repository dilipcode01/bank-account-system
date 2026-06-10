defmodule BankAccountEngine.AccountTest do
  use ExUnit.Case, async: true

  alias BankAccountEngine.Account

  alias BankAccountEngine.Errors.{
    AccountAlreadyClosedError,
    AccountClosedError,
    AccountNotEmptyError,
    InsufficientFundsError,
    InvalidAmountError,
    InvalidInitialBalanceError
  }

  setup do
    {:ok, account} = start_supervised({Account, [initial_balance: 0]}, id: :default_account)
    %{account: account}
  end

  test "new account is open with zero balance", %{account: account} do
    assert Account.open?(account)
    refute Account.closed?(account)
    assert Account.balance(account) == 0
  end

  test "accepts non-negative initial balance" do
    {:ok, account} = start_supervised({Account, [initial_balance: 100]}, id: :funded_account)
    assert Account.balance(account) == 100
  end

  test "rejects negative initial balance" do
    assert {:error, {{%InvalidInitialBalanceError{}, _}, _}} =
             start_supervised({Account, [initial_balance: -1]}, id: :invalid_account)
  end

  test "deposit increases balance", %{account: account} do
    assert Account.deposit(account, 50) == 50
    assert Account.deposit(account, 25) == 75
    assert Account.balance(account) == 75
  end

  test "withdraw decreases balance" do
    {:ok, account} = start_supervised({Account, [initial_balance: 100]}, id: :withdraw_account)
    assert Account.withdraw(account, 40) == 60
    assert Account.balance(account) == 60
  end

  test "rejects non-positive amounts", %{account: account} do
    assert_raise InvalidAmountError, fn -> Account.deposit(account, 0) end
    assert_raise InvalidAmountError, fn -> Account.deposit(account, -10) end
    assert_raise InvalidAmountError, fn -> Account.withdraw(account, 0) end
  end

  test "rejects withdrawal when insufficient funds", %{account: account} do
    assert_raise InsufficientFundsError, fn ->
      Account.withdraw(account, 1)
    end
  end

  test "close succeeds when balance is zero", %{account: account} do
    assert :ok = Account.close(account)
    assert Account.closed?(account)
    refute Account.open?(account)
  end

  test "close rejects non-zero balance", %{account: account} do
    Account.deposit(account, 10)

    assert_raise AccountNotEmptyError, fn ->
      Account.close(account)
    end

    assert Account.open?(account)
  end

  test "close rejects already closed account", %{account: account} do
    :ok = Account.close(account)

    assert_raise AccountAlreadyClosedError, fn ->
      Account.close(account)
    end
  end

  test "closed account rejects deposit and withdraw", %{account: account} do
    :ok = Account.close(account)

    assert_raise AccountClosedError, fn -> Account.deposit(account, 10) end
    assert_raise AccountClosedError, fn -> Account.withdraw(account, 10) end
  end

  test "concurrent deposits and withdrawals maintain correct balance" do
    {:ok, account} =
      start_supervised({Account, [initial_balance: 1_000]}, id: :concurrent_account)

    1..50
    |> Task.async_stream(
      fn _ ->
        Enum.each(1..100, fn _ ->
          Account.deposit(account, 1)
          Account.withdraw(account, 1)
        end)
      end,
      timeout: :infinity
    )
    |> Stream.run()

    assert Account.balance(account) == 1_000
  end
end
