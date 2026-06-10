defmodule BankAccountEngine.MixProject do
  use Mix.Project

  def project do
    [
      app: :bank_account_engine,
      version: "0.1.0",
      elixir: "~> 1.12",
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      preferred_cli_env: [check: :test, credo: :test, test: :test],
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
    [
      {:credo, "~> 1.6.0", only: [:dev, :test], runtime: false}
    ]
  end

  defp aliases do
    [
      check: ["credo --strict", "test"]
    ]
  end
end
