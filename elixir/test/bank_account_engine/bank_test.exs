defmodule BankAccountEngine.BankTest do
  use ExUnit.Case, async: false

  alias BankAccountEngine.{Account, Bank}

  test "open_account returns a lookup-able account" do
    assert {:ok, account_id, pid} = Bank.open_account(initial_balance: 100)
    assert {:ok, ^pid} = Bank.lookup(account_id)
    assert Account.balance(pid) == 100
    assert account_id in Bank.list_account_ids()
  end

  test "lookup returns not_found for unknown account" do
    assert {:error, :not_found} = Bank.lookup(9_999_999_999)
  end

  test "rejects negative initial balance via Bank" do
    assert {:error, {%BankAccountEngine.Errors.InvalidInitialBalanceError{}, _}} =
             Bank.open_account(initial_balance: -1)
  end
end
