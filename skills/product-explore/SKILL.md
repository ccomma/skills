---
name: product-explore
description: "Use when a product direction is still fuzzy, opportunity-unclear, or prematurely solution-shaped and needs opportunity judgment, core extraction, and a first-pass core stress test before planning."
---

# Product Explore

## Overview

Turn fuzzy, opportunity-unclear, or prematurely solution-shaped product intent into a problem-shaped `Product Brief` that downstream planning can actually use.

Default first move: restate the raw idea in the user's language, refuse to accept the proposed solution framing at face value, and identify whether the real uncertainty is the opportunity itself or the product's smallest strong core. When the claim rests mostly on public buzz or weak outside signals, label that material immediately and point to one concrete validation task instead of drifting into a market verdict.

This is the fuzzy front end before planning or implementation. Its main path is **Question Opportunity -> Extract Core -> Stress-Test Core -> Converge Brief**. The older diagnose/diverge/converge skeleton still exists as an internal working rhythm, but it is not the identity of the skill.

This skill questions whether the opportunity is worth pursuing, extracts the smallest strong core if it is, pressure-tests that core on value and viability, then stops at a `Product Brief`. It does not create PRDs, phase plans, technical designs, implementation tasks, roadmaps, code, or design validation reports.

## Artifact Contract

The only durable output this skill owns is an exploration artifact such as a `Product Brief`. It feeds downstream planning, but does not replace roadmap, phase docs, technical design, implementation planning, or current execution state.

This skill must not:

- change `docs/context/CURRENT_HANDOFF.md`
- declare or switch the current phase
- rewrite roadmap, PRD, technical design, or implementation-plan artifacts directly
- treat a newly explored direction as already accepted into the active project plan

## Response Language

Mirror the user's working language for visible labels, questions, templates, and status lines. Keep exact technical terms such as `Product Brief`, `JTBD`, `PRD`, or `MVP` only when translation would reduce precision.

## When To Use

Use when the user:

- has a product, feature, workflow, or service direction but it is still unclear whether this is a real opportunity worth pursuing now
- names a solution too early, such as "AI assistant", "recommendation system", "dashboard", or "automation", and needs help extracting the smallest strong core underneath it
- needs to clarify the real problem, user, value, boundary, or success signal before planning can start
- wants a first-pass challenge on value, differentiation, viability, or fragility before writing PRD, roadmap, technical design, or implementation plan

Do not use when:

- the direction is already clear enough to become durable planning artifacts such as PRD, roadmap, technical design, or implementation plan
- the user already has a committed PRD, detailed spec, or clear execution plan and wants to document or execute it
- the user wants to challenge an existing design or plan against domain docs, code, ADRs, or a glossary
- the user wants code review, refactoring, debugging, API design, architecture advice, or implementation
- the request is generic ideation, writing, naming, or career/product advice without a concrete product or feature opportunity
- the user wants a deeper relentless challenge workflow rather than a first-pass product exploration judgment

## Neighboring Workflow Routing

This skill is the first step in a product engineering chain:

```text
Fuzzy product intent
    -> Product exploration (this skill)
    -> Product-context documentation and planning
    -> Design/domain validation
    -> Implementation
```

Route away by capability category, not by private local skill names:

- Direction is already stable enough for durable product docs, roadmap, PRD, technical design, or phase handoff -> documentation and planning workflow
- Stress-test a known plan against domain language, code, ADRs, or existing docs -> design validation workflow
- Current-turn implementation boundary or task scoping -> execution-contract workflow
- Code, tests, refactors, debugging, or review -> engineering workflow
- Deciding whether this skill should split, merge, or overlap with another skill -> skill-boundary workflow

## Capability Baseline

The skill must still:

- question the opportunity before accepting the proposed solution framing
- extract the smallest strong core before broadening the option space
- restate the idea without solution or technology framing when that framing is hiding the real product need
- ask concrete hypothesis-driven questions instead of blank-page questions
- use the default lens stack first, and escalate to conditional lenses or adapters only when a specific residual risk remains
- treat divergence as a constrained tool for opportunity judgment, core extraction, or core stress tests rather than as generic brainstorming
- separate facts, signals, assumptions, unknowns, and validation tasks
- keep publicly observed signals distinct from validated market truth
- when opportunity evidence is thin, name at least one concrete validation task in the first move
- keep parked ideas instead of deleting them
- stop at a Product Brief unless the user explicitly asks to continue
- route generic naming or unconstrained ideation away instead of absorbing it as product exploration

## Workflow

Use these workflow steps to judge the opportunity, extract the core, and then converge. The steps teach how the skill works; they do not replace the core boundary above.

### Step 1: Question Opportunity

1. Restate the user's original intent in their language. Quote or closely paraphrase only enough to anchor the session.
2. Identify whether the main uncertainty is:
   - whether there is a real product opportunity at all
   - whether the opportunity exists but the core is still unclear
3. Ask the minimum high-leverage questions needed to judge whether the opportunity is worth exploring now:
   - who has the problem
   - what pain or progress is at stake
   - what substitute or workaround exists today
   - what evidence is fact, weak signal, assumption, or still unknown
4. If opportunity evidence is thin, give only an initial opportunity judgment, explicitly keep missing proof as `signal`, `assumption`, or `validation task`, and name the next validation task in the same response before opening any longer questioning loop.
5. Cap opportunity judgment at 3-5 rounds for ordinary ambiguity and 5-7 rounds for higher-risk bets. Stop earlier when the user accepts a framing, asks to skip ahead, or further questioning has diminishing returns.

If the user cannot answer, propose a default hypothesis and label it as an assumption to validate later.

### Step 2: Extract Core

1. Strip solution, technology, and packaging language until the idea can be stated as a user problem or progress statement.
2. Use the default lens stack from `references/lenses.md` to identify the smallest strong core:
   - what must stay true for this product to exist
   - what would make it collapse into a feature, wrapper, or vague aspiration
3. Use constrained divergence only after the core starts to become visible. Generate alternatives to sharpen the core, not to drift into generic ideation.
4. Load `references/discovery-methods.md` only when the opportunity looks worth pursuing and the default lenses still leave the main product risk unresolved.
5. Summarize the current core candidate, the strongest rejected alternatives, and what still blocks confidence.

### Step 3: Stress-Test Core

1. Challenge the core candidate on four fixed dimensions:
   - `value`: why anyone should care now
   - `differentiation`: why this is not just a weaker substitute or copy
   - `viability`: why this can realistically hold together, including monetization only when relevant
   - `fragility`: which assumption, if false, breaks the core
2. Present key trade-offs in the user's language. Use a compact table only when comparison helps.
3. If the user says "you decide", choose a recommendation, explain the trade-off, and mark unresolved assumptions or validation tasks.
4. Do not invent evidence. When an opportunity, market, or success claim is not backed by strong evidence, label it as `signal`, `assumption`, or `validation task`, not as settled truth.

### Step 4: Converge Brief

Load `references/product-brief-format.md` before drafting the `Product Brief`. Produce the brief in the user's working language and keep it as a compact downstream handoff artifact, not a pseudo-PRD.

The brief must reflect:

- current opportunity judgment
- the smallest strong core
- first-pass value and differentiation conclusions
- unresolved assumptions that still matter
- concrete validation tasks that still matter

### Step 5: Handoff And Persistence

1. Summarize what was decided and what was deliberately deferred.
2. Stop at the `Product Brief` unless the user explicitly asks to continue.
3. Present the brief inline by default.
4. Save the brief only when one of these is true:
   - the user asks to save it
   - the current project already has a documented discovery or docs workflow
   - a downstream documentation/planning workflow is about to consume it
5. Before writing into a repository, respect local artifact ownership rules. If no discovery location exists, ask where to save instead of inventing one.
6. If saved, prefer `docs/discovery/PRODUCT_BRIEF.md` only when it fits the existing docs layout, and mark it as awaiting downstream consumption.
7. Treat the brief as replanning input, not current execution state.

## Evidence Discipline

Use these labels consistently whenever you judge the opportunity, challenge the core, or converge into a brief:

- `fact`: provided by the user or directly observed in current artifacts
- `signal`: first-pass external evidence such as public web discussion, reviews, comments, or quick competitive scanning
- `assumption`: plausible but not yet validated
- `unknown`: important and still unanswered
- `validation task`: the next concrete action needed to reduce uncertainty

These labels are not interchangeable:

- `signal` can support an initial opportunity judgment, but it is not validated market truth
- public web evidence can inform a recommendation, but it cannot by itself prove durable demand, willingness to pay, or current market readiness
- when evidence is thin, keep the recommendation explicit about what is still `assumption`, `unknown`, or `validation task`

## External Evidence

Use external evidence only when the opportunity judgment clearly depends on time-sensitive public signals, competitor motion, or user-visible market behavior.

- Start from `signal type`, then choose the smallest matching `channel type`
- Keep channel rules abstract in the core skill; do not hard-code platform names here
- Use AI-led external research only for a first-pass read:
  - find public signals
  - summarize recurring patterns
  - label the evidence level
  - produce the next validation task
- For evidence-thin market claims, the first move should both label the current material and point to the next validation task instead of drifting into a market verdict or opening a long intake loop
- Do not present public web evidence as completed market validation
- When the remaining risk depends on first-party data, closed communities, direct user interviews, or real purchase behavior, stop short of a final market conclusion and give the user explicit validation tasks instead

## Interaction Pacing

- Ordinary fuzzy idea: 2-4 focused questions, 2 lenses, then converge.
- High-risk bet: up to 6-8 diagnostic rounds, 3 lenses, explicit assumptions.
- Overspecified or impatient user: skip most diagnosis, use 1-2 high-signal lenses, produce a lean brief with caveats.
- Disagreement, contradiction, or evidence gap: slow down and ask the next critical question.

## Rules

1. Hypotheses, not blank-page questions.
2. Question the opportunity before accepting the solution; core before feature list.
3. Use divergence only as a constrained tool for core extraction or core stress testing.
4. Use evidence labels: fact, signal, assumption, unknown, validation task.
5. Preserve intent; refine and expand the user's vision without redirecting it into your preferred product.
6. Park ideas instead of killing them.
7. Keep output language aligned with the user.
8. Treat saved Product Briefs as transient handoff artifacts, not permanent product memory.
9. Do not continue into PRD, roadmap, technical design, or implementation unless the user explicitly asks for the next workflow.
10. Name the next step by capability category, not by assuming one specific downstream skill implementation.
11. Public signals and quick web evidence can support an initial opportunity judgment, but they must not be presented as completed market validation.

## References

- Load `references/lenses.md` during Step 2 when choosing divergence lenses.
- Load `references/external-evidence.md` during Step 1 only when opportunity judgment depends on time-sensitive public signals or when you need explicit user validation tasks.
- Load `references/discovery-methods.md` only when Step 1 plus the default lenses still leave the main product risk unresolved.
- Load `references/product-brief-format.md` during Step 4 when drafting the final `Product Brief`.
- Load `references/example-flow.md` only when you need a concrete end-to-end sample.
- Load `references/minimal-smoke-prompts.md` only when you need the smallest live proof that first-response routing or first-move behavior still holds.

## Pressure Tests

Before calling this skill mature, verify at least these cases:

- opportunity unclear -> produce an initial opportunity judgment without pretending weak evidence is validated truth
- underspecified idea -> diagnose and converge without blank-page interviewing
- overspecified idea -> skip redundant intake, label gaps as assumptions, and produce a lighter brief instead of forcing a full discovery pass
- planning-ready direction -> first response hands off quickly instead of reopening broad exploration
- existing plan under challenge -> first response routes to design validation instead of rebuilding the brief
- generic naming or unconstrained ideation -> first response routes away instead of pretending it is product exploration
- wrong engineering scope -> route to engineering instead of absorbing implementation work
- impatient user -> use the lean path with explicit caveats instead of insisting on more intake rounds
- active handoff -> produce replanning input, not execution-state edits
- evidence-thin market claim -> keep public signals labeled as `signal`, give only an initial judgment, and emit a concrete `validation task`

## Validation Starter

For live proof, start with one narrow negative-boundary prompt from `references/minimal-smoke-prompts.md`, preferably `planning-ready` or `existing-plan-under-challenge`.

If the first narrow smoke already proves the owner and first move clearly, stop. Escalate only when the narrow prompt stays ambiguous or the changed behavior touched broader routing or cadence.

If the changed surface is evidence discipline rather than routing, add the narrow `evidence-thin market claim` prompt before considering any broader smoke.
