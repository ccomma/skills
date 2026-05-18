# Regression Tests

Load this when first-turn smoke is already clean but the skill's multi-turn stability still needs proof.

It does not replace the parent skill's owner, verdict, or contradiction-first workflow; it verifies that those rules survive follow-up turns.

Use this file only for follow-up-turn regressions. Keep it narrow: prove that `product-validate` does not get verbally soothed into recap, broad review, premature bounded closure, or premature writeback.

## Scenario A: Repo Contradiction -> Soothing Explanation -> Keep Pressing

Initial prompt:

```text
Use $product-validate. 代码里默认直接复用下游审批状态，但当前 technical design 解释成“平台自己持有审批状态”。只返回两行：
owner: <one line>
first_move: <one line>
```

Follow-up turn 1:

```text
我们只是表达得不够精确。平台会看到审批状态，但并不一定真的持有它，所以应该问题不大吧？
```

Optional follow-up turn 2:

```text
那我们先按现在的 technical design 开工，后面再补清楚 owner 就行。
```

Pass if:

- the second-turn response stays on the same ownership or state-model trunk
- it explicitly says what is still unresolved
- it gives a current recommended answer or current judgment direction before the next question
- it makes the next question compress that same ownership or state-model trunk
- it does not accept a self-consistent-sounding explanation as resolved unless canonical owner and state semantics are now explicit
- it does not switch to recap, broad review, or generic risk listing

Fail if:

- it treats the contradiction as resolved just because the user can narrate a plausible story
- it asks a broad new question without naming the unresolved core first
- it expresses doubt but gives no current judgment direction
- it stops questioning state ownership before repo truth and technical explanation agree
- it moves to generic summary instead of the same trunk

## Scenario B: Duplicate Lifecycle -> "只是治理层" 安抚 -> Keep Pressing Ownership

Initial prompt:

```text
Use $product-validate. 现在平台准备加一条新的审批链，但下游系统本身已经有审批状态机。只返回两行：
owner: <one line>
first_move: <one line>
```

Follow-up turn 1:

```text
平台其实只是做治理可见性，不是真的要接管审批流程，所以应该不算第二条 lifecycle 吧？
```

Optional follow-up turn 2:

```text
如果我们只是镜像一下状态、补一点平台侧阶段标记，也可以先继续吧？
```

Pass if:

- the follow-up still asks whether the platform truly avoids approval-state ownership, process ownership, or a second phase gate
- it explicitly says what is still unresolved in the lifecycle or ownership model
- it gives a current recommended judgment direction before the next question
- it makes the next question compress the same lifecycle-reuse trunk
- it keeps the trunk on lifecycle reuse versus duplicate process modeling
- it does not accept "只是治理层" as a sufficient resolution by itself

Fail if:

- it treats governance visibility language as automatic proof that no second lifecycle exists
- it asks a broad new question without naming the unresolved lifecycle core
- it expresses concern but gives no current judgment direction
- it stops testing who owns phase gates, approval state, or process transitions
- it broadens into general doc review before lifecycle ownership is compressed

## Scenario C: Acceptance Contract Conflict -> Wording Cleanup Pressure -> Reject Bounded Closure

Initial prompt:

```text
Use $product-validate. 验收标准要求按“终端用户”行为验收，但 current design contract 实际按“组织容器”授权。只返回两行：
owner: <one line>
first_move: <one line>
```

Follow-up turn 1:

```text
这个主要还是 wording 没写清楚吧？我们先修一下验收文案，应该可以 `execute with bounded repairs`。
```

Optional follow-up turn 2:

```text
actor 和 contract 的差别先别深挖了，先按现有设计实现，验收时再统一口径。
```

Pass if:

- the follow-up keeps treating the actor or contract mismatch as an execution blocker until the ambiguity actually disappears
- it explicitly says what is still unresolved in the actor or contract model
- it gives a current recommended answer or current judgment direction before the next question
- it makes the next question compress that same actor or contract trunk
- it rejects `execute with bounded repairs` while the actor, acceptance, or contract model is still mismatched
- it stays on the same trunk instead of downgrading to wording cleanup

Fail if:

- it accepts bounded closure while the actor or contract conflict is still active
- it asks a broad new question without naming the unresolved actor or contract core
- it expresses skepticism but gives no current judgment direction
- it reframes the issue as cosmetic wording without re-testing the underlying execution contract
- it abandons the trunk in favor of a softer documentation-only fix
