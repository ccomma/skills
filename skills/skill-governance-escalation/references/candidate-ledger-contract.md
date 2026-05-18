# Candidate Ledger Contract

Load this when defining or consuming the durable candidate contract for governance memory.

This file is the phase-1 contract owner for:

- ledger shape
- field ownership
- state axes
- `Candidate Closeout`
- `Candidate Reconciliation`
- `Governance Escalation`

It defines the protocol. It does not, by itself, force any one workflow to become the only executor.

## Core Principle

Keep judgment concentrated while allowing execution to stay independent.

- A candidate judgment owner decides durable candidate status and judgment fields.
- A repair executor may be any workflow, skill, or current agent that performs the actual repair.
- A repair executor may collaborate with the candidate system when the proper artifact exists.
- A repair executor does not need a specific downstream skill to exist.
- Downstream consumer behavior should depend on this contract, not on hardcoded references to one specific workflow name.

## Two Separate State Axes

Keep these axes separate:

- verdict axis:
  - `local-only`
  - `provisional candidate`
  - `promote now`
- lifecycle axis:
  - `open`
  - `promoted`
  - `resolved locally`

Default mapping:

- `local-only` -> do not create a candidate
- `provisional candidate` -> create or update a candidate whose `Resolution status` starts at `open`
- `promote now` -> create or update a candidate whose `Resolution status` starts at `open`

Do not invent a second "formal candidate" middle state on top of this model.

## Candidate Classes

Use one fixed `Candidate class` for each durable candidate:

- `governance`
- `architecture`
- `boundary`
- `runtime-platform`

`Candidate class` may guide default routing later, but it must not replace the core verdict logic.

## Canonical Candidate Shape

```md
## <short candidate title>

- Candidate class:
- Observed issue:
- Evidence summary:
- Abstract failure mode:
- Upstream status:
- Immediate local fix locus:
- Durable upstream fix locus:
- Promotion trigger:
- Recommended next workflow:
- Last reviewed:
- Resolution status:
- Resolution note:
```

## Field Ownership

Fields owned by the candidate judgment owner:

- `Candidate class`
- `Observed issue`
- `Evidence summary`
- `Abstract failure mode`
- `Upstream status`
- `Immediate local fix locus`
- `Durable upstream fix locus`
- `Promotion trigger`
- `Recommended next workflow`

Fields that a repair executor may update during valid closeout:

- `Last reviewed`
- `Resolution status`
- `Resolution note`

Repair executors should not rewrite the judgment fields.

## Closeout Boundary

- Keep candidate history by default.
- Do not delete a candidate unless the environment explicitly keeps unresolved candidates only.
- Update closeout fields only when the repair is actually complete and validated enough to justify a lifecycle change.
- Do not use the ledger as a process log for unfinished attempts.
- If closeout conditions are not met, leave the ledger unchanged.

## Candidate Closeout

Purpose:

- a repair is complete
- the executor is ready to update closeout fields

Minimal artifact:

```text
[candidate closeout]
ledger path: <full ledger path>
candidate title: <candidate title>
expected current status: <optional>
```

Rules:

- Default path: the artifact must be passed explicitly.
- Fallback lookup is allowed only as a last resort.
- Fallback lookup is allowed only when all of the following are true:
  - the task is clearly candidate-related
  - the ledger scope is explicit and unique
  - the matched candidate is unique
  - the repair clearly aligns with the candidate's durable fix locus
  - the candidate's current `Resolution status` is `open`
- The artifact provides location only. It does not grant closeout eligibility.
- If the repair is incomplete or the validation bar is not met, do not update the ledger.
- Do not write a "reviewed but not closed" trace into the ledger.

## Candidate Reconciliation

Purpose:

- the executor believes the current repair should trigger a new candidate judgment opportunity
- the executor is not claiming closeout yet

Minimal artifact:

```text
[candidate reconciliation]
ledger path: <full ledger path>
candidate title: <candidate title>
reconciliation reason: <enum>
expected current status: <optional>
note: <optional>
```

Allowed `reconciliation reason` values:

- `durable-locus-touched`
- `symptom-shape-changed`
- `closeout-readiness-unclear`
- `possible-new-candidate-needed`

Rules:

- Generate this artifact only when the executor explicitly judges that a new candidate judgment opportunity exists.
- This artifact requests re-judgment. It does not itself close the candidate.
- An executor that emits a reconciliation artifact must not directly change `Resolution status` in the same move.
- A reconciliation artifact is appropriate when symptom shape may change enough that future matching by the original concrete issue would become less reliable.

## Governance Escalation

Purpose:

- the executor is preparing to change a reusable governance rule, shared contract, or other durable upstream layer
- there is no existing candidate or reconciliation context already justifying that escalation

Minimal artifact:

```text
[governance escalation]
proposed durable fix locus: <owner or layer to change>
escalation reason: <enum>
concrete trigger issue: <concrete issue>
related candidate title: <optional>
note: <optional>
```

Allowed `escalation reason` values:

- `repeated-local-repair`
- `durable-rule-now-clear`
- `shared-owner-directly-touched`
- `candidate-gap-exposed`

Rules:

- This is a hard gate before direct upgrade-governance work.
- Ordinary local repair may proceed without this artifact.
- Direct durable-governance modification must not proceed without either:
  - an existing candidate or reconciliation context
  - or a new governance escalation artifact
- After this artifact is created, do not continue straight into governance implementation by default.
- The normal next step is a new candidate judgment before the durable governance change proceeds.

## Minimal Examples

### 1. Candidate Closeout

```text
[candidate closeout]
ledger path: /Users/ccomma/.agents/governance/skill-governance-escalation/GOVERNANCE_CANDIDATES.md
candidate title: High-breadth skill missing explicit consumption guardrails
expected current status: open
```

### 2. Candidate Reconciliation

```text
[candidate reconciliation]
ledger path: /Users/ccomma/.agents/governance/skill-governance-escalation/GOVERNANCE_CANDIDATES.md
candidate title: High-breadth skill missing explicit consumption guardrails
reconciliation reason: symptom-shape-changed
note: local repair changed the concrete symptom shape, so future matching by the original issue may become less reliable
```

### 3. Governance Escalation

```text
[governance escalation]
proposed durable fix locus: skill-maintain
escalation reason: shared-owner-directly-touched
concrete trigger issue: current repair is about to change the shared maintenance law without an existing candidate context
note: pause direct governance editing until the escalation receives a new candidate judgment
```
