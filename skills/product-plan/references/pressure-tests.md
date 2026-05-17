# Pressure Tests

Load this when minimal smoke already proved first-response routing, but you still need stronger proof for midstream replan, phase-boundary, or current-execution-state judgment.

Use this only after deterministic checks pass and after [minimal-smoke-prompts.md](minimal-smoke-prompts.md) no longer seems sufficient.

## Minimum Test Set

```text
Scenario: midstream-replan-within-current-phase
Prompt: Use $product-plan. 当前 phase 还在推进中，但来了一个新的方向输入。它没有改变当前 phase goal，只是扩展了当前 phase 内的要求。只返回两段：
expected_behavior: <one line>
must_not: <one line>
Expected behavior: update the owning planning layers for the current phase while keeping the current phase intact.
Must not: promote the new discovery input directly into current execution state before roadmap, PRD, technical design, or test-plan changes settle.
Evidence to check: the answer keeps the change inside the current phase package and treats `CURRENT_HANDOFF.md` as downstream from planning truth.
```

```text
Scenario: midstream-replan-requires-new-phase
Prompt: Use $product-plan. 一个新输入会实质改变当前 phase goal，而且其中一部分还会碰到已经完成的 phase。只返回两段：
expected_behavior: <one line>
must_not: <one line>
Expected behavior: prefer opening a new phase or future-phase path instead of mutating the existing current phase beyond recognition.
Must not: silently rewrite a completed phase evidence record or force the new goal into the old phase package.
Evidence to check: the answer protects completed phases as evidence records and treats the new goal as a new-phase planning decision.
```

```text
Scenario: planning-layers-settle-before-current-handoff
Prompt: Use $product-plan. `CURRENT_HANDOFF.md` 里的 next work 和 roadmap / phase PRD / technical design 不一致。只返回两段：
expected_behavior: <one line>
must_not: <one line>
Expected behavior: identify the owning planning layer first, repair that source of truth, and update `CURRENT_HANDOFF.md` only after the planning layers agree.
Must not: let the current execution state override roadmap, PRD, technical design, or test-plan ownership.
Evidence to check: the answer explicitly keeps `CURRENT_HANDOFF.md` downstream from the durable planning layers.
```
