# frozen_string_literal: true

require 'bigdecimal'

module BankAccountEngine
  class Account
    def initialize(initial_balance: 0)
      raise InvalidInitialBalanceError if initial_balance.negative?

      @mutex = Mutex.new
      @balance = to_amount(initial_balance)
      @closed = false
    end

    def balance
      synchronize { @balance }
    end

    def open?
      synchronize { !@closed }
    end

    def closed?
      synchronize { @closed }
    end

    def deposit(amount)
      synchronize do
        assert_open!
        validate_amount!(amount)

        @balance += to_amount(amount)
        @balance
      end
    end

    def withdraw(amount)
      synchronize do
        assert_open!
        validate_amount!(amount)

        amount = to_amount(amount)
        raise InsufficientFundsError if @balance < amount

        @balance -= amount
        @balance
      end
    end

    def close
      synchronize do
        raise AccountAlreadyClosedError if @closed
        raise AccountNotEmptyError unless @balance.zero?

        @closed = true
        self
      end
    end

    private

    def synchronize(&block)
      @mutex.synchronize(&block)
    end

    def assert_open!
      raise AccountClosedError if @closed
    end

    def validate_amount!(amount)
      raise InvalidAmountError unless amount.is_a?(Numeric) && amount.positive?
    end

    def to_amount(value)
      BigDecimal(value.to_s)
    end
  end
end
