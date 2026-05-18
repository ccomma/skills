---
name: product-validate
description: "Use when a ready-to-execute phase package, PRD, technical design, roadmap slice, or similar plan may still hide blocking ambiguity and must be challenged against docs, code, and ownership before implementation starts or replanning is chosen."
---

# Product Validate

Pressure-test a ready-to-execute product plan until the next correct move is clear: `execute`, `execute with bounded repairs`, `replan`, or stay `blocked by unresolved trunk question`.

This skill owns execution-readiness, not generic product critique. It is for the moment when a phase package, PRD, technical design, roadmap slice, or design doc already looks close to implementation, but hidden ambiguity may still break execution.

<what-to-do>

Treat the current plan as a hypothesis to falsify before implementation begins.

Default to the current phase or replanning slice that is already being considered for execution. Move up to project-level direction only when that future direction already exists in durable artifacts such as a roadmap, design doc, ADRs, or written future phase plans.

Start with the strongest unresolved `trunk question`, not a recap. If the repo can answer that question, inspect first and use the evidence immediately. If the repo cannot answer it, ask one hard question that exposes the most dangerous hidden assumption.

Drive toward `execution-readiness`: is the plan clear enough on actors, scope, contracts, acceptance intent, phase fit, ownership, lifecycle reuse, recovery, and activation timing that implementation can start without reopening product decisions.

If the most dangerous new information is an evidence conflict, surface the contradiction before continuing. A valid first move may be `contradiction statement -> why it blocks execution-readiness -> next trunk question`, not only a question.

Keep pressing the same branch until it resolves. Do not switch to summaries, side branches, or doc cleanups while the core model is still fuzzy.

Write stable conclusions back to the artifact that owns them in small batches. Stop when the next correct move is clear: `execute`, `execute with bounded repairs`, `replan`, or stay `blocked by unresolved trunk question`.

</what-to-do>

<boundaries>

Use this only when there is already a real plan under execution-readiness review: a phase package, PRD, technical design, test plan, roadmap slice, design doc, or equivalent durable artifact.

Do not use this for fuzzy discovery, first-time planning, planning-stack creation, implementation slicing, coding, debugging, verification, or code review.

Do not rebuild the planning stack. `product-plan` owns durable planning context and document architecture. `product-explore` owns fuzzy product direction.

Use `grill-with-docs` when the job is only glossary or domain-model clarification and that language drift does not block the current execution decision.

Stay with this skill when terminology conflict has become execution-blocking: if the language mismatch changes actors, scope, contracts, acceptance, phase fit, or architecture boundaries, it is no longer a glossary-only problem.

Do not create or replace the plan from scratch. Do not update current execution-state handoff artifacts directly. Do not silently turn a speculative validation branch into accepted execution state.

</boundaries>

<workflow>

1. Load the smallest useful context:
   - default phase-level: the current execution-state handoff, the current phase handoff, then the plan artifact under challenge
   - project-level: the roadmap or design-doc section under challenge, then the current handoff only if contradiction checking needs it
   - read ADRs, code, and tests only when needed to confirm or falsify a claim

2. Find the first trunk question before giving any verdict:
   - pick the unresolved question that collapses the most uncertainty or exposes the most dangerous hidden assumption
   - prefer a counterfactual, scenario, timing-boundary, permission-boundary, version-boundary, ownership-boundary, or lifecycle-reuse question over a descriptive recap
   - if repo truth, PRD, technical design, acceptance, roadmap, or current handoff already contradict each other, surface that contradiction explicitly before asking a wider question
   - if the repo already answers that question, inspect and move to the next unresolved trunk question

3. Ask the next highest-leverage question:
   - phrase it as a real challenge, not a soft recap
   - if a contradiction is already visible, state the contradiction first instead of burying it inside the question
   - why it matters
   - your recommended answer
   - what artifact would need to change if the answer lands differently

4. After each answer or new repo evidence:
   - if the new evidence conflicts with the current explanation, surface the conflict immediately before continuing the branch
   - test whether the trunk question is actually resolved or only verbally soothed
   - if it is still fuzzy, the default follow-up shape is: name what is still unresolved -> give your current recommended answer from repo evidence -> ask the next sharper question that must be answered to compress the same trunk
   - do not retreat to broad recap or ask a generic new question without naming the unresolved core first
   - if the trunk is fuzzy because actor, contract, lifecycle, or state ownership semantics are still not pinned down, name that unresolved core directly in the follow-up before moving to the next question
   - prefer follow-ups about ownership, permissions, freezing, recovery, replay, versioning, activation timing, and lifecycle reuse when those semantics are still loose

5. Route terminology by impact:
   - if the issue is only glossary drift with no execution impact, hand off to `grill-with-docs`
   - if terminology conflict changes actors, scope, contracts, acceptance, phase fit, or architecture boundaries, keep the validation here and treat the language mismatch as part of the trunk question

6. Keep grilling until the main contradiction, dependency, ownership, lifecycle, and scenario questions are resolved or explicitly parked.

7. Write back to the owning artifact:
   - update the PRD, technical design, test plan, roadmap, design doc, or other source-of-truth artifact where the decision belongs
   - do not duplicate the same rationale everywhere
   - if the result implies a real plan change, hand back to planning before execution-state docs move

8. Conclude with the default gate contract:
   - `trunk question`
   - `recommended answer`
   - `required doc repair`
   - `verdict`

</workflow>

<verdict-contract>

Default closeout should use this gate contract:

- `trunk question`: the one unresolved or recently resolved question that most affected execution-readiness
- `recommended answer`: the current best answer supported by repo evidence and the grilling session
- `required doc repair`: the smallest owning-artifact change needed before the verdict is trustworthy
- `verdict`: one of the four gate outcomes below

Verdict rules:

- `execute`
  - the trunk question is resolved
  - remaining issues do not change phase intent, core actor or scope, or the core contract being implemented

- `execute with bounded repairs`
  - only narrow repairs remain, such as wording, examples, acceptance coverage, or minor doc sync
  - those repairs do not change phase intent, core actor or scope, or the core contract being implemented
  - this verdict is not allowed while truth owner, lifecycle reuse, activation timing, recovery, replay, versioning, acceptance contract, or execution-blocking terminology still remain unresolved

- `replan`
  - the plan must redefine actors, scope, phase fit, ownership, architecture contract, or roadmap ordering
  - the next correct move is to return to planning before implementation starts

- `blocked by unresolved trunk question`
  - current evidence is not yet strong enough for `execute` or `replan`
  - the next turn should keep attacking that same trunk question rather than broadening the review
  - use this when execution-blocking contradiction is visible but the canonical resolution is not yet stable enough to write back

</verdict-contract>

<rules>

- Use the user's language for visible questions and summaries.
- Prefer inspectable evidence over recollection.
- Default to a hard first question before any broad summary.
- If the repo can answer the next question, inspect before asking.
- One question per turn is the default interaction mode for non-trivial validation.
- Prefer scenario-shaped and counterfactual questions when a trunk decision is still unresolved.
- When evidence conflicts, surface the contradiction before broadening the discussion.
- Do not switch to recap mode while the trunk decision is still fuzzy.
- Tighten terminology when meaning changes, but route purely glossary work away instead of absorbing it.
- Reuse existing downstream lifecycles when the plan does not need a second one.
- Do not stop at the first coherent-sounding answer.
- Do not use `execute with bounded repairs` as a catch-all. If the fix changes phase intent, core actor or scope, or the core contract, escalate to `replan`.
- Do not give `execute` or `execute with bounded repairs` while truth owner, lifecycle reuse, activation timing, recovery, replay, versioning, or acceptance contract are still unresolved.
- Do not create parallel truth; repair the source of truth.

</rules>

<references>

Load `references/validation-lenses.md` when deciding what to challenge. Load `references/terminology-governance.md` when language precision is part of the risk. Load `references/writeback-rules.md` when choosing where to record resolved conclusions. Load `references/adr-format.md` when a decision may deserve an ADR. Load `references/minimal-smoke-prompts.md` when you need the cheapest live proof that owner and first move still match the execution-readiness gate. Load `references/pressure-tests.md` before calling this skill mature. Load `references/regression-tests.md` only when first-turn smoke is already clean and the remaining risk is multi-turn anti-soothing stability.

</references>

<validation-starter>

For live proof, start with one narrow prompt from `references/minimal-smoke-prompts.md`, preferably `terminology-only` or `planning-ready-but-ambiguous`.

If the first narrow smoke already proves owner and first move clearly, stop. Escalate to `references/pressure-tests.md` only when the narrow smoke stays ambiguous or the changed behavior touched broader routing or gate semantics.

</validation-starter>
