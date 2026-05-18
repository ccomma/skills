# Governance Report Format

Load this when writing the verdict-bearing report for a governance-escalation pass.

This file answers how to write the report once the escalation verdict is already established.

It does not decide whether the issue stays local, becomes a reusable candidate, or should be promoted now.
It also does not own the syntax of coordination artifacts; those belong in `candidate-ledger-contract.md`.

## Report Shape

```text
[Localized label for observed issue]:
[Localized label for evidence]:
[Localized label for findings]:
[Localized label for layer classification]:
[Localized label for upstream status]:
[Localized label for candidate class]:
[Localized label for abstract failure mode]:
[Localized label for escalation judgment]:
[Localized label for immediate local fix locus]:
[Localized label for durable upstream fix locus]:
[Localized label for promotion trigger]:
[Localized label for governance note action]:
[Localized label for recommended next workflow]:
[Localized label for action options]:
[Localized label for default action]:
[Localized label for layers not to change]:
[Localized label for rationale]:
```

## Writing Guidance

- Keep the report compact and decision-oriented.
- Treat the report as the carrier of the escalation verdict, not as the skill's main identity.
- Put findings before escalation judgment so local-only issues do not disappear.
- State the upstream status before naming durable repair ownership.
- When the status is persistent, state the `Candidate class` before the reusable failure mode.
- Name one primary layer even if secondary context exists.
- If escalation is not justified, say so clearly.
- If both a local patch and an upstream repair are warranted, name both and keep their scopes distinct.
- If the status is `provisional candidate`, include the trigger that would justify promotion later.
- If the status is `local-only`, the governance note action should explicitly say that no durable note was written.
- If a durable note was written or updated, include the concrete receipt in the governance note action: written or updated, full path, and candidate title.
- If the report references closeout, reconciliation, or governance-escalation follow-up, keep those references aligned with `candidate-ledger-contract.md` instead of inventing ad hoc shapes in the report.
- If implementation should be deferred to another workflow, make the handoff explicit.
- Always end with the three action options:
  - `A. 仅记录 / 更新 governance candidate`
  - `B. 立即进入下游修补 workflow`
  - `C. 暂不处理`
- The default action should reflect the upstream status:
  - `local-only` -> `C`
  - `provisional candidate` -> `A`
  - `promote now` -> `B`
