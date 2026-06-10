# Bank Account Engine (Elixir)

A thread-safe bank account library built with **GenServer**. Each account runs in its own process; deposits, withdrawals, and closes are serialized as messages, so concurrent callers never race on the balance.

## Requirements

- Elixir 1.12 or newer
- Erlang/OTP 24 or newer

## Setup

From the repository root:

```bash
git clone https://github.com/dilipcode01/bank-account-engine.git
cd bank-account-engine/elixir
mix deps.get
```

If you already have the repo cloned:

```bash
cd elixir
mix deps.get
```

## Try it in IEx

Start an interactive session with the project loaded:

```bash
cd elixir
iex -S mix
```

At the `iex` prompt:

```elixir
alias BankAccountEngine.{Account, Bank}

# Open a supervised account via the Bank
{:ok, account_id, pid} = Bank.open_account(initial_balance: 100)
Account.deposit(pid, 50)
Account.balance(pid)          # => 150
Account.withdraw(pid, 30)
Account.balance(pid)          # => 120
Account.withdraw(pid, 120)
Account.close(pid)            # => :ok
Account.closed?(pid)          # => true

# Look up an account by id later
{:ok, pid} = Bank.lookup(account_id)
```

Exit IEx with `Ctrl+C` twice, or run `System.halt()`.

### Standalone account (without Bank)

Useful in tests or scripts:

```elixir
{:ok, pid} = Account.start_link(initial_balance: 100)
Account.deposit(pid, 25)
```

For supervised accounts in production, prefer `Bank.open_account/1`.

## Operations

### Open an account

An account is **open** as soon as it is created.

```elixir
# Supervised (recommended)
{:ok, account_id, pid} = Bank.open_account(initial_balance: 250)

# Standalone GenServer
{:ok, pid} = Account.start_link(initial_balance: 250)
```

- Initial balance must be zero or positive.
- A negative initial balance returns `{:error, ...}` via `Bank` or fails `start_link` with `InvalidInitialBalanceError`.

```elixir
Account.open?(pid)   # => true
Account.closed?(pid) # => false
```

### Deposit money

```elixir
Account.deposit(pid, 50)   # => 50
Account.deposit(pid, 25)   # => 75
```

Rules:

- Amount must be a positive number.
- Deposits on a closed account raise `BankAccountEngine.Errors.AccountClosedError`.
- Zero or negative amounts raise `BankAccountEngine.Errors.InvalidAmountError`.

### Withdraw money

```elixir
Account.withdraw(pid, 40)  # => 60  (from balance of 100)
```

Rules:

- Amount must be positive.
- Insufficient funds raise `BankAccountEngine.Errors.InsufficientFundsError`.
- Closed accounts raise `AccountClosedError`.
- Invalid amounts raise `InvalidAmountError`.

### Check balance

```elixir
Account.balance(pid)  # => 60
```

### Close an account

```elixir
Account.withdraw(pid, Account.balance(pid))
Account.close(pid)    # => :ok
```

Rules:

- Balance must be **zero** before closing; otherwise `AccountNotEmptyError` is raised.
- Closing an already closed account raises `AccountAlreadyClosedError`.
- After closing, `deposit` and `withdraw` raise `AccountClosedError`.

## Thread safety

Each account is a **GenServer**. All operations go through `GenServer.call/2`, which processes one message at a time per account. Unlike a shared-memory lock, this works across **processes** — the natural concurrency model in Elixir.

```elixir
{:ok, pid} = Account.start_link(initial_balance: 0)

tasks =
  for _ <- 1..10 do
    Task.async(fn ->
      Enum.each(1..100, fn _ -> Account.deposit(pid, 1) end)
    end)
  end

Enum.each(tasks, &Task.await/1)
Account.balance(pid)  # => 1000
```

The test suite includes a concurrency test. To run a heavier load check with timing:

```bash
cd elixir
mix run benchmark/concurrency_benchmark.exs
```

This runs 50 processes × 1,000 deposit/withdraw pairs and verifies the balance stays correct.

## Errors

| Exception | When it is raised |
|-----------|-------------------|
| `Errors.InvalidInitialBalanceError` | Negative initial balance on creation |
| `Errors.InvalidAmountError` | Deposit or withdrawal amount is zero, negative, or not numeric |
| `Errors.InsufficientFundsError` | Withdrawal exceeds available balance |
| `Errors.AccountClosedError` | Deposit or withdrawal on a closed account |
| `Errors.AccountNotEmptyError` | Close attempted while balance is non-zero |
| `Errors.AccountAlreadyClosedError` | Close called on an already closed account |

```elixir
try do
  Account.withdraw(pid, 500)
rescue
  e in BankAccountEngine.Errors.InsufficientFundsError ->
    IO.puts(e.message)
end
```

## Design

See [DESIGN.md](DESIGN.md) for architecture decisions, GenServer vs Ruby `Mutex` comparison, and known limitations.

## Running tests and linting

```bash
mix check
```

This runs Credo (strict) and the test suite. To run them individually:

```bash
mix credo --strict
mix test
```

## Continuous integration

GitHub Actions runs on every push and pull request to `master` or `main`. The **elixir** job installs dependencies and runs `mix check` (Credo + tests).

Workflow file: [`.github/workflows/ci.yml`](../.github/workflows/ci.yml)
