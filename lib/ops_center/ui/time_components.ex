defmodule OpsCenter.Ui.TimeComponents do
  @moduledoc """
  One way to show a point in time (1.2.0).

  `<.time at={dt} />` renders a `<time>` element with the ISO instant, the
  UTC text as fallback and a UTC tooltip. In the browser, `localTimes()` from
  `priv/js/hooks.js` rewrites the text to the viewer's local time (and keeps
  it rewritten after LiveView patches), so people read their own clock and
  can always hover for UTC.

  Formats:

  - `:datetime` (default): `2026-12-20 09:05` in local time
  - `:date`: `2026-12-20`
  - `:relative`: "just now", "42 minutes ago", "3 hours ago", "3 days ago";
    after 7 days the date. Future instants read "in 1 hour".
  """

  use Phoenix.Component

  @day 86_400

  attr(:at, :any, required: true, doc: "a DateTime, a NaiveDateTime (taken as UTC) or nil")
  attr(:format, :atom, default: :datetime, values: [:datetime, :date, :relative])
  attr(:now, :any, default: nil, doc: "the reference instant for :relative (defaults to now)")
  attr(:class, :any, default: nil)
  attr(:rest, :global)

  def time(%{at: nil} = assigns) do
    ~H"""
    <span class={@class} {@rest}>—</span>
    """
  end

  def time(assigns) do
    at = to_utc(assigns.at)
    now = to_utc(assigns.now || DateTime.utc_now())

    assigns =
      assign(assigns,
        iso: at |> DateTime.truncate(:second) |> DateTime.to_iso8601(),
        utc: Calendar.strftime(at, "%Y-%m-%d %H:%M UTC"),
        text: text(assigns.format, at, now)
      )

    ~H"""
    <time
      datetime={@iso}
      title={@utc}
      data-local-time={@format}
      class={@class}
      {@rest}
    >{@text}</time>
    """
  end

  defp text(:datetime, at, _now), do: Calendar.strftime(at, "%Y-%m-%d %H:%M UTC")
  defp text(:date, at, _now), do: Calendar.strftime(at, "%Y-%m-%d")

  defp text(:relative, at, now) do
    diff = DateTime.diff(now, at, :second)
    {future?, seconds} = {diff < 0, abs(diff)}

    cond do
      seconds < 60 -> "just now"
      seconds >= 7 * @day -> Calendar.strftime(at, "%Y-%m-%d")
      true -> ago(unit(seconds), future?)
    end
  end

  defp unit(seconds) when seconds < 3_600, do: {div(seconds, 60), "minute"}
  defp unit(seconds) when seconds < @day, do: {div(seconds, 3_600), "hour"}
  defp unit(seconds), do: {div(seconds, @day), "day"}

  defp ago({n, unit}, future?) do
    words = "#{n} #{unit}#{if n == 1, do: "", else: "s"}"
    if future?, do: "in #{words}", else: "#{words} ago"
  end

  defp to_utc(%DateTime{} = dt), do: DateTime.shift_zone!(dt, "Etc/UTC")
  defp to_utc(%NaiveDateTime{} = ndt), do: DateTime.from_naive!(ndt, "Etc/UTC")
end
