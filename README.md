# Skills

Personal agent skills that I use and maintain publicly.

These skills are designed to be small, composable, and easy to install into different agent skill directories. The repository is the source of truth; local agent skill folders can symlink to the skills here so there is only one maintained copy.

## Skills

- [`product-explore`](./skills/product-explore/SKILL.md): Reframes a fuzzy or prematurely solution-shaped product direction into a problem-shaped `Product Brief` before planning.
- [`product-plan`](./skills/product-plan/SKILL.md): Turns a planning-ready direction into a durable planning stack centered on the current or next phase package.
- [`product-validate`](./skills/product-validate/SKILL.md): Stress-tests an existing product plan against docs, terminology, code, and decision boundaries before execution or replanning continues.
- [`skill-governance-escalation`](./skills/skill-governance-escalation/SKILL.md): Auto-audits a concrete issue first, then rules it `local-only`, `provisional candidate`, or `promote now` and routes it to the right repair layer.
- [`skill-referee`](./skills/skill-referee/SKILL.md): Settles ambiguous skill ownership with metadata-first rulings and clear handoff rules.
- [`skill-architect`](./skills/skill-architect/SKILL.md): Locks one skill's kernel first (purpose, trigger boundary, first move, strongest thing, not-this-skill), then picks the minimal shape and decides whether any reference or script earns its place.
- [`skill-maintain`](./skills/skill-maintain/SKILL.md): Repairs drift in one existing skill with the narrowest fix that restores a clear kernel, trigger, first move, and boundary, without redefining its role or kernel.
- [`skill-improve`](./skills/skill-improve/SKILL.md): Uses real usage feedback to push a skill from usable to good, raising its ceiling without overturning its kernel.
- [`devflow`](./skills/devflow/SKILL.md): Single entry point for the devflow series. Reads the project index, decides the current stage from task breakdown to coding handoff, and runs the matching stage skill.
- [`devflow-tasks`](./skills/devflow-tasks/SKILL.md): Turns a PRD into a task breakdown with numbered, estimable tasks that carry completion criteria, priority, dependencies, and a task card each.
- [`devflow-design`](./skills/devflow-design/SKILL.md): Writes the technical design from the task breakdown, PRD, meeting conclusions, and existing code, and sorts open questions into a confirmation list.
- [`devflow-schedule`](./skills/devflow-schedule/SKILL.md): Arranges the tasks into a schedule matrix with weekly goals, milestones, risk buffer, and per-day rows that carry acceptance conditions and dependencies.
- [`devflow-api`](./skills/devflow-api/SKILL.md): Writes the API document that frontend and backend can develop against: parameters, responses, validation rules, error codes, and examples.
- [`devflow-handoff`](./skills/devflow-handoff/SKILL.md): Prepares a task card for each row before coding starts, and after each row and batch checks acceptance, tests, self-review, and document write-back. It does not write code.
- [`code-self-review`](./skills/code-self-review/SKILL.md): Pre-commit review of your own changes, covering dropped return values, side-effect-based validation, duplicate queries, unused imports, mixed responsibilities, and unrelated changes.
- [`session-handoff`](./skills/session-handoff/SKILL.md): Persists a session to a Markdown handoff document, or restores the latest one so another model or session can continue without rereading the old conversation.
- [`progress-report`](./skills/progress-report/SKILL.md): Produces a short progress report for management with a completion percentage and a list of blockers, based on the PRD and the code.
- [`weekly-report`](./skills/weekly-report/SKILL.md): Distills a manager-facing weekly report from session handoff documents and Feishu documents or meetings.

The `devflow-*` skills and most of the workflow skills are written in Chinese and are triggered by Chinese requests.

## Product Workflow

`product-explore -> product-plan -> product-validate -> implementation`

```mermaid
flowchart TD
    A["Fuzzy Or Solution-Shaped Product Idea"] --> B["product-explore"]
    B --> B1["Output: Problem-Shaped Product Brief"]

    B1 --> C["product-plan"]
    C --> C1["DESIGN.md"]
    C --> C2["roadmap"]
    C --> C3["CURRENT_HANDOFF.md"]
    C --> C4["Current Phase HANDOFF.md"]
    C --> C5["Current Phase PRD"]
    C --> C6["Current Phase Technical Design"]
    C --> C7["Current Phase Test Plan"]

    C5 --> D["IMPLEMENTATION_PLAN.md"]
    C6 --> D
    C7 --> D

    D --> E["product-validate"]
    E --> E1["Check Terminology, Boundaries, and Contradictions"]
    E --> E2["Write Back to DESIGN / PRD / Technical / ADR When Needed"]

    E --> F["Implementation"]
    F --> G["Verification / Testing"]
    G --> H["ACCEPTANCE.md"]
    H --> I["Update Phase HANDOFF"]
    I --> J["Update CURRENT_HANDOFF.md"]

    J --> K{"Another Phase?"}
    K -->|Yes| C
    K -->|No| L["Project Complete"]
```

These three product-oriented skills should connect through artifact contracts, not through vague intuition:

- `product-explore`
  - Use when the idea is still fuzzy or the user named a solution too early.
  - Output: `Product Brief`.
  - Does not directly mutate execution-state documents such as `CURRENT_HANDOFF.md`.
- `product-plan`
  - Use when the direction is clear enough to become durable planning artifacts.
  - Output: a planning stack for serious multi-phase work, centered on the current or next phase package and aligned with `DESIGN.md`, roadmap, `CURRENT_HANDOFF.md`, phase handoffs, PRDs, technical designs, test plans, `IMPLEMENTATION_PLAN.md`, and `ACCEPTANCE.md`.
  - Treats `Product Brief` as upstream input, not as current execution state.
- `product-validate`
  - Use after planning and before implementation, or before a major replan.
  - Challenges the existing plan or phase package against docs, code, terminology, and decision boundaries.
  - Can propose document repairs and ADR-worthy decisions, but does not directly take over current-phase execution state.

The most common path is:

1. Recover the real product problem until it becomes a usable `Product Brief`
2. Turn that brief into a planning stack centered on the current or next phase package
3. Use `product-validate` to challenge terminology, code, and decision boundaries
4. Hand off to implementation only after the plan is coherent enough

### Document Layers

`product-plan` uses a layered document model as its working model, not as its product identity. The key distinction is not "one folder per phase" versus "one folder per document type", but **which layer owns which kind of truth** around the phase package and current execution state.

- `DESIGN.md`
  - Holds durable product judgment and long-lived design direction.
  - Best kept at the repository root so it remains visibly distinct from phase and reference docs.
- `docs/roadmap/PROJECT_DEVELOPMENT_PLAN.md`
  - Holds phase sequence, exit conditions, and prerequisites.
- `docs/context/CURRENT_HANDOFF.md`
  - Holds current execution state: active phase, active branch, next work, and verification commands.
- `docs/phases/phase-XX-<slug>/HANDOFF.md`
  - Holds operational handoff information for one phase.
- `docs/prd/`, `docs/technical/`, `docs/testing/`
  - Hold phase requirements, architecture contracts, and test strategy.
- `docs/phases/phase-XX-<slug>/IMPLEMENTATION_PLAN.md`
  - Holds execution slicing and delivery order for the current phase. It is not a second technical design.
- `docs/phases/phase-XX-<slug>/ACCEPTANCE.md`
  - Holds phase-close evidence: commands, results, artifacts, commits, and residual risk.
- `docs/adr/`
  - Holds cross-phase decisions worth preserving long term.

The usual planning-document build order is:

1. `DESIGN.md`
2. roadmap
3. Runtime entrypoint such as `AGENTS.md` or `CLAUDE.md`
4. `docs/context/CURRENT_HANDOFF.md`
5. Current phase `HANDOFF.md`
6. Current phase PRD, technical design, and test plan
7. Current phase `IMPLEMENTATION_PLAN.md`
8. Current phase `ACCEPTANCE.md`

Future phases should usually stay coarse in the roadmap until they are close enough to implement. Unless there is a strong reason, do not fully write every future phase PRD, technical design, and implementation plan up front.

```mermaid
flowchart TD
    A["PRD"] --> A1["Defines What to Build"]
    A --> A2["Defines Who It Is For"]
    A --> A3["Defines Boundaries and Success Criteria"]

    B["Technical Design"] --> B1["Defines How the System Is Designed"]
    B --> B2["Defines Modules / Interfaces / Data Structures"]
    B --> B3["Defines Technical Constraints and Trade-offs"]

    A --> C["IMPLEMENTATION_PLAN"]
    B --> C
    C --> C1["Breaks Design into Executable Steps"]
    C --> C2["Orders the Work"]
    C --> C3["Defines How Each Step Is Verified"]

    C --> D["Implementation and Testing"]
    D --> E["ACCEPTANCE"]

    E --> E1["Records Whether Exit Criteria Were Met"]
    E --> E2["Records Which Commands Actually Ran"]
    E --> E3["Records Results / Artifacts / Residual Risk"]

    A -.answers.-> X["Why Build It"]
    B -.answers.-> Y["How to Design It"]
    C -.answers.-> Z["How to Deliver It"]
    E -.answers.-> W["Was It Actually Completed"]
```

## Development Workflow

`devflow-tasks -> devflow-design -> devflow-schedule -> devflow-api -> devflow-handoff -> implementation`

```mermaid
flowchart TD
    A["PRD + Meeting Conclusions"] --> B["devflow-tasks"]
    B --> B1["Task Breakdown"]

    B1 --> C["devflow-design"]
    C --> C1["Technical Design"]
    C --> C2["Confirmation List"]

    C1 --> D["devflow-schedule"]
    C2 --> D
    D --> D1["Schedule Matrix"]

    D1 --> E["devflow-api"]
    E --> E1["API Document"]

    E1 --> F["devflow-handoff"]
    F --> F1["Task Cards"]
    F1 --> G["Implementation"]
    G --> G1["code-self-review"]
    G1 --> H["Acceptance, Tests, And Document Write-Back"]
```

- `devflow`
  - Is the only skill in this series you talk to. It reads the project index (`{项目}-流程索引.md`) to decide the stage and which upstream documents are missing or stale.
  - Calls the stage skill for you, so you do not need to choose one.
- `devflow-tasks`, `devflow-design`, `devflow-schedule`, `devflow-api`
  - Produce the documents of their own stage in order and do not skip a missing upstream document.
- `devflow-handoff`
  - Connects those documents to whoever writes the code. It does not write code.
- `code-self-review`
  - Runs before you commit or announce that the work is done, after the tests pass.

Three reporting and handoff skills sit next to this workflow:

- `session-handoff` saves or restores the context of a project across models and sessions. It keeps one handoff document per project under `~/.agents/session-handoffs/`.
- `weekly-report` writes a weekly report for management from that week's `session-handoff` documents, supplemented by Feishu documents and meetings.
- `progress-report` reports completion percentage and blockers per project from the latest PRD and the code. It is not a weekly report.

## Skill Workflow

`skill-maintain` handles independent single-skill audit and repair. `skill-governance-escalation` handles auto-audit plus optional upward recursion when a concrete issue may have a reusable upstream cause. `skill-improve` raises the ceiling of a skill whose kernel is right.

```mermaid
flowchart TD
    A["One Existing Skill Needs Audit Or Repair"] --> B["skill-maintain"]
    B --> B1["Independent Single-Skill Findings"]
    B --> B2{"Upstream-Check Candidate?"}
    B2 -->|No| C["Local Repair Or Audit Report"]
    B2 -->|Yes, And Governance Review Is Useful| D["skill-governance-escalation"]

    E["Concrete Issue With Unclear Durable Fix Layer"] --> D
    D --> D1["Auto-Audit Findings First"]
    D --> D2["Escalate Only Reusable Candidates"]
    D --> D3["Immediate Local Fix Locus + Durable Upstream Fix Locus"]

    D3 --> F["skill-referee / skill-architect / skill-maintain / project workflow / runtime constraint note"]
```

These governance skills solve different layers of the same problem:

- native `skill-creator` or equivalent initializer
  - Use when the main job is to create or scaffold a skill bundle quickly.
  - Output: a created skill folder or a generic starting bundle.
  - It may consume a frozen enough build brief when one already exists; it does not define the protocol and it does not replace kernel-first design for a reusable skill.

- `skill-governance-escalation`
  - Use when a concrete issue should trigger an explicit governance review.
  - Output: findings, layer classification, upstream status, abstract failure mode, escalation judgment, immediate local fix locus, durable upstream fix locus, governance-note action, and routing guidance.
  - It auto-audits first, then escalates only the findings that warrant reusable upstream repair, and it can emit durable governance candidates without polluting project repos or skill bundles.

- `skill-referee`
  - Use when 2 or more skills may plausibly own the same request and you need metadata-first owner arbitration for ambiguous ownership before redesign or repair.
  - Output: `Primary Owner`, `Do Not Use`, and a handoff rule for the situation being judged.
  - Best used before redesigning one specific skill when the real uncertainty is still who should own the work.
- `skill-architect`
  - Use when the boundary is already clear and the remaining question is how to lock one skill's kernel before any structure work.
  - Output: the kernel sentence, trigger boundary, first move, strongest thing, and not-this-skill boundary, followed by the minimal shape. A simple skill stops there; a complex one also gets component decisions, do-not-add rules, a validation starter, and an initializer handoff as a build brief.
  - This is the pre-create enhancer: the right place to freeze what a downstream initializer should initialize and what it should not invent. Validation support, canonical examples, wrapper examples, and repo-local proof stay subordinate to that brief-owner role.
- `skill-maintain`
  - Use when one existing skill has drift and needs repair without redefining its role or kernel.
  - Output: a default `maintenance verdict` covering the drift diagnosis, repair depth, the maintain-versus-redesign call, any handoff, proof, and residual risk.
  - It repairs what hurts first-read usability most: a kernel that is still implicit, a vague trigger, a hard-to-find first move, a missing boundary, or a dominant path that appears too late.
  - It stays independently usable even if no higher-layer governance review workflow is available in the current environment.
  - This is not the right tool for deciding whether multiple skills should be split, merged, or rerouted from scratch, for redefining one skill's role or build brief protocol from scratch, or for turning one local repair into a multi-layer governance review.
- `skill-improve`
  - Use when a skill works as designed but could be better, and real usage feedback shows where.
  - Output: a feedback signal with its dimension and evidence, a targeted change, and a way to verify the improvement.
  - It only raises the ceiling. A broken baseline goes to `skill-maintain`, and a kernel or shape that must change goes to `skill-architect`.

The most common skill-management paths are:

1. If one existing skill has drift and needs repair without redefining its role or kernel, use `skill-maintain`.
2. If that repair-first audit reveals a suspected reusable upstream cause, optionally escalate with a higher-layer governance review workflow.
3. If the main job is generic initialization or quick scaffolding, start with a native creator or other initializer workflow.
4. If the real problem is ambiguous ownership or handoff between skills, use `skill-referee` to settle owner arbitration first.
5. Once that ownership question is clear, use `skill-architect` to lock the kernel first, produce the build brief, and freeze the minimal shape.
6. Hand that brief to a native creator, manual bootstrap flow, or repo-local initializer without reopening the kernel.
7. If the created skill later drifts, use `skill-maintain` to repair that drift without silently redefining the brief.
8. If the skill does what it should but could be better, use `skill-improve` to act on usage feedback without overturning the kernel.

This bundle does not try to make generic prompts such as "help me make a skill" route to `skill-architect` by default. If those prompts still hit a generic skill creator first, that is expected rather than a defect in this bundle.

Follow-up note: if repeated evidence later shows that one initializer class cannot safely consume the brief, treat that as an upstream integration candidate or governance candidate rather than silently turning this repo into a fork of that initializer.

### Companion Format Files

Many mature skills use companion format files in `references/` for repeated high-value artifact shapes such as product briefs, handoffs, acceptance evidence, or ADRs.

The rule of thumb is:

- use `skill-architect` to decide whether a format file should exist
- use `skill-maintain` to check whether a format file is missing, bloated, vague, ritualized, or drifted from the parent skill while keeping the parent skill's role and kernel stable

High-quality format files should stay short, define when to use them, define when not to use them, distinguish required structure from optional detail, and stay aligned with the parent skill's artifact contract.

## Install

Clone this repository:

```bash
git clone git@github.com:ccomma/skills.git
cd skills
```

Install to a specific skill directory:

```bash
./scripts/install.sh --target ~/.agents/skills
./scripts/install.sh --target ~/.claude/skills
./scripts/install.sh --target ~/.cc-switch/skills
```

Install by profile:

```bash
./scripts/install.sh --profile codex
./scripts/install.sh --profile claude
./scripts/install.sh --profile cc-switch
```

Default install uses the Codex-style target:

```bash
./scripts/install.sh
```

Install to every known target directory that already exists on this machine:

```bash
./scripts/install.sh --all
```

The installer creates symlinks from the target skill directory to this repository. It does not overwrite existing non-symlink skill directories. If a target already has one of these skills as a real directory, back it up or remove it before installing.

## Maintenance

Edit skills in this repository:

```text
skills/<skill-name>/SKILL.md
skills/<skill-name>/references/
skills/<skill-name>/agents/openai.yaml
skills/<skill-name>/scripts/
```

`agents/openai.yaml` is optional, but when present it should stay aligned with the skill name, display name, and default prompt.

Many skills also use companion format files in `references/` for repeated artifact shapes such as product briefs, handoffs, acceptance evidence, or ADRs. Keep those format files short, explicit about when to use them, and aligned with the parent skill's artifact contract.

When a skill is renamed, restructured, or given new references or scripts, check the following without a script:

- The frontmatter `name` equals the directory name.
- Every local relative link in `SKILL.md` resolves.
- Every reference file is cited from `SKILL.md` with a load condition.
- When `agents/openai.yaml` is present, its display name and default prompt match the skill.

`skill-architect` ships two scripts for its own output:

```bash
./skills/skill-architect/scripts/check-build-brief.py <build-brief.txt>
./skills/skill-architect/scripts/check-runtime-smoke.sh
```

The first one validates a build brief written in full mode. The second one runs the runtime smoke harness against a temporary sample.

When installed through symlinks, your local agent runtime reads the same files from this repository, so public maintenance and personal usage do not drift apart.

## Safety

`scripts/install.sh` only writes to the selected target directory. It does not automatically modify `~/.agents/skills`, `~/.cc-switch/skills`, or any other agent folder unless you explicitly choose that target/profile.

## License

MIT
