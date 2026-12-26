defmodule OpsCenter.Ui.Status do
  @moduledoc """
  One status vocabulary for every badge, dot and pill (1.2.0).

  A status (atom or string) maps to one of five tones:

  | Tone | Meaning | Statuses |
  |---|---|---|
  | `:ok` | healthy | running, healthy, converged, ready, done, active, ok, online, passing, completed, deployed, succeeded |
  | `:info` | in progress | pending, queued, building, deploying, draining, swapping, provisioning, starting, stopping, replicating, in_progress, scheduled, maintenance |
  | `:warning` | needs attention | degraded, drift, paused, soaking, stale, awaiting_approval, warning, rolled_back |
  | `:error` | failed | failed, down, critical, unreachable, rejected, error, errored, offline |
  | `:neutral` | nothing to say | unknown, stopped, none, archived, cancelled, and any status not listed |

  The consuming application decides the words (`label`); this module only
  decides the colour.
  """

  @type tone :: :ok | :info | :warning | :error | :neutral

  @tones %{
    ok:
      ~w(running healthy converged ready done active ok online passing completed deployed succeeded),
    info:
      ~w(pending queued building deploying draining swapping provisioning starting stopping replicating in_progress scheduled maintenance),
    warning: ~w(degraded drift paused soaking stale awaiting_approval warning rolled_back),
    error: ~w(failed down critical unreachable rejected error errored offline),
    neutral: ~w(unknown stopped none archived cancelled)
  }

  @by_status for {tone, statuses} <- @tones, status <- statuses, into: %{}, do: {status, tone}

  @doc "The tone of `status`; unknown statuses are `:neutral`."
  @spec tone(atom() | String.t() | nil) :: tone()
  def tone(nil), do: :neutral
  def tone(status), do: Map.get(@by_status, to_string(status), :neutral)

  @doc "The daisyUI badge class of a tone."
  @spec badge_class(tone()) :: String.t()
  def badge_class(:ok), do: "badge-success"
  def badge_class(:info), do: "badge-info"
  def badge_class(:warning), do: "badge-warning"
  def badge_class(:error), do: "badge-error"
  def badge_class(:neutral), do: "badge-ghost"

  @doc "The background class of a tone's dot."
  @spec dot_class(tone()) :: String.t()
  def dot_class(:ok), do: "bg-success animate-cyber-pulse"
  def dot_class(:info), do: "bg-info animate-cyber-pulse"
  def dot_class(:warning), do: "bg-warning"
  def dot_class(:error), do: "bg-error"
  def dot_class(:neutral), do: "bg-base-content/50"

  @doc ~S'A status as sentence-case words: `:in_progress` becomes "In progress".'
  @spec humanize(atom() | String.t() | nil) :: String.t()
  def humanize(nil), do: "—"

  def humanize(status) do
    status |> to_string() |> String.replace("_", " ") |> String.capitalize()
  end
end
