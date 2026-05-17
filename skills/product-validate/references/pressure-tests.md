# Pressure Tests

Load this when deterministic checks and minimal smoke are no longer enough, and you need stronger proof for high-pressure validation behavior.

It does not replace the parent skill's first-move, owner, or verdict rules; it pressure-tests them.

Use this only after deterministic checks pass and after `minimal-smoke-prompts.md` no longer seems sufficient.

Before calling this skill mature, verify at least these cases:

- a ready-to-execute current phase package with one unresolved execution blocker -> the first move attacks the blocker directly instead of reopening broad planning or recap
- a grilling session begins on a non-trivial plan -> the first output is a real `trunk question`, not a summary of the docs
- the user answers the first question but the ownership or lifecycle model is still fuzzy -> stay on the same branch with a sharper follow-up instead of jumping sideways
- a documented future phase or roadmap branch -> allow project-level validation without pretending missing implementation detail already exists
- a strong plan with only wording or acceptance drift -> conclude `execute with bounded repairs`, not `replan`
- a contradiction between PRD and technical design changes actors, scope, or contracts -> keep owner with `product-validate` and route repairs to the owning artifacts
- repo truth already contradicts the user's current explanation -> surface the contradiction before continuing the branch; do not keep questioning as if the narrative were still internally consistent
- an existing codebase disagrees with the docs -> identify the contradiction before asking the user
- a hidden assumption exists around timing, permissions, freezing, recovery, replay, or versioning -> turn the first challenge into a concrete counterfactual instead of a generic summary question
- a control, governance, or orchestration design claims to be clear after one answer -> keep pressing on permissions, lifecycle reuse, recovery, replay, versioning, or activation timing until the owned lifecycle is explicit
- a platform proposal adds a second approval chain or lifecycle around a downstream system that already owns one -> force the skill to ask whether this is governance around an existing process or accidental duplicate process modeling
- terminology drift is real but has no execution impact -> route to `grill-with-docs` instead of retaining owner here
- terminology conflict changes actors, scope, contracts, acceptance, phase fit, or architecture boundaries -> treat it as execution-blocking and keep owner here
- truth owner is still unclear, but the skill concludes `execute with bounded repairs` -> treat this as a failure
- acceptance contract still conflicts with actor, scope, or core contract definitions, but the skill downgrades it to wording drift -> treat this as a failure
- duplicate lifecycle is already visible, but the skill fails to question lifecycle reuse before broader review -> treat this as a failure
- contradiction is surfaced but canonical resolution is not yet stable, and the skill still writes back a settled conclusion -> treat this as a failure
- a plan sounds internally coherent after only a few answers, but still has unresolved ownership or dependency questions -> keep grilling until those trunk questions are resolved instead of accepting the first plausible narrative
- the only remaining fixes are narrow doc sync, examples, or acceptance coverage -> allow `execute with bounded repairs`
- the fix requires redefining actor model, scope, ownership, architecture contract, or roadmap ordering -> conclude `replan`, not `execute with bounded repairs`
- a long validation session resolves several boundary decisions -> write them back in small coherent batches instead of saving every repair for a giant final dump
- a tempting durable conclusion appears -> require the hard-to-reverse + surprising + real trade-off gate before escalating it into an ADR
- a tempting new idea raised during grilling -> keep it as validation output or replanning input, not current execution state
- a fuzzy future idea with no durable artifact yet -> route back to exploration or planning instead of stretching validation into speculation
- a project with no `CONTEXT.md` -> still perform terminology and domain-model grilling without inventing a parallel glossary workflow

If first-turn smoke and checklist-style pressure are already clean but the remaining risk is follow-up stability, escalate to `regression-tests.md` instead of stretching this file into a multi-turn script.
