defmodule BankAccountEngine.MixProject do
  use Mix.Project

  def project do
    [
      app: :bank_account_engine,
      version: "0.1.0",
      elixir: "~> 1.12",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {BankAccountEngine.Application, []}
    ]
  end

  defp deps do
    []
  end
end
