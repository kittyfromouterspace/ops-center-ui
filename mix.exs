defmodule OpsCenter.Ui.MixProject do
  use Mix.Project

  def project do
    [
      app: :ops_center_ui,
      version: "1.2.0",
      elixir: "~> 1.20",
      deps: deps()
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      {:jason, "~> 1.2"},
      {:phoenix_html, "~> 4.1"},
      {:phoenix_live_view, "~> 1.1"},
      {:lazy_html, ">= 0.1.0", only: :test},
      # Quality gate runner + canonical steps (B-4751).
      {:ops_center_runtime, github: "kittyfromouterspace/opscenter-runtime", tag: "v1.1.0"}
    ]
  end
end
