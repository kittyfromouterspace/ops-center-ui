defmodule OpsCenter.Ui.QualityGate do
  @moduledoc """
  ops_center_ui's quality gate: the fleet Best denominator + the suite.

  This library previously had no gate module; B-4751 gave it the same
  shape as the other public repos (canonical runtime steps directly —
  no local wrappers needed for a library with no repo-specific steps).
  """

  alias OpsCenter.Runtime.QualityGate.Best

  @steps [OpsCenter.Runtime.QualityGate.Steps.Compile] ++
           Best.dev_checks() ++ [OpsCenter.Runtime.QualityGate.Steps.Test]

  @doc "The gate: all steps."
  def gate(opts \\ []) do
    OpsCenter.Runtime.QualityGate.run(
      :ops_center_ui,
      Keyword.merge([steps: @steps, auditor: OpsCenter.Runtime.QualityGate.Auditor], opts)
    )
  end

  @doc "The fixable steps: mechanical repairs only (format)."
  def fixable_steps, do: [OpsCenter.Runtime.QualityGate.Steps.Format]

  @doc "Repair what can be repaired mechanically, then report what changed."
  def fix(opts \\ []) do
    OpsCenter.Runtime.QualityGate.fix(
      :ops_center_ui,
      Keyword.merge([steps: fixable_steps()], opts)
    )
  end

  @doc "Publish the gate report + ops-center/quality-gate commit status."
  def publish(result, opts \\ []) do
    {:ok, path} =
      OpsCenter.Runtime.QualityGate.Report.write(
        result,
        Keyword.merge([repo: "ops_center_ui"], opts)
      )

    {path, OpsCenter.Runtime.QualityGate.Report.attest(result.log_dir, opts)}
  end

  @doc "Attest the last gate run of this checkout."
  def attest(opts \\ []) do
    cwd = Keyword.get(opts, :cwd, File.cwd!())

    OpsCenter.Runtime.QualityGate.Report.attest(
      OpsCenter.Runtime.QualityGate.default_log_dir(cwd),
      opts
    )
  end

  @doc "Help text for scripts/quality.sh help."
  def help do
    """
    ops_center_ui quality gate (B-4751).

    scripts/quality.sh gate    — run the full gate (Best denominator + test)
    scripts/quality.sh attest  — post the last gate report as a commit status
    scripts/quality.sh fix     — apply the mechanical fixes (format)
    scripts/quality.sh help    — this text
    """
  end
end
