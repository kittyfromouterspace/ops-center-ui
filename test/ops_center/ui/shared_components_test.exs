defmodule OpsCenter.Ui.SharedComponentsTest do
  @moduledoc """
  1.2.0 shared components: names shown as typed, one status vocabulary,
  local time with UTC on hover, responsive tables, buttons that explain
  why they are disabled, empty states with an action, and a 12px floor.
  """
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest
  import Phoenix.Component, only: [sigil_H: 2]

  alias OpsCenter.Ui.CoreComponents
  alias OpsCenter.Ui.CyberComponents
  alias OpsCenter.Ui.Status
  alias OpsCenter.Ui.TimeComponents

  defp doc(html), do: LazyHTML.from_fragment(html)

  defp text(html, selector) do
    html |> doc() |> LazyHTML.query(selector) |> LazyHTML.text() |> String.trim()
  end

  defp count(html, selector), do: html |> doc() |> LazyHTML.query(selector) |> Enum.count()

  describe "page_header" do
    test "shows the title as typed" do
      html = render_component(&CyberComponents.page_header/1, title: "db-prod-01.example")

      assert text(html, "h1") == "db-prod-01.example"
    end

    test "the subtitle is not forced to uppercase" do
      html =
        render_component(&CyberComponents.page_header/1,
          title: "Servers",
          subtitle: "The machines that run your missions."
        )

      [class] =
        html
        |> doc()
        |> LazyHTML.query("h1 ~ p, div:has(> h1) ~ p")
        |> LazyHTML.attribute("class")

      refute class =~ "uppercase"
    end

    test "the decorative marker is hidden from screen readers" do
      html = render_component(&CyberComponents.page_header/1, title: "Servers")

      for marker <- html |> doc() |> LazyHTML.query(".opscenter-page-header-marker") do
        assert LazyHTML.attribute(marker, "aria-hidden") == ["true"]
      end
    end

    test "breadcrumbs render as links, the last one as the current page" do
      html =
        render_component(&CyberComponents.page_header/1,
          title: "db-prod-01",
          breadcrumbs: [{"Servers", "/servers"}, {"db-prod-01", nil}]
        )

      assert count(html, ~s(nav[aria-label="Breadcrumb"] a[href="/servers"])) == 1
      assert text(html, ~s(nav[aria-label="Breadcrumb"] [aria-current="page"])) == "db-prod-01"
    end
  end

  describe "status vocabulary" do
    test "every status maps to its tone" do
      expected = %{
        ok:
          ~w(running healthy converged ready done active ok online passing completed deployed succeeded)a,
        info:
          ~w(pending queued building deploying draining swapping provisioning starting stopping replicating in_progress scheduled maintenance)a,
        warning: ~w(degraded drift paused soaking stale awaiting_approval warning rolled_back)a,
        error: ~w(failed down critical unreachable rejected error errored offline)a,
        neutral: ~w(unknown stopped none archived cancelled)a
      }

      for {tone, statuses} <- expected, status <- statuses do
        assert Status.tone(status) == tone, "#{status} should be #{tone}"
        assert Status.tone(Atom.to_string(status)) == tone
      end
    end

    test "draining is in progress, not a warning" do
      assert Status.tone(:draining) == :info
    end

    test "an unknown status is neutral" do
      assert Status.tone(:something_new) == :neutral
      assert Status.tone(nil) == :neutral
    end
  end

  describe "status_badge" do
    test "uses the tone's class and a sentence-case label" do
      html = render_component(&CyberComponents.status_badge/1, status: :in_progress)

      assert html =~ "badge-info"
      assert text(html, "span.badge") == "In progress"
    end

    test "takes the label from the caller" do
      html = render_component(&CyberComponents.status_badge/1, status: :running, label: "Läuft")

      assert html =~ "badge-success"
      assert text(html, "span.badge") == "Läuft"
    end
  end

  describe "time" do
    @at ~U[2026-12-20 09:05:00Z]

    test "renders the ISO instant, UTC text and a UTC tooltip" do
      html = render_component(&TimeComponents.time/1, at: @at)

      [el] = html |> doc() |> LazyHTML.query("time") |> Enum.to_list()
      assert LazyHTML.attribute(el, "datetime") == ["2026-12-20T09:05:00Z"]
      assert LazyHTML.attribute(el, "title") == ["2026-12-20 09:05 UTC"]
      assert LazyHTML.attribute(el, "data-local-time") == ["datetime"]
      assert text(html, "time") == "2026-12-20 09:05 UTC"
    end

    test "a date shows only the date" do
      html = render_component(&TimeComponents.time/1, at: @at, format: :date)
      assert text(html, "time") == "2026-12-20"
    end

    test "relative time rolls over to days, then to the date" do
      rel = fn now ->
        text(
          render_component(&TimeComponents.time/1, at: @at, format: :relative, now: now),
          "time"
        )
      end

      assert rel.(~U[2026-12-20 09:05:30Z]) == "just now"
      assert rel.(~U[2026-12-20 09:47:00Z]) == "42 minutes ago"
      assert rel.(~U[2026-12-20 10:05:00Z]) == "1 hour ago"
      assert rel.(~U[2026-12-20 20:05:00Z]) == "11 hours ago"
      assert rel.(~U[2026-12-21 10:00:00Z]) == "1 day ago"
      assert rel.(~U[2026-12-23 09:05:00Z]) == "3 days ago"
      assert rel.(~U[2026-12-28 09:05:00Z]) == "2026-12-20"
      assert rel.(~U[2026-12-20 08:05:00Z]) == "in 1 hour"
    end

    test "nil renders a dash" do
      html = render_component(&TimeComponents.time/1, at: nil)
      assert html =~ "—"
      assert count(html, "time") == 0
    end

    test "a NaiveDateTime is taken as UTC" do
      html = render_component(&TimeComponents.time/1, at: ~N[2026-12-20 09:05:00])
      assert html =~ ~s(datetime="2026-12-20T09:05:00Z")
    end
  end

  describe "button" do
    test "variants and sizes" do
      html =
        render_component(&CoreComponents.button/1,
          variant: "danger",
          size: "sm",
          inner_block: [%{inner_block: fn _, _ -> "Delete" end}]
        )

      assert html =~ "btn-error"
      assert html =~ "btn-sm"
    end

    test "a disabled_reason disables it and says why" do
      html =
        render_component(&CoreComponents.button/1,
          disabled_reason: "Only admins can restart servers.",
          inner_block: [%{inner_block: fn _, _ -> "Restart" end}]
        )

      assert count(html, "button[disabled]") == 1
      assert html =~ ~s(title="Only admins can restart servers.")
      assert text(html, ".sr-only") == "Only admins can restart servers."
    end

    test "confirm asks the browser before the click goes through" do
      html =
        render_component(&CoreComponents.button/1,
          confirm: "Stop all replicas of this mission?",
          inner_block: [%{inner_block: fn _, _ -> "Stop" end}]
        )

      assert html =~ ~s(data-confirm="Stop all replicas of this mission?")
    end

    test "the default look is unchanged" do
      html =
        render_component(&CoreComponents.button/1,
          inner_block: [%{inner_block: fn _, _ -> "Go" end}]
        )

      assert html =~ "btn-primary btn-soft"
    end
  end

  describe "table" do
    test "an empty list shows the empty slot" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <CoreComponents.table id="t" rows={[]}>
          <:col :let={r} label="Name">{r}</:col>
          <:empty>No servers yet.</:empty>
        </CoreComponents.table>
        """)

      assert text(html, "tbody") == "No servers yet."
    end

    test "a column can hide below a breakpoint" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <CoreComponents.table id="t" rows={["a"]}>
          <:col :let={r} label="Name">{r}</:col>
          <:col :let={r} label="Detail" hide_below={:md}>{r}</:col>
        </CoreComponents.table>
        """)

      assert count(html, "th.hidden.md\\:table-cell") == 1
      assert count(html, "td.hidden.md\\:table-cell") == 1
    end
  end

  describe "empty_state" do
    test "sentence-case message and an action" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <CyberComponents.empty_state message="No servers yet.">
          <:action><a href="/docs/hosts">Add a server</a></:action>
        </CyberComponents.empty_state>
        """)

      assert text(html, "p") == "No servers yet."

      refute html |> doc() |> LazyHTML.query("p") |> LazyHTML.attribute("class") |> hd() =~
               "uppercase"

      assert count(html, ~s(a[href="/docs/hosts"])) == 1
    end
  end

  describe "confirm" do
    test "a destructive confirm asks for the name before the button submits" do
      html =
        render_component(&CyberComponents.confirm/1,
          id: "decommission",
          title: "Decommission db-prod-01?",
          message: "The server leaves the fleet. This cannot be undone.",
          confirm_label: "Decommission",
          on_confirm: "decommission",
          type_to_confirm: "db-prod-01"
        )

      assert count(html, ~s(#decommission[role="dialog"])) == 1
      [submit] = html |> doc() |> LazyHTML.query("form") |> LazyHTML.attribute("phx-submit")
      assert submit =~ ~s("decommission")
      assert count(html, ~s(form input[required][pattern="db-prod-01"])) == 1
      assert text(html, "button[type=submit]") == "Decommission"
    end
  end

  describe "confirm pattern" do
    test "only syntax characters are escaped (the v flag rejects needless escapes)" do
      html =
        render_component(&CyberComponents.confirm/1,
          id: "c",
          title: "t",
          message: "m",
          confirm_label: "OK",
          on_confirm: "go",
          type_to_confirm: "api.v2 (eu)_x-1"
        )

      [pattern] = html |> doc() |> LazyHTML.query("input") |> LazyHTML.attribute("pattern")
      assert pattern == ~S"api\.v2 \(eu\)_x-1"
    end
  end

  describe "filter_chips" do
    test "marks the selected chip and patches to each option" do
      html =
        render_component(&CyberComponents.filter_chips/1,
          id: "engine",
          options: [{"all", "All"}, {"postgresql", "PostgreSQL"}],
          selected: "postgresql",
          to: fn v -> "/databases?engine=#{v}" end
        )

      assert count(html, ~s(a[href="/databases?engine=all"])) == 1
      assert text(html, ~s(a[aria-current="true"])) == "PostgreSQL"
    end
  end

  describe "field" do
    test "adds help text under the input" do
      html =
        render_component(&CoreComponents.field/1,
          name: "domain",
          value: "",
          label: "Domain",
          help: "The public address of this mission."
        )

      assert text(html, "label") =~ "Domain"
      assert html =~ "The public address of this mission."
    end
  end

  describe "scanline overlay" do
    test "is reduced, sits below dialogs and is off for reduced motion" do
      css = File.read!("priv/css/ops_center_ui.css")
      [rule] = Regex.run(~r/#scanline-overlay \{[^}]*\}/, css)

      assert rule =~ "z-index: 40;"
      assert rule =~ "rgb(0 0 0 / 0.04)"

      assert css =~
               ~r/@media \(prefers-reduced-motion: reduce\) \{[^@]*#scanline-overlay \{\s*display: none;/
    end
  end

  describe "legibility" do
    test "no shared component uses text below 12px" do
      for file <- Path.wildcard("lib/ops_center/ui/*.ex") do
        refute File.read!(file) =~ ~r/text-\[0\.[0-6]/, "#{file} uses text smaller than 12px"
      end
    end

    test "dossier field labels are readable" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <CyberComponents.dossier_card title="alpha">
          <:field label="Servers">2</:field>
        </CyberComponents.dossier_card>
        """)

      refute html =~ "/60"
      refute html =~ "/40"
    end
  end
end
