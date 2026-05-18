# Governance Note Format

Load this when a `provisional candidate` or `promote now` result should be captured as durable governance memory.

This file defines the durable ledger note only. It does not define task-level closeout, reconciliation, or escalation artifacts. Those belong in `candidate-ledger-contract.md`.

## When To Emit A Note

Emit a governance note when:

- the upstream status is `provisional candidate`
- the upstream status is `promote now`

Do not emit a governance note when the status is `local-only`.

## Note Shape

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

## Writing Guidance

- Keep the title short and reusable, not file-name-specific.
- The evidence summary should be compact and concrete.
- The abstract failure mode should stay capability-level and portable.
- `Promotion trigger` may be `already met` when the status is `promote now`.
- `Candidate class` should stay inside the fixed default set unless the bundle has explicitly grown a stronger taxonomy:
  - `governance`
  - `architecture`
  - `boundary`
  - `runtime-platform`
- Keep note fields distinct from the task-level artifacts:
  - `Candidate Closeout`
  - `Candidate Reconciliation`
  - `Governance Escalation`
- `Resolution status` should stay inside the compact default set unless the environment already owns a stronger ledger policy:
  - `open`
  - `promoted`
  - `resolved locally`
- `Resolution note` should stay to one short sentence naming the owner or local reason for closeout.
