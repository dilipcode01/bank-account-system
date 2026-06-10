defmodule BankAccountEngine.Application do
  @moduledoc false
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      {Registry, keys: :unique, name: BankAccountEngine.AccountRegistry},
      {DynamicSupervisor, name: BankAccountEngine.AccountSupervisor, strategy: :one_for_one}
    ]

    Supervisor.start_link(children, strategy: :one_for_one)
  end
end
