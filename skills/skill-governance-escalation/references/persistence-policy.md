# Governance Persistence Policy

Load this when deciding whether governance findings should stay inside the current report only or also become durable governance memory.

This file governs durable candidate-note persistence. It does not make task-level artifacts durable by default.

## Persistence Threshold

Persist governance memory only when the upstream status is:

- `provisional candidate`
- `promote now`

Do not persist `local-only` findings.

Default behavior:

- `provisional candidate` -> create or update durable governance memory by default
- `promote now` -> create or update durable governance memory by default before handing off to repair
- `local-only` -> skip durable governance memory by default

Future-looking governance decisions may also be persisted when they are concrete enough to name:

- one reusable failure mode
- one candidate class
- one durable upstream fix locus
- one promotion trigger

Do not persist vague design wishes that still lack a durable fix locus.

The following are coordination artifacts, not ledger rows by themselves:

- `Candidate Closeout`
- `Candidate Reconciliation`
- `Governance Escalation`

They may lead to judgment, closeout, or escalation work, but they are not durable candidate notes unless a valid candidate note is written separately.

## Storage Principle

Governance memory is:

- user-level
- agent-neutral
- outside any project repository
- outside the skill bundle source

It should persist under an agent-state location, not inside project docs and not inside the reusable skill's own folder.

## Path Resolution Order

Resolve the governance-state root in this order:

1. `AGENT_HOME`
2. `AGENT_STATE_HOME`
3. OS fallback

Resolved ledger path:

- `<state-root>/governance/skill-governance-escalation/GOVERNANCE_CANDIDATES.md`

### OS Fallback

- Linux or other Unix:
  - `XDG_STATE_HOME/agent`
  - fallback: `~/.local/state/agent`
- macOS:
  - `~/Library/Application Support/Agent`
- Windows:
  - roaming application-data directory plus `Agent`

## Current-Machine Default

If this environment uses `~/.agents` as agent home, the default ledger path becomes:

- `~/.agents/governance/skill-governance-escalation/GOVERNANCE_CANDIDATES.md`

## Review-Only Versus Implementation Paths

- Review-only path:
  - write or update the governance ledger by default when the status is persistent
  - if the user explicitly asks for report-only or no-write mode, emit the governance note block without writing the file
- Implementation or repair path:
  - create or update the governance ledger when the status is persistent

When a repair executor completes the durable fix and has a valid closeout context, it should update the existing candidate closeout fields instead of creating a second ledger entry.

## Persistence Receipt

When durable governance memory is written or updated, the same reply should explicitly state:

- whether the action was `written` or `updated`
- the full ledger path
- the candidate title

When durable governance memory is skipped, the reply should say so explicitly.

## Anti-Patterns

- storing governance memory inside the current project repo
- storing governance memory inside the reusable skill directory
- persisting every local-only finding
- using vendor-specific runtime homes as the only supported root
