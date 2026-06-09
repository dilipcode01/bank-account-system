# frozen_string_literal: true

# Demonstrates concurrent access under load and checks the final balance.
# Run from the ruby directory:
#
#   ruby -Ilib benchmark/concurrency_benchmark.rb
#
require 'benchmark'
require 'bank_account_engine'

THREAD_COUNT = 50
OPERATIONS_PER_THREAD = 1_000
INITIAL_BALANCE = 10_000

account = BankAccountEngine::Account.new(initial_balance: INITIAL_BALANCE)

elapsed = Benchmark.measure do
  threads = THREAD_COUNT.times.map do
    Thread.new do
      OPERATIONS_PER_THREAD.times do
        account.deposit(1)
        account.withdraw(1)
      end
    end
  end

  threads.each(&:join)
end

expected = INITIAL_BALANCE
actual = account.balance

puts format('Threads:    %d', THREAD_COUNT)
puts format('Operations: %<per_thread>d per thread (%<total>d total)',
            per_thread: OPERATIONS_PER_THREAD,
            total: THREAD_COUNT * OPERATIONS_PER_THREAD * 2)
puts format('Expected balance: %d', expected)
puts format('Actual balance:   %s', actual)
puts format('Elapsed: %.4f sec (real)', elapsed.real)

if actual == expected
  puts 'Result: balance correct under concurrent load'
else
  warn 'Result: balance mismatch — possible race condition'
  exit 1
end
