# Product Brief Format

Load this when `product-explore` has already judged the opportunity, extracted the smallest strong core, completed a first-pass core stress test, and is ready to converge into its durable handoff artifact.

## When To Use

Use this format only after the exploration has already clarified the current opportunity judgment, target users, smallest strong core, first-pass trade-offs, and unresolved validation tasks that still matter.

Do not use it as an intake questionnaire. It is a convergence artifact, not a discovery substitute or a shortcut around the earlier reframe.

## Required Structure

```text
Status:
Opportunity judgment:
Evidence level:
Problem statement:
Target users:
Smallest strong core:
Core value proposition:
Key design decisions:
Boundaries:
Success signals:
Constraints and assumptions:
Validation tasks:
Recommended next workflow:
```

## Required Quality Bar

- `Opportunity judgment` states whether the direction should advance, keep validating, or pause, and its confidence matches the current `Evidence level`.
- `Problem statement` names the user problem, not just the proposed feature.
- `Target users` are concrete enough to guide downstream planning.
- `Smallest strong core` explains what must remain true for the product to exist as more than a loose feature bundle.
- `Core value proposition` reflects a value judgment that still stands after the first-pass core stress test, not just a feature description.
- `Key design decisions` reflect actual choices made during convergence, not a feature list.
- `Boundaries` say what is explicitly not included yet.
- `Success signals` use facts when available and assumptions when evidence is missing, without hiding thin evidence behind confident language.
- `Validation tasks` name the next concrete actions needed to reduce uncertainty instead of leaving only abstract questions.

## Optional Additions

Add only when useful:

- parked ideas
- rejected alternatives worth remembering
- placeholder metrics clearly labeled as assumptions

## Anti-Patterns

Avoid:

- turning the brief into a PRD
- listing generic aspirations instead of real decisions
- silently promoting assumptions into facts
- silently dropping the opportunity judgment or smallest strong core
- using the brief as execution state or current-phase authority
