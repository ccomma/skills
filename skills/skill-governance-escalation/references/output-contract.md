# Governance Output Contract

Load this when packaging the escalation verdict from `skill-governance-escalation` into its report contract.

This file defines the verdict-bearing report fields after the skill has already reached an escalation judgment.

It does not define the skill's core identity. It only constrains how the verdict is carried once the judgment is clear.
It also does not define the coordination-artifact shapes; those belong in `candidate-ledger-contract.md`.

## Required Sections

The report must include:

1. observed issue
2. evidence
3. findings
4. layer classification
5. upstream status
6. candidate class when the status is `provisional candidate` or `promote now`
7. abstract failure mode
8. escalation judgment
9. immediate local fix locus, if one is justified
10. durable upstream fix locus, if one is justified
11. promotion trigger when the status is `provisional candidate`
12. governance note action
13. recommended next workflow
14. explicit action options
15. default recommended action
16. layers not to change
17. rationale

## Quality Bar

A good report:

- starts from concrete evidence
- carries the escalation verdict instead of replacing it
- makes the findings list explicit before escalation
- makes the upstream status explicit before durable-fix routing
- names the `Candidate class` when durable candidate memory is warranted
- names one primary owning layer
- explains abstraction without overfitting
- distinguishes immediate local cleanup from durable upstream repair when both matter
- states whether durable governance memory was created, updated, or skipped
- includes the persistence receipt when a durable note was written: action, full path, and candidate title
- does not confuse ledger notes with task-level artifacts such as closeout, reconciliation, or governance escalation blocks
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
