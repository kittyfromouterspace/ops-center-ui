defmodule OpsCenter.Ui.CyberComponents do
  @moduledoc """
  Shared cyberdeck HUD components for OpsCenter Phoenix applications.

  These are domain-neutral primitives shared by OpsCenter and the Phoenix
  applications built alongside it. Pairs with `priv/css/ops_center_ui.css`.

  Plain `Phoenix.Component` + daisyUI + heroicons — no Ash, no external coupling.
  """

  use Phoenix.Component

  import OpsCenter.Ui.CoreComponents, only: [icon: 1]

  alias OpsCenter.Ui.Status
  alias Phoenix.LiveView.JS

  # ── Status Badge ──────────────────────────────────────────────────────

  attr(:status, :any,
    required: true,
    doc: "an atom or string; its tone comes from OpsCenter.Ui.Status"
  )

  attr(:label, :string, default: nil, doc: "the words to show; defaults to the humanised status")
  attr(:class, :string, default: nil)

  def status_badge(assigns) do
    assigns = assign(assigns, :tone, Status.tone(assigns.status))

    ~H"""
    <span class={["badge badge-sm font-medium", Status.badge_class(@tone), @class]}>
      <span
        class={["inline-block w-1.5 h-1.5 rounded-full mr-1", Status.dot_class(@tone)]}
        aria-hidden="true"
      />
      {@label || Status.humanize(@status)}
    </span>
    """
  end

  # ── Metric Gauge ──────────────────────────────────────────────────────

  attr(:label, :string, required: true)
  attr(:value, :float, required: true)
  attr(:unit, :string, default: "%")

  def metric_gauge(assigns) do
    assigns = assign(assigns, :clamped, min(100, max(0, assigns.value)))
    assigns = assign(assigns, :color_class, gauge_color(assigns.clamped))

    ~H"""
    <div class="flex flex-col items-center gap-1">
      <div
        class={"radial-progress text-#{@color_class}"}
        style={"--value:#{round(@clamped)};--size:3.5rem;--thickness:3px"}
        role="progressbar"
      >
        <span class="text-xs font-bold">{round(@clamped)}{@unit}</span>
      </div>
      <span class="text-xs tracking-wider text-base-content/70 uppercase">{@label}</span>
    </div>
    """
  end

  defp gauge_color(value) when value >= 90, do: "error"
  defp gauge_color(value) when value >= 70, do: "warning"
  defp gauge_color(_value), do: "success"

  # ── Log Viewer ────────────────────────────────────────────────────────

  attr(:id, :string, required: true)
  attr(:log, :string, default: "")
  attr(:class, :string, default: nil)

  def log_viewer(assigns) do
    ~H"""
    <div
      id={@id}
      class={[
        "overflow-auto max-h-96 p-4 text-xs",
        "border border-primary/15 bg-base-300/80",
        @class
      ]}
      style="border-radius: 2px;"
    >
      <pre :for={{line, idx} <- Enum.with_index(String.split(@log, "\n"))} class="leading-relaxed"><span class="text-primary/30 mr-3 select-none">{String.pad_leading("#{idx + 1}", 3, "0")}</span><code class="text-success/80">{line}</code></pre>
    </div>
    """
  end

  # ── Health Grid ───────────────────────────────────────────────────────

  attr(:checks, :list, required: true)
  attr(:class, :string, default: nil)

  def health_grid(assigns) do
    ~H"""
    <div class={["grid grid-cols-4 sm:grid-cols-6 md:grid-cols-8 gap-1", @class]}>
      <div
        :for={check <- @checks}
        class={[
          "health-cell tooltip cursor-pointer",
          health_color(check.status)
        ]}
        data-tip={check_tooltip(check)}
      />
    </div>
    """
  end

  defp health_color(:passing), do: "passing"
  defp health_color(:warning), do: "warning"
  defp health_color(:critical), do: "critical"
  defp health_color(_), do: ""

  defp check_tooltip(check) do
    "#{check.check_type |> to_string() |> String.upcase()} :: #{check.status |> to_string() |> String.upcase()}"
  end

  # ── Action Button ─────────────────────────────────────────────────────

  attr(:label, :string, required: true)
  attr(:event, :string, default: nil)
  attr(:value, :any, default: nil)
  attr(:size, :string, default: "sm")
  attr(:variant, :string, default: "soft")
  attr(:confirm, :string, default: nil)
  attr(:icon_name, :string, default: nil)
  attr(:class, :string, default: nil)

  def action_button(assigns) do
    ~H"""
    <button
      class={[
        "btn",
        "btn-#{@size}",
        variant_class(@variant),
        @class
      ]}
      phx-click={@event && action_click(@event, @value)}
      data-confirm={@confirm}
      disabled={is_nil(@event)}
    >
      <span :if={@icon_name} class={[@icon_name, "size-4"]} />
      {@label}
    </button>
    """
  end

  defp variant_class("primary"), do: "btn-primary"
  defp variant_class("ghost"), do: "btn-ghost"
  defp variant_class("warning"), do: "btn-warning"
  defp variant_class("error"), do: "btn-error"
  defp variant_class(_), do: "btn-primary btn-soft"

  defp action_click(event, value) do
    JS.push(event, value: %{id: value})
  end

  # ── Stat Card ─────────────────────────────────────────────────────────

  attr(:title, :string, required: true)
  attr(:value, :any, required: true)
  attr(:description, :string, default: nil)
  attr(:icon_name, :string, default: nil)

  def stat_card(assigns) do
    ~H"""
    <div class="stat">
      <div :if={@icon_name} class="stat-figure text-primary">
        <span class={[@icon_name, "size-8 opacity-60"]} />
      </div>
      <div class="stat-title">{@title}</div>
      <div class="stat-value text-primary">{@value}</div>
      <div :if={@description} class="stat-desc text-base-content/70">{@description}</div>
    </div>
    """
  end

  # ── Summary Metric ────────────────────────────────────────────────────

  attr(:id, :string, default: nil)
  attr(:icon, :string, required: true)
  attr(:tone, :string, required: true, values: ~w(cyan green amber magenta red))
  attr(:label, :string, required: true)
  attr(:value, :any, required: true)
  attr(:detail, :string, required: true)
  attr(:class, :any, default: nil)

  attr(:navigate, :string,
    default: nil,
    doc: "when set, the whole tile is a link (e.g. a counter that opens its screen)"
  )

  attr(:attention, :boolean,
    default: false,
    doc: "flag the tile as needing the operator (an accent rule under it)"
  )

  def summary_metric(%{navigate: nil} = assigns) do
    ~H"""
    <article
      id={@id}
      class={["opscenter-summary-metric", @attention && "is-attention", @class]}
    >
      <.summary_metric_body icon={@icon} tone={@tone} label={@label} value={@value} detail={@detail} />
    </article>
    """
  end

  def summary_metric(assigns) do
    ~H"""
    <.link
      id={@id}
      navigate={@navigate}
      class={["opscenter-summary-metric is-link", @attention && "is-attention", @class]}
      aria-label={"#{@label}: #{@value} — #{@detail}"}
    >
      <.summary_metric_body icon={@icon} tone={@tone} label={@label} value={@value} detail={@detail} />
      <.icon name="hero-arrow-up-right" class="opscenter-summary-metric-go size-4" />
    </.link>
    """
  end

  defp summary_metric_body(assigns) do
    ~H"""
    <span class={["opscenter-summary-metric-icon", "is-#{@tone}"]}>
      <.icon name={@icon} class="size-5" />
    </span>
    <div>
      <small>{@label}</small>
      <strong>{@value}</strong>
      <span>{@detail}</span>
    </div>
    """
  end

  # ── Activity Feed ─────────────────────────────────────────────────────

  @doc """
  A time-ordered list of things that happened ("what changed"): each item a
  kind chip, a title (a link when `href` is set), an optional detail line and
  a time label. Domain-neutral — the caller maps its records to items.

  Items: `%{kind: atom | string, title: string, detail: string | nil,
  href: string | nil, time: string | nil}`. Kinds with a built-in accent:
  `code` (green), `ops` (amber), `work` (cyan), `alert` (red); anything else
  is neutral. `kind_label` overrides the chip text per item.
  """
  attr(:id, :string, default: nil)
  attr(:items, :list, required: true)
  attr(:empty, :string, default: "Nothing happened in this window.")
  attr(:class, :any, default: nil)

  def activity_feed(assigns) do
    ~H"""
    <div id={@id} class={["opscenter-activity", @class]}>
      <p :if={@items == []} class="opscenter-activity-empty">{@empty}</p>
      <ul :if={@items != []} class="opscenter-activity-list">
        <li :for={item <- @items} class={["opscenter-activity-item", "is-#{item[:kind]}"]}>
          <span class="opscenter-activity-kind">{item[:kind_label] || item[:kind]}</span>
          <div class="opscenter-activity-copy">
            <.link :if={item[:href]} navigate={item[:href]}>{item.title}</.link>
            <strong :if={!item[:href]}>{item.title}</strong>
            <small :if={item[:detail]}>{item.detail}</small>
          </div>
          <time :if={item[:time]}>{item.time}</time>
        </li>
      </ul>
    </div>
    """
  end

  # ── Empty State ───────────────────────────────────────────────────────

  attr(:message, :string,
    default: "Nothing to show yet.",
    doc: "one sentence-case sentence: what is missing"
  )

  attr(:icon_name, :string, default: "hero-inbox")
  attr(:class, :string, default: nil)
  slot(:action, doc: "what to do next: a link or a button")

  def empty_state(assigns) do
    ~H"""
    <div class={["flex flex-col items-center justify-center py-12 text-base-content/70", @class]}>
      <span class={[@icon_name, "size-12 mb-4 opacity-60"]} aria-hidden="true" />
      <p class="text-sm">{@message}</p>
      <div :if={@action != []} class="mt-4">{render_slot(@action)}</div>
    </div>
    """
  end

  # ── Page Header ───────────────────────────────────────────────────────

  attr(:title, :string, required: true, doc: "shown as typed (names keep their case)")
  attr(:subtitle, :string, default: nil)
  attr(:id, :string, default: nil)

  attr(:breadcrumbs, :list,
    default: [],
    doc: "`{label, path}` pairs, parent first; a nil path marks the current page"
  )

  attr(:rest, :global)
  slot(:actions)

  def page_header(assigns) do
    ~H"""
    <nav :if={@breadcrumbs != []} aria-label="Breadcrumb" class="text-sm text-base-content/70 mb-2">
      <ol class="flex flex-wrap items-center gap-1">
        <li :for={{{label, path}, i} <- Enum.with_index(@breadcrumbs)} class="flex items-center gap-1">
          <span :if={i > 0} aria-hidden="true">/</span>
          <.link :if={path} navigate={path} class="link link-hover">{label}</.link>
          <span :if={!path} aria-current="page">{label}</span>
        </li>
      </ol>
    </nav>
    <div id={@id} class="flex flex-wrap items-center justify-between gap-3 mb-6" {@rest}>
      <div class="min-w-0">
        <div class="flex items-center gap-2">
          <span class="opscenter-page-header-marker text-sm font-bold" aria-hidden="true">//</span>
          <h1 class="opscenter-page-header-title text-xl font-bold tracking-wider break-words">
            {@title}
          </h1>
        </div>
        <p :if={@subtitle} class="text-sm text-base-content/70 mt-1 ml-6">
          {@subtitle}
        </p>
      </div>
      <div :if={@actions != []} class="flex flex-wrap gap-2">
        {render_slot(@actions)}
      </div>
    </div>
    <div class="opscenter-page-header-divider hud-divider mb-6"></div>
    """
  end

  # ── Dossier Card (Mission Report Card) ─────────────────────────────────

  attr(:title, :string, required: true)
  attr(:subtitle, :string, default: nil)
  attr(:status, :atom, default: nil)
  attr(:navigate, :string, default: nil)
  attr(:class, :string, default: nil)

  slot :field do
    attr(:label, :string, required: true)
  end

  slot(:actions)

  def dossier_card(assigns) do
    ~H"""
    <div class={["cyber-card group", @class]}>
      <%!-- Header strip --%>
      <div class="flex items-center justify-between px-4 py-2 border-b border-primary/10 bg-primary/[0.03]">
        <.status_badge :if={@status} status={@status} />
        <div :if={@actions != []} class="flex gap-1">
          {render_slot(@actions)}
        </div>
        <span
          :if={@actions == [] && is_nil(@status)}
          class="text-xs text-primary/70 tracking-widest uppercase"
          aria-hidden="true"
        >
          Dossier
        </span>
      </div>

      <%!-- Title block --%>
      <div class="px-4 pt-3 pb-2">
        <h3 class="text-sm font-bold tracking-wider text-primary">{@title}</h3>
        <p :if={@subtitle} class="text-xs text-base-content/70 mt-0.5">
          {@subtitle}
        </p>
      </div>

      <div class="hud-divider mx-4"></div>

      <%!-- Field grid --%>
      <div class="px-4 py-2 grid grid-cols-2 gap-x-4 gap-y-1.5">
        <div :for={field <- @field} class="flex flex-col">
          <span class="text-xs tracking-wider text-secondary uppercase">
            {field.label}
          </span>
          <span class="text-xs font-mono text-base-content/70 truncate">{render_slot(field)}</span>
        </div>
      </div>

      <%!-- Footer --%>
      <div :if={@navigate} class="px-4 py-2 border-t border-primary/8 flex justify-end">
        <.link
          navigate={@navigate}
          class="btn btn-xs btn-ghost text-primary/80 hover:text-primary tracking-wider text-xs group-hover:text-primary"
        >
          Open <span aria-hidden="true">&raquo;</span>
        </.link>
      </div>
    </div>
    """
  end

  # ── Tab Navigation ────────────────────────────────────────────────────

  attr(:tabs, :list, required: true)
  attr(:active_tab, :atom, required: true)
  attr(:target, :any, default: nil)

  def tab_nav(assigns) do
    ~H"""
    <div role="tablist" class="tabs tabs-border mb-6">
      <button
        :for={{label, tab_id} <- @tabs}
        role="tab"
        class={["tab", @active_tab == tab_id && "tab-active"]}
        phx-click="change_tab"
        phx-value-tab={tab_id}
        phx-target={@target}
      >
        {label}
      </button>
    </div>
    """
  end

  # ── Confirm Dialog ────────────────────────────────────────────────────

  @doc """
  A confirmation dialog that says what will happen. Hidden until opened
  with `show_confirm/1`; the confirm button sends `on_confirm` as a form
  submit (the form's values include `confirm_text` when `type_to_confirm` is
  set).

  With `type_to_confirm`, the user must type that text (a name) before the
  browser lets the form submit. The server must still check it: the
  browser check is a guard against slips, not a permission.

      <.button phx-click={show_confirm("decommission")} variant="danger">Decommission</.button>
      <.confirm id="decommission" title="Decommission db-prod-01?"
        message="The server leaves the fleet. This cannot be undone."
        confirm_label="Decommission" on_confirm="decommission"
        type_to_confirm="db-prod-01" />
  """
  attr(:id, :string, required: true)
  attr(:title, :string, required: true)
  attr(:message, :string, required: true, doc: "one or two sentences: the effect of confirming")
  attr(:confirm_label, :string, required: true)
  attr(:cancel_label, :string, default: "Cancel")
  attr(:on_confirm, :string, required: true, doc: "the event sent on confirm")
  attr(:danger, :boolean, default: true)
  attr(:type_to_confirm, :string, default: nil)
  attr(:target, :any, default: nil)

  def confirm(assigns) do
    ~H"""
    <div
      id={@id}
      role="dialog"
      aria-modal="true"
      aria-labelledby={"#{@id}-title"}
      class="hidden fixed inset-0 z-[10000] flex items-center justify-center bg-base-300/80 p-4"
      phx-window-keydown={hide_confirm(@id)}
      phx-key="escape"
    >
      <form
        phx-submit={JS.push(@on_confirm) |> hide_confirm(@id)}
        phx-target={@target}
        class="cyber-card w-full max-w-md p-6 space-y-4"
      >
        <h2 id={"#{@id}-title"} class="text-lg font-bold">{@title}</h2>
        <p class="text-sm text-base-content/80">{@message}</p>
        <label :if={@type_to_confirm} class="block text-sm space-y-1">
          <span>Type <strong class="font-mono">{@type_to_confirm}</strong> to confirm.</span>
          <input
            type="text"
            name="confirm_text"
            required
            autocomplete="off"
            pattern={pattern_literal(@type_to_confirm)}
            class="input input-bordered w-full font-mono"
          />
        </label>
        <div class="flex justify-end gap-2">
          <button type="button" class="btn btn-ghost" phx-click={hide_confirm(@id)}>
            {@cancel_label}
          </button>
          <button type="submit" class={["btn", (@danger && "btn-error") || "btn-primary"]}>
            {@confirm_label}
          </button>
        </div>
      </form>
    </div>
    """
  end

  # An HTML `pattern` is compiled with the `v` flag, where escaping a
  # character that needs none (`\-`, `\_`) is an error and the browser drops
  # the pattern. Escape only the characters that are syntax.
  defp pattern_literal(text), do: String.replace(text, ~r"[\\^$.*+?()[\]{}|/]", "\\\\\\0")

  @doc "Opens the `confirm/1` dialog with `id`."
  def show_confirm(js \\ %JS{}, id) do
    js |> JS.show(to: "##{id}", display: "flex") |> JS.focus_first(to: "##{id} form")
  end

  @doc "Closes the `confirm/1` dialog with `id`."
  def hide_confirm(js \\ %JS{}, id), do: JS.hide(js, to: "##{id}")

  # ── Filter Chips ──────────────────────────────────────────────────────

  @doc """
  A row of filter chips that patch the URL, so a filtered view can be
  linked and survives a reload. `options` are `{value, label}` pairs; `to`
  builds the path for a value.
  """
  attr(:id, :string, required: true)
  attr(:options, :list, required: true)
  attr(:selected, :any, default: nil)
  attr(:to, :any, required: true, doc: "fn value -> path end")
  attr(:label, :string, default: "Filter")

  def filter_chips(assigns) do
    ~H"""
    <nav id={@id} aria-label={@label} class="flex flex-wrap gap-2">
      <.link
        :for={{value, label} <- @options}
        patch={@to.(value)}
        aria-current={to_string(value) == to_string(@selected) && "true"}
        class={[
          "btn btn-sm",
          (to_string(value) == to_string(@selected) && "btn-primary") || "btn-ghost"
        ]}
      >
        {label}
      </.link>
    </nav>
    """
  end
end
