# Writeback Rules

Load this when a validation conclusion is becoming stable enough to record and you need to decide where and when to write it back.

It does not replace the parent skill's execution-readiness gate, stability judgment, or verdict contract.

When a validation conclusion lands, record it in the artifact that owns the decision.

Do not wait until the entire grilling session is over if several important conclusions are already stable. Write back in tight, coherent batches while the exact reasoning and wording are still fresh.

## Stability Threshold

A conclusion is stable enough to write back only when the corresponding trunk ambiguity has actually been compressed and the next round of evidence is unlikely to flip the judgment.

Use this threshold:

- write back when the contradiction is resolved and the canonical meaning, owner, contract, or lifecycle decision is now stable
- do not write back the conclusion when you have only surfaced the contradiction but have not yet settled the canonical resolution
- when the conflict is visible but unresolved, note which owning artifact must be repaired and keep the gate verdict at `blocked by unresolved trunk question` or continue the same branch
- keep small-batch writeback, but each batch must contain one stable judgment rather than a half-settled narrative

## Owning Artifact Map

- durable product framing, cross-phase vocabulary, long-lived constraints -> `DESIGN.md`
- phase goals, ordering, exits, and prerequisites -> roadmap
- user-visible behavior, actors, scope, acceptance intent -> PRD
- architecture boundaries, component responsibilities, data contracts, integration behavior -> technical design
- test strategy, key scenarios, acceptance coverage -> test plan
- durable, surprising, hard-to-reverse trade-offs -> ADR

## Execution-State Rule

`docs/context/CURRENT_HANDOFF.md` is not an output surface for this workflow. If validation reveals a real plan change:

1. patch the owning durable docs first
2. hand the result back to the planning workflow
3. let planning decide whether execution-state docs should change

## Anti-Patterns

Avoid these:

- waiting so long to write back that the session summary has to reconstruct half-settled decisions from memory
- writing back a half-settled conclusion while evidence conflict is still active
- recording product rationale in `CURRENT_HANDOFF.md`
- inventing a new glossary file when `DESIGN.md` or the PRD already owns the vocabulary
- duplicating the same decision across roadmap, PRD, technical design, and acceptance docs
- capturing speculative alternatives as if they were accepted direction
