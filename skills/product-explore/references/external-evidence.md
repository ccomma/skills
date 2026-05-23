# External Evidence Protocol

Load this when opportunity judgment depends on time-sensitive public signals, visible market behavior, or evidence gaps that cannot be resolved from the user's current description alone.

## When To Use

Use this reference only when:

- Step 1 already established that the main uncertainty is the opportunity rather than the core
- public signals or market-facing evidence are necessary to move from a vague claim toward an initial judgment
- the next useful action is to decide what AI can gather now versus what the user must validate next

Do not load this for ordinary core extraction, routine lens work, or as a generic market-research playbook.

## Core Job

This reference does not turn `product-explore` into a full market research workflow. It exists to help the skill:

- label evidence honestly
- choose the smallest useful public signal search
- decide when AI-led external research is enough for a first-pass read
- decide when the user must supply stronger validation evidence

## Evidence Ladder

Use these labels consistently:

- `fact`: provided by the user or directly observed in current artifacts
- `signal`: first-pass public evidence such as reviews, comments, open discussions, listings, or visible competitor behavior
- `assumption`: plausible but not yet validated
- `unknown`: important and still unanswered
- `validation task`: the next action required to reduce a material uncertainty

Rule:

- never promote a `signal` into a `fact`
- never promote an `assumption` into validated market truth just to make the brief cleaner

## Signal Types -> Channel Types

Choose the smallest channel type that matches the signal you need:

- demand expression -> content communities or public discussion surfaces
- dissatisfaction with substitutes -> comments, reviews, or app-store-like feedback surfaces
- operational workaround cost -> professional networks, recruiting surfaces, or visible job/process evidence
- willingness to spend time or money -> commerce or transaction-adjacent surfaces
- category crowding or openings -> competitor surfaces, pricing pages, onboarding, or help-center material
- direct user reality -> user-owned evidence such as interviews, support logs, sales notes, product usage, or internal data

Keep these channel types abstract in the reusable core. Platform-specific choices belong in runtime or region adaptation, not here.

## AI-Led First Pass

AI may do a first-pass external read when the question is:

- whether public discussion suggests the opportunity is even worth exploring
- what substitutes or competitors are visibly present
- how users publicly describe the pain
- whether the space looks obviously crowded, empty, or weakly differentiated

AI should output:

- observed public signals
- the current evidence label for each important claim
- the highest-risk unresolved assumption
- the next validation task

AI should not claim:

- that demand is fully validated
- that willingness to pay is proven
- that current market timing is settled
- that the opportunity is ready for planning without stronger evidence

## When The User Must Supply Stronger Evidence

Require explicit user-side validation tasks when the remaining uncertainty depends on:

- login-only or closed-community information
- private or first-party business data
- actual customer, sales, support, or operations feedback
- real willingness to pay or migration cost
- direct user interviews, pilots, or prototype tests

In these cases, stop short of a final market conclusion. Give an initial judgment only, then name what the user must verify next.

## Minimal Validation Task Template

Use the smallest task template that can change the decision:

```text
Validation target:
Current label: [signal/assumption/unknown]
Suggested channel type:
What to collect:
What result would strengthen the opportunity:
What result would weaken or kill the opportunity:
```

## Anti-Patterns

Avoid:

- treating public buzz as proof of durable demand
- treating review snippets as proof of willingness to pay
- turning this protocol into a full research curriculum
- hard-coding region-specific platform names into the reusable rule layer
