# Bank Account Engine (Ruby)

A thread-safe bank account library supporting deposits, withdrawals, and account closure. All operations are safe to call from multiple threads in parallel.

## Requirements

- Ruby 3.2 or newer
- Bundler

## Setup

From the repository root:

```bash
git clone https://github.com/dilipcode01/bank-account-engine.git
cd bank-account-engine/ruby
bundle install
```

If you already have the repo cloned, install dependencies with:

```bash
cd ruby
bundle install
```

## Try it in IRB

Start an interactive Ruby session with the library loaded:

```bash
cd ruby
bundle exec irb -Ilib -r bank_account_engine
```

- `-Ilib` adds the `lib/` directory to Ruby's load path so `require 'bank_account_engine'` works.
- `-r bank_account_engine` loads the library before IRB starts.

At the `irb` prompt, try:

```ruby
account = BankAccountEngine::Account.new(initial_balance: 100)
account.deposit(50)
account.balance          # => 0.15e3 (150)
account.withdraw(30)
account.balance          # => 0.12e3 (120)
account.withdraw(120)
account.close
account.closed?          # => true
```

Exit IRB with `exit` or Ctrl+D.

## Operations

### Open an account

An account is **open** as soon as it is created. There is no separate `open` call.

```ruby
# New account with zero balance (default)
account = BankAccountEngine::Account.new

# New account with a starting balance
account = BankAccountEngine::Account.new(initial_balance: 250)
```

- The initial balance must be zero or positive.
- A negative initial balance raises `BankAccountEngine::InvalidInitialBalanceError`.

Check whether the account is open:

```ruby
account.open?   # => true
account.closed? # => false
```

### Deposit money

Add funds to an open account. Returns the new balance.

```ruby
account.deposit(50)   # => 50
account.deposit(25.5) # => 75.5
```

Rules:

- The amount must be a positive number.
- Deposits on a closed account raise `BankAccountEngine::AccountClosedError`.
- Zero or negative amounts raise `BankAccountEngine::InvalidAmountError`.

### Withdraw money

Remove funds from an open account. Returns the new balance.

```ruby
account = BankAccountEngine::Account.new(initial_balance: 100)
account.withdraw(40) # => 60
```

Rules:

- The amount must be a positive number.
- The account must have sufficient funds; otherwise `BankAccountEngine::InsufficientFundsError` is raised.
- Withdrawals on a closed account raise `BankAccountEngine::AccountClosedError`.
- Zero or negative amounts raise `BankAccountEngine::InvalidAmountError`.

### Check balance

```ruby
account.balance # => 60
```

Balances are stored as `BigDecimal` internally for accurate decimal arithmetic.

### Close an account

Close an account when it is no longer needed.

```ruby
account.withdraw(account.balance) # withdraw remaining funds first
account.close
```

Rules:

- The balance must be **zero** before closing; otherwise `BankAccountEngine::AccountNotEmptyError` is raised.
- Closing an already closed account raises `BankAccountEngine::AccountAlreadyClosedError`.
- After closing, `deposit` and `withdraw` raise `BankAccountEngine::AccountClosedError`.

## Thread safety

Accounts use a `Mutex` so parallel access is safe. Multiple threads may deposit and withdraw at the same time without corrupting the balance.

Account lifecycle is tracked with an explicit state (`:open` → `:closed`) rather than inferring open/closed from other fields.

```ruby
account = BankAccountEngine::Account.new(initial_balance: 0)

threads = 10.times.map do
  Thread.new do
    100.times { account.deposit(1) }
  end
end

threads.each(&:join)
account.balance # => 1000
```

The test suite includes a concurrency test. To run a heavier load check with timing:

```bash
cd ruby
ruby -Ilib benchmark/concurrency_benchmark.rb
```

This runs 50 threads × 1,000 deposit/withdraw pairs and verifies the balance stays correct.

## Errors

| Exception | When it is raised |
|-----------|-------------------|
| `InvalidInitialBalanceError` | Negative initial balance on creation |
| `InvalidAmountError` | Deposit or withdrawal amount is zero, negative, or not numeric |
| `InsufficientFundsError` | Withdrawal exceeds available balance |
| `AccountClosedError` | Deposit or withdrawal on a closed account |
| `AccountNotEmptyError` | Close attempted while balance is non-zero |
| `AccountAlreadyClosedError` | Close called on an already closed account |

Rescue errors by rescuing `BankAccountEngine::Error` or the specific exception class.

```ruby
begin
  account.withdraw(500)
rescue BankAccountEngine::InsufficientFundsError => e
  puts e.message # "Insufficient funds"
end
```

## Running tests and linting

```bash
cd ruby
bundle exec rake
```

This runs RuboCop and the test suite. To run them individually:

```bash
bundle exec rubocop
bundle exec rake test
```

Auto-correct safe style offenses:

```bash
bundle exec rubocop -A
```

## Continuous integration

GitHub Actions runs on every push and pull request to `master` or `main`. The workflow installs dependencies and runs `bundle exec rake` (RuboCop + tests).

Workflow file: [`.github/workflows/ci.yml`](../.github/workflows/ci.yml)
