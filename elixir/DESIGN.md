# Design notes

This document explains the main design decisions in the Elixir implementation and how they compare to the Ruby version in this repository.

## Problem

Bank accounts must support deposits, withdrawals, and closure. Many clients (web, mobile, background jobs) may access the same account at the same time. A withdrawal must never read a stale balance and overwrite a concurrent deposit.

## Concurrency model: GenServer

Each account is a **GenServer** — a single process that owns its state. All operations arrive as messages and are handled **one at a time** in `handle_call/3`.

```
Client A ──deposit──┐
Client B ──withdraw─┼──> Account GenServer (mailbox queue) ──> balance updated serially
Client C ──balance──┘
```

There is no shared memory between callers. The GenServer process is the only place that reads or writes `balance` and `state`, so read-modify-write races cannot occur.

### Comparison with Ruby

The Ruby implementation uses a `Mutex` inside a single `Account` object. That protects against **threads** in the same process, but not against **separate processes** on the same machine.

| | Ruby (`Mutex`) | Elixir (`GenServer`) |
|---|---|---|
| Unit of isolation | Thread | Process |
| Works across threads | Yes | Yes (processes are the concurrency primitive) |
| Works across OS processes | No | Yes (with distribution, not implemented here) |
| Failure isolation | One crash can take down the whole Ruby process | One account crash does not affect others |
| Idiomatic pattern | Mutex for shared object | One process per entity |

For this take-home task, both approaches satisfy the requirement. GenServer is the idiomatic Elixir/OTP answer.

## Account state

Accounts use an explicit lifecycle state:

- `:open` — accepts deposits and withdrawals
- `:closed` — rejects money operations; close already applied

State transitions:

```
create ──> :open ──(balance == 0)──> :closed
```

Close is rejected when the balance is non-zero (`AccountNotEmptyError`). Deposits and withdrawals on a closed account raise `AccountClosedError`.

## Error handling in GenServer

Business failures (insufficient funds, closed account, invalid amount) are returned as `{:error, exception}` from `handle_call/3`. The GenServer **stays alive** and the client API re-raises the exception for callers.

This is deliberate: a rejected withdrawal should not crash the account process. Only unexpected bugs should terminate the GenServer (and let the supervisor decide what to do).

Startup failures (e.g. negative initial balance) happen in `init/1` and prevent the process from starting — there is no valid state to recover.

## OTP supervision

`BankAccountEngine.Bank` opens accounts under a `DynamicSupervisor` and registers them in a `Registry` by account id.

```
Application
├── Registry          (account_id → pid)
└── DynamicSupervisor (starts Account children)
```

This mirrors how production Elixir systems manage many dynamic workers:

- **Registry** — lookup an account by id without holding a pid in application code
- **DynamicSupervisor** — start accounts on demand with a consistent child spec
- **Supervisor strategy `:one_for_one`** — if one account crashes, others are unaffected

## What is not covered

These are intentional boundaries for a focused library, not oversights:

- **Persistence** — state lives in memory; restarting the VM loses balances
- **Distribution** — accounts are local to one node; multi-node would need `:global` registry or Horde
- **Transfers between accounts** — would require locking two accounts in a consistent order to avoid deadlock
- **Audit log** — no transaction history yet; straightforward to append in `handle_call/3`

## Testing strategy

- **Unit tests** — each operation and error path via `start_supervised/2`
- **Concurrency test** — `Task.async_stream/3` runs 50 processes doing deposit/withdraw pairs; final balance must match
- **Bank tests** — supervised open/lookup and invalid initial balance via supervisor error tuple

The concurrency test proves correctness. A timed load script lives at `benchmark/concurrency_benchmark.exs` (run with `mix run benchmark/concurrency_benchmark.exs`).

## Summary

The Elixir design maps each bank account to one process, uses message passing for safe serialization, and wraps accounts in standard OTP components for lifecycle management. It trades a small amount of process overhead for strong isolation and a model that scales naturally to concurrent, distributed systems.
