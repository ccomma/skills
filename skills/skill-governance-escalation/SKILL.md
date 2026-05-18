---
name: skill-governance-escalation
description: "Use when a concrete issue needs an evidence-based escalation judgment: keep it local, remember it as a reusable candidate, or promote it to a durable upstream repair."
---

# Skill Governance Escalation

Judge whether a concrete issue should stay local or be promoted upward, then route any durable repair to the right layer without over-generalizing. Use this when the local symptom is real, but the open question is whether it should remain a local repair, become a remembered reusable candidate, or justify an upstream governance fix now.

This skill exists to compress one concrete issue into one explicit escalation verdict.

- Trigger boundary: use it when the local issue is concrete, but the durable repair layer is still uncertain.
- First move: auto-audit the current evidence and produce findings before any escalation.
- Strongest thing: it is strongest at preventing unnecessary escalation while still pushing necessary upstream repair.
- Core verdicts: `local-only`, `provisional candidate`, `promote now`.

## Boundaries

Use this when a concrete problem may have more than one plausible repair layer and you need to determine:

- what findings the current change actually produces
- what should be patched locally right now
- whether an upstream reusable fix is also warranted
- which layer should own that durable fix

This workflow may inspect:

- concrete project artifacts such as docs, templates, reports, or entrypoints
- one reusable workflow or skill that appears to be causing repeated problems after the local issue is clear
- a meta-skill when the same governance failure keeps recurring
- a runtime, agent, or model constraint when the issue may not be fixable inside the current skill stack

Do not use this when:

- the fix location is already clear and only one existing skill needs repair -> use `skill-maintain`
- the main issue is ambiguous ownership or handoff between multiple skills -> use `skill-referee`
- the main task is designing a new skill or reshaping one skill whose boundary is already understood -> use `skill-architect`
- the main task is directly repairing project documents after the owning workflow is already known -> use the owning project/document workflow

## Core Rules

- Start from the concrete issue, not from a desired abstraction.
- When this workflow is invoked, default to an auto-audit first. Do not wait for the user to pre-diagnose findings.
- Make the escalation verdict explicit before discussing durable routing or output formatting.
- This workflow is explicitly invoked. It does not imply silent background hooks or automatic execution after every change.
- Abstract only as far as the evidence supports.
- Prefer the lowest layer that can permanently fix the problem.
- Distinguish one-off project drift from repeatable workflow failure.
- Treat routing, ownership, and publishability as governance signals, not as isolated wording bugs.
- Distinguish "local patch now" from "durable upstream repair later" when both are needed.
- Allow the answer to be "the upstream cause is outside the current skill stack" when the evidence points to runtime, agent, or model behavior.
- When the issue is text-heavy and deterministic signal extraction is useful, run `scripts/scan-governance-signals.py` first to gather candidate evidence. Do not let the script replace judgment.
- Keep findings separate from escalation judgments. A local-only finding is still a useful output.
- Classify the post-audit governance status explicitly as `local-only`, `provisional candidate`, or `promote now`.
- Treat `skill-governance-escalation` as the current owner of durable candidate judgment and registration unless a stronger owner is explicitly established later.
- Any workflow may discover the issue first, but reusable-candidate judgment, durable candidate registration, and promotion decisions belong here.
- Persist only reusable governance candidates. Do not create durable note noise for local-only findings.
- Use the governance report as the output container after the escalation verdict is clear; the report is not the skill's core identity.
- Hand off to downstream workflows once the fix locus is clear.
- After the verdict is clear, force one explicit action gate instead of stopping at report fields alone.
- `provisional candidate` means remember first: create or update durable governance memory by default, then recommend candidate-only closeout unless the user explicitly asks to repair now.
- `promote now` means remember and repair now: create or update durable governance memory first, then recommend immediate handoff to the owning repair workflow.
- `local-only` means no durable governance memory write; the report must say that governance persistence was skipped.
- Keep the verdict axis separate from the ledger lifecycle axis:
  - verdict axis: `local-only`, `provisional candidate`, `promote now`
  - ledger lifecycle axis: `open`, `promoted`, `resolved locally`
- When durable governance memory is written, the same reply must say whether it was written or updated, plus the full path and candidate title.
- Use `Candidate class` to distinguish durable candidate types. It may guide the default handoff, but it must not replace the core verdict logic.
- `Candidate class` currently uses the fixed set:
  - `governance`
  - `architecture`
  - `boundary`
  - `runtime-platform`
- `provisional candidate` and `promote now` both create or update a ledger entry whose initial `Resolution status` is `open`.
- The candidate judgment owner owns candidate writes, judgment fields, and lifecycle interpretation.
- A repair executor may be a downstream skill or the current agent.
- A repair executor may update closeout fields only when the repair is complete, verification supports a lifecycle change, and a valid closeout context exists.
- `Candidate Closeout` provides candidate location only. It does not grant closeout eligibility by itself.
- `Candidate Reconciliation` requests re-judgment. It is not a closeout path.
- If closeout readiness is unclear, symptom shape has changed, or a new candidate may be needed, prefer `Candidate Reconciliation` over directly changing `Resolution status`.
- A fallback closeout lookup is a last resort only. Use it only when the task is clearly candidate-related, the ledger scope is explicit and unique, the candidate match is unique, the repair aligns with the durable fix locus, and the candidate is currently `open`.
- Direct durable-governance modification must not proceed without an existing candidate or reconciliation context, or without first producing a `Governance Escalation` artifact.
- A `Governance Escalation` artifact is a hard gate before direct upgrade-governance work. It is not an implementation permit by itself.

## Workflow

### 1. Run The Auto-Audit

Start with the concrete evidence:

- what artifact or behavior looks wrong
- where it appears
- what the user expected instead
- whether the same problem has appeared before
- whether a local fix is still needed even if an upstream cause exists

Load [references/audit-signals.md](references/audit-signals.md) before naming findings.

If the issue lives in skills, templates, docs, or other text artifacts, use `scripts/scan-governance-signals.py` to collect candidate signals such as headings-only templates, mixed-language headings, or local-context leakage before classifying the layer. Prefer scanning the most relevant current files first; use `--exclude` patterns when historical directories would only add noise.

Produce a compact findings list first. Each finding should be marked as one of:

- `local-only finding`
- `upstream-check candidate`
- `runtime/platform candidate`

Do not escalate anything yet.

### 2. Judge The Upstream Status

Before routing any durable fix, decide the overall governance status for the issue:

- `local-only`
- `provisional candidate`
- `promote now`

Use [references/escalation-tests.md](references/escalation-tests.md) before deciding that an issue should move beyond local repair.

Use `local-only` when:

- the current evidence supports only a local fix
- recurrence is unproven or too weakly abstracted
- no durable higher-layer rule is justified yet

Use `provisional candidate` when:

- the evidence already suggests a reusable failure mode
- the local fix still matters now
- the higher-layer fix should be remembered and revisited even if it is not promoted immediately

Use `promote now` when:

- the current evidence is already sufficient to justify an upstream repair
- the durable rule can be stated abstractly and portably
- delaying promotion would mostly create repeated cleanup work

Load [references/persistence-policy.md](references/persistence-policy.md) before deciding whether a governance note should be emitted or written.
Load [references/candidate-ledger-contract.md](references/candidate-ledger-contract.md) before writing or updating any durable candidate.

Default action semantics:

- `local-only` -> default action `C. 暂不处理`
- `provisional candidate` -> default action `A. 仅记录 / 更新 governance candidate`
- `promote now` -> default action `B. 立即进入下游修补 workflow`

When the current task already carries contract artifacts, interpret them before routing any durable follow-up:

- `Candidate Closeout`
  - treat it as closeout context only
  - do not update the ledger unless the repair is complete, validation is strong enough, and the repair aligns with the candidate's durable fix locus
- `Candidate Reconciliation`
  - treat it as a request for a new candidate judgment opportunity
  - do not treat it as a closeout instruction
- `Governance Escalation`
  - treat it as a hard precondition for direct durable-governance change when no candidate or reconciliation context already exists
  - default the next move to a new candidate judgment before implementation continues

### 3. Escalate If Needed

Only escalate findings that look reusable, misowned, or suspiciously higher-layer. Leave pure local findings at the local layer, and do not let routing discussion blur the verdict you just made.

Load [references/layer-model.md](references/layer-model.md) before classifying the layer.

For each escalated finding, decide whether the durable fix primarily belongs to:

- artifact instance
- reusable workflow or skill
- multi-skill boundary
- meta-skill or governance skill
- runtime, agent, or model constraint outside the current skill stack

Use [references/routing-matrix.md](references/routing-matrix.md) when the likely next workflow is not obvious.

If the current work is about to change a reusable governance rule, shared contract, or other durable upstream layer and there is no existing candidate or reconciliation context, stop and require a `Governance Escalation` artifact before continuing. Do not silently turn a local repair into upgrade-governance work.

### 4. Classify The Candidate

If the status is `provisional candidate` or `promote now`, assign one `Candidate class` from the fixed set:

- `governance`
- `architecture`
- `boundary`
- `runtime-platform`

Use [references/candidate-ledger-contract.md](references/candidate-ledger-contract.md) before choosing the class.

The class may influence the default downstream workflow:

- `governance` usually points to `skill-maintain`
- `architecture` usually points to `skill-architect`
- `boundary` usually points to `skill-referee`
- `runtime-platform` usually stops at a constraint note instead of skill repair

Do not let `Candidate class` replace the separate escalation verdict.

### 5. Abstract The Failure Mode

For each escalated finding, turn the concrete symptoms into the narrowest reusable failure mode that still explains the evidence.

Load [references/abstraction-rules.md](references/abstraction-rules.md) before naming the failure mode.

Good outputs at this step look like:

- ownership drift
- portability leakage
- language-strategy drift
- template self-descriptiveness failure
- thin-but-correct core artifact
- helper-layer misplacement

Bad outputs at this step look like:

- a restatement of one filename
- a rule tailored to one private setup
- a sweeping meta-rule based on one accident

### 6. Decide The Final Split Between Local Repair And Upstream Repair

Ask:

- is this local-only, or is it likely to recur?
- would fixing the lower layer only create repeated cleanup work?
- does the higher-layer change stay abstract and portable?
- would escalation bloat a more general workflow with a narrow symptom?
- is the higher-layer cause still inside the skill stack, or has the analysis crossed into runtime/platform behavior?

### 7. Produce The Governance Report

Once the escalation verdict and repair split are clear, load [references/output-contract.md](references/output-contract.md), [references/report-format.md](references/report-format.md), [references/governance-note-format.md](references/governance-note-format.md), and [references/candidate-ledger-contract.md](references/candidate-ledger-contract.md) to package the result.

The report must state:

- the observed issue
- layer classification
- the findings list
- upstream status
- candidate class when the status is `provisional candidate` or `promote now`
- abstract failure mode
- whether escalation is justified
- the immediate local fix locus, if one is justified
- the durable upstream fix locus, if one is justified
- promotion trigger when the issue is a `provisional candidate`
- governance note action
- the recommended downstream workflow
- the explicit action gate with three choices:
  - `A. 仅记录 / 更新 governance candidate`
  - `B. 立即进入下游修补 workflow`
  - `C. 暂不处理`
- the default recommended action for the current upstream status
- which higher layers should not be changed, and why

For `provisional candidate` and `promote now`, write or update the governance candidate ledger by default unless the user explicitly asks for a report-only pass with no durable write.

If the ledger is written, the report must say whether the action was `written` or `updated`, plus the full path and candidate title.

If the status is `local-only`, the report must say that durable governance memory was skipped.

### 8. Hand Off

Once the fix locus is clear:

- route to `skill-maintain` for one existing skill
- route to `skill-architect` when one skill's structure must change after ownership is clear
- route to `skill-referee` for multi-skill ownership ambiguity or owner arbitration
- route to the owning project/document workflow when the problem is local to one project
- stop inside this workflow and record the constraint explicitly when the durable cause is outside the current skill stack
- a repair executor may be a downstream skill or the current agent; the contract does not require a specific downstream skill to exist
- when durable governance memory already exists and the repair later lands, a repair executor with valid `Candidate Closeout` context may update the ledger entry with `Last reviewed`, `Resolution status`, and a short `Resolution note`
- if closeout readiness remains unclear, if the durable locus was touched without clean closeout, if symptom shape changed, or if a new candidate may be needed, emit `Candidate Reconciliation` instead of changing lifecycle state directly
- default candidate re-judgment back to the candidate judgment owner, but do not hard-require a specific workflow name when the current agent can continue that judgment using the same artifact contract
- if direct upgrade-governance work is proposed without existing candidate or reconciliation context, require `Governance Escalation` first and default back to candidate judgment before implementation
- repair executors should not rewrite `Candidate class`, `Promotion trigger`, or other judgment fields owned by this workflow
- do not delete a governance candidate by default; only delete when the ledger policy for that environment explicitly keeps unresolved candidates only

## Output

Use the user's session language for visible report labels and section headers. Keep exact technical tokens such as skill names, file paths, and layer ids verbatim when translation would reduce precision.

For review-only work:

```text
[Localized label for observed issue]:
[Localized label for evidence]:
[Localized label for findings]:
[Localized label for layer classification]:
[Localized label for upstream status]:
[Localized label for candidate class]:
[Localized label for abstract failure mode]:
[Localized label for escalation judgment]:
[Localized label for immediate local fix locus]:
[Localized label for durable upstream fix locus]:
[Localized label for promotion trigger]:
[Localized label for governance note action]:
[Localized label for recommended next workflow]:
[Localized label for action options]:
[Localized label for default action]:
[Localized label for layers not to change]:
[Localized label for rationale]:
```

When the user explicitly asks for implementation after the report, hand off to the owning workflow instead of silently turning this skill into a catch-all repair workflow. If the analysis shows both a local patch and an upstream repair are warranted, make that dual path explicit instead of collapsing them into one vague "fix layer".

The action gate is required even when the recommendation is obvious. Do not end with only a verdict, governance-note judgment, and workflow suggestion.
