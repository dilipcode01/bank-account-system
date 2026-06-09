# frozen_string_literal: true

require 'bigdecimal'

module BankAccountEngine
  # A thread-safe bank account.
  #
  # An account is open on creation. Deposits and withdrawals are allowed while
  # open. Close is only permitted when the balance is zero; after closing, all
  # money operations raise AccountClosedError.
  #
  # Concurrent access (e.g. mobile app + web + background jobs in the same
  # process) is serialised with a Mutex so balance reads and writes cannot
  # race.
  class Account
    STATE_OPEN = :open
    STATE_CLOSED = :closed
    private_constant :STATE_OPEN, :STATE_CLOSED

    def initialize(initial_balance: 0)
      raise InvalidInitialBalanceError if initial_balance.negative?

      @mutex = Mutex.new
      # BigDecimal avoids floating-point rounding errors with money.
      @balance = to_amount(initial_balance)
      @state = STATE_OPEN
    end

    def balance
      synchronize { @balance }
    end

    def open?
      synchronize { @state == STATE_OPEN }
    end

    def closed?
      synchronize { @state == STATE_CLOSED }
    end

    def deposit(amount)
      # The full check-and-update runs inside one lock so another thread
      # cannot change the balance between reading and writing.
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
        raise AccountAlreadyClosedError if @state == STATE_CLOSED
        raise AccountNotEmptyError unless @balance.zero?

        @state = STATE_CLOSED
        self
      end
    end

    private

    # All public methods delegate here so every read and write shares one lock.
    def synchronize(&)
      @mutex.synchronize(&)
    end

    # Must only be called from within synchronize — relies on @state not
    # changing between the check and the balance update in the same block.
    def assert_open!
      raise AccountClosedError unless @state == STATE_OPEN
    end

    def validate_amount!(amount)
      raise InvalidAmountError unless amount.is_a?(Numeric) && amount.positive?
    end

    def to_amount(value)
      BigDecimal(value.to_s)
    end
  end
end
