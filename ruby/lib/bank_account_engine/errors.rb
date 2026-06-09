# frozen_string_literal: true

module BankAccountEngine
  # Base error for all account failures. Rescue this to handle any domain error.
  class Error < StandardError; end

  class AccountClosedError < Error
    def initialize(message = 'Account is closed')
      super
    end
  end

  class AccountAlreadyClosedError < Error
    def initialize(message = 'Account is already closed')
      super
    end
  end

  class AccountNotEmptyError < Error
    def initialize(message = 'Account cannot be closed with a non-zero balance')
      super
    end
  end

  class InsufficientFundsError < Error
    def initialize(message = 'Insufficient funds')
      super
    end
  end

  class InvalidAmountError < Error
    def initialize(message = 'Amount must be positive')
      super
    end
  end

  class InvalidInitialBalanceError < Error
    def initialize(message = 'Initial balance cannot be negative')
      super
    end
  end
end
