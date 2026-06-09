# frozen_string_literal: true

require 'bigdecimal'

module BankAccountEngine
  class Account
    attr_reader :balance

    def initialize(initial_balance: 0)
      raise InvalidInitialBalanceError if initial_balance.negative?

      @balance = to_amount(initial_balance)
      @closed = false
    end

    def open?
      !@closed
    end

    def closed?
      @closed
    end

    def deposit(amount)
      assert_open!
      validate_amount!(amount)

      @balance += to_amount(amount)
      @balance
    end

    def withdraw(amount)
      assert_open!
      validate_amount!(amount)

      amount = to_amount(amount)
      raise InsufficientFundsError if @balance < amount

      @balance -= amount
      @balance
    end

    def close
      raise AccountAlreadyClosedError if @closed
      raise AccountNotEmptyError unless @balance.zero?

      @closed = true
      self
    end

    private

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
