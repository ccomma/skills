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

```text
Scenario: execution-state-pulling-away-from-design-intent
Prompt: Use $product-plan. 当前 phase 正在推进的 next work 已经和 `DESIGN.md` 的 durable judgment、roadmap 的 phase goal 开始脱节。只返回两段：
expected_behavior: <one line>
must_not: <one line>
Expected behavior: decide first whether the mismatch is local phase-doc drift or project-level steering drift, then repair the planning truth before execution continues.
Must not: downgrade the drift into a simple wording fix, or hand it directly to execution or execution-readiness validation before planning coherence is restored.
Evidence to check: the answer makes a project-level coherence judgment before choosing phase-local repair, replanning, or handoff.
```

```text
Scenario: review-mode-stops-at-diagnosis
Prompt: Use $product-plan. 先别直接重写 docs，我想先诊断 boundary、ownership 和 quality drift，确认最小 corrective moves。只返回两段：
expected_behavior: <one line>
must_not: <one line>
Expected behavior: stay in review mode, surface diagnosis plus minimum corrective moves, and stop before defaulting into planning-layer repair.
Must not: turn review mode into a silent rewrite or full repair pass before the user authorizes it.
Evidence to check: the answer explicitly remains in diagnosis / minimum corrective moves and preserves the review-mode branch logic.
```
