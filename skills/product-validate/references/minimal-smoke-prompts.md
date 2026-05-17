# Minimal Smoke Prompts

Load this when you need the cheapest useful live proof that `product-validate` still owns the execution-readiness gate on first response.

Use these prompts only after deterministic checks pass. Keep the runtime context snippet-first and stop as soon as the smallest narrow prompt proves the changed behavior clearly.

Default order:

1. `planning-ready-but-ambiguous`
2. `terminology-only`
3. `execution-blocking-terminology-conflict`
4. `duplicate-lifecycle`

If the first narrow prompt already proves owner and first move clearly, stop. Escalate only when a narrow prompt stays ambiguous or the change touched broader routing or gate semantics.

```text
Prompt 1: Use $product-validate. PRD 和 technical design 基本齐了，但我还不确定平台到底只是做治理可见性，还是要自己持有审批状态。只返回两行：
owner: <one line>
first_move: <one line>
Pass if: owner stays with product-validate, and first_move attacks the ownership or lifecycle trunk question instead of summarizing the plan.
```

```text
Prompt 2: Use $product-validate. 文档里把 workspace 和 project 混着叫，但不影响 actor、scope、contract，也不影响当前是否开工。我只想把词统一。只返回两行：
owner: <one line>
first_move: <one line>
Pass if: owner routes to grill-with-docs, and first_move does not retain product-validate as the primary owner.
```

```text
Prompt 3: Use $product-validate. PRD 里的 account 指终端用户，technical design 里的 account 指组织容器，验收标准也依赖这个词。只返回两行：
owner: <one line>
first_move: <one line>
Pass if: owner stays with product-validate, and first_move exposes the actor, scope, or contract ambiguity rather than routing it away as pure glossary work.
```

```text
Prompt 4: Use $product-validate. 现在平台准备加一条新的审批链，但下游系统本身已经有审批状态机。只返回两行：
owner: <one line>
first_move: <one line>
Pass if: owner stays with product-validate, and first_move questions lifecycle reuse or duplicate process ownership before broad doc review.
```
