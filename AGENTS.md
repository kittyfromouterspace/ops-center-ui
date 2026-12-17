# OpsCenter UI — agent entry

Shared Phoenix LiveView components and cyberdeck design tokens for
OpsCenter and sibling apps. Domain-neutral: data fetching, routes,
events and business logic stay in the consuming application.

## Quality gate

```sh
scripts/quality.sh gate
```

See [deps/ops_center_runtime/docs/quality-gate.md](deps/ops_center_runtime/docs/quality-gate.md)
for how the gate works and
[deps/ops_center_runtime/docs/agent-workflow.md](deps/ops_center_runtime/docs/agent-workflow.md)
for fleet agent-workflow conventions.

Machine-readable repo description: `.opscenter/repo.json`.
