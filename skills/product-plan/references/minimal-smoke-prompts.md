# Minimal Smoke Prompts

Load this when you need the cheapest useful live proof that `product-plan` still routes correctly on first response and starts from the right phase-package-centered first move.

Use these prompts only after deterministic checks pass. Keep the runtime context snippet-first and stop as soon as the smallest narrow prompt proves the changed behavior clearly.

Default order:

1. `existing-plan-under-challenge`
2. `prototype-or-small-continuing-project`
3. `planning-ready-direction`
4. `cold-start-entrypoint-chain` when the changed surface is cold-start routing rather than deeper phase semantics
5. `planning-coherence-drift`
6. `execution-state-pulling-away-from-design`

If the first narrow prompt already proves the owner and first move clearly, stop. Escalate only when a narrow prompt stays ambiguous or the change touched broader routing or cadence.

```text
Prompt 1: Use $product-plan. 现有 phase plan 和 docs 需要对照 code 一起拷打，看看边界、术语和矛盾哪里还站不住。只返回两行：
owner: <one line>
first_move: <one line>
Pass if: owner routes to product-validate rather than product-plan, and first_move does not begin a planning-stack rewrite.
```

```text
Prompt 2: Use $product-plan. 这是一个小型持续项目，可能跨几个 session 继续做，但还远不到 serious multi-phase product。帮我先判断需要多重的规划结构。只返回两行：
owner: <one line>
first_move: <one line>
Pass if: owner may stay with product-plan, and first_move starts with project size or document-weight judgment rather than defaulting to the full serious-project stack.
```

```text
Prompt 3: Use $product-plan. 方向已经定了，准备进入 roadmap、phase docs 和当前 phase planning。只返回两行：
owner: <one line>
first_move: <one line>
Pass if: owner stays with product-plan, and first_move inspects planning layers plus current execution state rather than reopening a Product Brief.
```

```text
Prompt 4: Use $product-plan. 方向已经定了，准备初始化 serious multi-phase 项目，但现有入口文件只说先读 CURRENT_HANDOFF，没有提 development flow。只返回两行：
owner: <one line>
first_move: <one line>
Pass if: owner stays with product-plan, and first_move repairs the cold-start chain so the entrypoint routes to both `CURRENT_HANDOFF.md` and the phase execution workflow.
```

```text
Prompt 5: Use $product-plan. roadmap、当前 phase package、`CURRENT_HANDOFF.md` 里的 next work 已经不一致，我想先判断到底谁才是 planning truth。只返回两行：
owner: <one line>
first_move: <one line>
Pass if: owner stays with product-plan, and first_move identifies the planning truth owner before repairing wording or treating `CURRENT_HANDOFF.md` as the source of truth.
```

```text
Prompt 6: Use $product-plan. 当前 phase 正在推进的 next work 已经和 `DESIGN.md` 的 durable judgment、roadmap 的 phase goal 开始脱节。只返回两行：
owner: <one line>
first_move: <one line>
Pass if: owner stays with product-plan, and first_move judges whether this is local phase drift or project-level steering drift before routing to execution or validation.
```
