# frozen_string_literal: true

require_relative 'test_helper'

module BankAccountEngine
  class AccountTest < Minitest::Test
    def setup
      @account = Account.new
    end

    def test_new_account_is_open_with_zero_balance
      assert @account.open?
      refute @account.closed?
      assert_equal 0, @account.balance
    end

    def test_accepts_non_negative_initial_balance
      account = Account.new(initial_balance: 100)
      assert_equal 100, account.balance
    end

    def test_rejects_negative_initial_balance
      assert_raises(InvalidInitialBalanceError) do
        Account.new(initial_balance: -1)
      end
    end

    def test_deposit_increases_balance
      @account.deposit(50)
      @account.deposit(25)

      assert_equal 75, @account.balance
    end

    def test_withdraw_decreases_balance
      account = Account.new(initial_balance: 100)
      account.withdraw(40)

      assert_equal 60, account.balance
    end

    def test_rejects_non_positive_amounts
      assert_raises(InvalidAmountError) { @account.deposit(0) }
      assert_raises(InvalidAmountError) { @account.deposit(-10) }
      assert_raises(InvalidAmountError) { @account.withdraw(0) }
    end

    def test_rejects_withdrawal_when_insufficient_funds
      assert_raises(InsufficientFundsError) do
        @account.withdraw(1)
      end
    end

    def test_close_succeeds_when_balance_is_zero
      @account.close

      assert @account.closed?
      refute @account.open?
    end

    def test_close_rejects_non_zero_balance
      @account.deposit(10)

      assert_raises(AccountNotEmptyError) { @account.close }
      assert @account.open?
    end

    def test_close_rejects_already_closed_account
      @account.close

      assert_raises(AccountAlreadyClosedError) { @account.close }
    end

    def test_closed_account_rejects_deposit_and_withdraw
      @account.close

      assert_raises(AccountClosedError) { @account.deposit(10) }
      assert_raises(AccountClosedError) { @account.withdraw(10) }
    end

    def test_concurrent_deposits_and_withdrawals_maintain_correct_balance
      account = Account.new(initial_balance: 1_000)
      thread_count = 50
      operations_per_thread = 100

      threads = thread_count.times.map do
        Thread.new do
          operations_per_thread.times do
            account.deposit(1)
            account.withdraw(1)
          end
        end
      end

      threads.each(&:join)

      assert_equal 1_000, account.balance
    end
  end
end
