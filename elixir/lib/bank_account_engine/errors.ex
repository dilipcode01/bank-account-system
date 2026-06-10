defmodule BankAccountEngine.Errors do
  @moduledoc """
  Domain errors raised when account operations are not allowed.
  """

  defmodule AccountClosedError do
    @moduledoc "Raised when depositing or withdrawing on a closed account."
    defexception message: "Account is closed"
  end

  defmodule AccountAlreadyClosedError do
    @moduledoc "Raised when closing an account that is already closed."
    defexception message: "Account is already closed"
  end

  defmodule AccountNotEmptyError do
    @moduledoc "Raised when closing an account with a non-zero balance."
    defexception message: "Account cannot be closed with a non-zero balance"
  end

  defmodule InsufficientFundsError do
    @moduledoc "Raised when a withdrawal exceeds the available balance."
    defexception message: "Insufficient funds"
  end

  defmodule InvalidAmountError do
    @moduledoc "Raised when an amount is zero, negative, or not a number."
    defexception message: "Amount must be positive"
  end

  defmodule InvalidInitialBalanceError do
    @moduledoc "Raised when an account is opened with a negative balance."
    defexception message: "Initial balance cannot be negative"
  end
end
