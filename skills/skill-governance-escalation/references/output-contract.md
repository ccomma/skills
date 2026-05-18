# Governance Output Contract

Load this when packaging the escalation verdict from `skill-governance-escalation` into its report contract.

This file defines the verdict-bearing report fields after the skill has already reached an escalation judgment.

It does not define the skill's core identity. It only constrains how the verdict is carried once the judgment is clear.

## Required Sections

The report must include:

1. observed issue
2. evidence
3. findings
4. layer classification
5. upstream status
6. abstract failure mode
7. escalation judgment
8. immediate local fix locus, if one is justified
9. durable upstream fix locus, if one is justified
10. promotion trigger when the status is `provisional candidate`
11. governance note action
12. recommended next workflow
13. explicit action options
14. default recommended action
15. layers not to change
16. rationale

## Quality Bar

A good report:

- starts from concrete evidence
- carries the escalation verdict instead of replacing it
- makes the findings list explicit before escalation
- makes the upstream status explicit before durable-fix routing
- names one primary owning layer
- explains abstraction without overfitting
- distinguishes immediate local cleanup from durable upstream repair when both matter
- states whether durable governance memory was created, updated, or skipped
- includes the persistence receipt when a durable note was written: action, full path, and candidate title
- recommends one next workflow, not a vague list
- ends with an explicit action gate rather than assuming the report itself already chose the next move
- says which higher layers should stay untouched when escalation is not justified

A weak report:

- merely restates the complaint
- acts as if the report itself were the workflow's main product
- treats every finding as an upstream problem by default
- names several layers without choosing one
- abstracts too broadly to be actionable
- recommends editing everything "for completeness"
