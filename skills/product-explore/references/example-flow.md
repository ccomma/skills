# Example Flow

Load this when you need a concrete end-to-end sample after the main workflow and references still leave the desired interaction shape unclear.

This example is illustrative. Keep the actual session in the user's working language and adapt labels accordingly.

A user says: "我想给餐厅做一个智能客服系统。"

## Step 1: Question Opportunity

Restate:

```text
你现在的原始想法是：给餐厅做一个智能客服系统。
我先不直接接受“智能客服系统”这个方案词，而是先判断这是不是一个值得继续的产品机会。
```

Ask hypothesis-driven questions:

```text
Q1. 现在最值得确认的是哪一个？
A. 餐厅是否真的持续为这类接待问题付出高成本
B. 顾客是否真的因为响应慢或信息错而流失
C. 现有人工/FAQ/点餐流程是否已经够好，没必要再加新产品
D. 这更多是技术冲动，而不是一个独立产品机会
```

```text
Q2. 如果这是一个真实机会，最痛的场景更接近哪一个？
A. 减少高峰期人工接待压力
B. 提高点餐/咨询响应速度
C. 降低点错、漏单、过敏误导等错误
D. 扩展到非营业时间也能接待客户
```

```text
Q3. 第一优先用户是谁？
A. 扫码点餐的堂食顾客
B. 打电话或发消息咨询的顾客
C. 餐厅前台/服务员
D. 连锁餐厅的运营管理者
```

## Step 2: Extract Core

Pick relevant lenses:

- First principles: customer service = understand need -> find answer or item -> complete transaction -> handle exception.
- Technology-neutral reframing: not "AI chatbot", but "let customers get correct answers and complete safe actions without waiting for staff".
- Core extraction question: if everything except one smallest capability were removed, what still has to exist for this product to be worth using?

Core candidates:

```text
候选核心 A: 帮顾客快速获得准确信息，减少等待和误导。
候选核心 B: 帮顾客安全完成点餐决策，尤其在过敏、忌口、修改订单时减少错误。
候选核心 C: 帮餐厅把高风险问题快速分流给人工，把低风险问题自动化。
```

## Step 3: Stress-Test Core

Challenge the core on value, differentiation, viability, and fragility:

```markdown
| 维度 | 问题 | 结论 |
| --- | --- | --- |
| Value | 用户为什么现在会在乎？ | 高峰期等待、错单和过敏风险都是真痛点，尤其在连锁和高峰场景更明显 |
| Differentiation | 为什么不是普通 FAQ？ | 如果只能回答静态问题，价值有限；真正差异来自“安全完成动作或高风险分流” |
| Viability | 什么前提必须成立？ | 菜单、政策、人工接管流程必须稳定；否则体验不可信 |
| Fragility | 哪个假设一旦错了会崩？ | 如果用户真正最在乎的是价格或配送速度，而不是咨询和点餐准确性，这个核心会失效 |
```

If the user accepts the recommendation, converge on a `Product Brief` in Chinese.

## Step 4: Converge Brief

Inline summary:

```text
当前判断：这是一个值得继续探索的机会，但仍有若干关键假设未验证。
推荐核心：先从“低风险问题自动回答 + 高风险问题快速分流”切入，而不是一上来做全自动点餐闭环。
```

Short `Product Brief` excerpt:

```text
Status: draft brief for downstream planning
Opportunity judgment: 值得继续推进，但先按“低风险自动化 + 高风险分流”切入
Evidence level: 初步成立；高峰接待压力与错误风险有明显 signal，但仍缺更强验证
Smallest strong core: 帮餐厅把高风险问题快速分流给人工，把低风险问题自动化
Validation tasks:
- 访谈 3-5 家目标餐厅，确认高峰期最痛的接待问题
- 验证过敏/修改订单这类高风险场景是否必须人工兜底
```

## Step 5: Handoff

Inline by default:

```text
产品简报已完成，可以交给下游文档/规划流程消费。
```

Save only if the project has a docs workflow or the user asks to persist it:

```text
已保存到 docs/discovery/PRODUCT_BRIEF.md，状态为“待下游消费”。
```

## Short Counterexample: Already Planning-Ready

If the user says:

```text
方向已经定了，帮我整理成 PRD 和 technical design。
```

Do not reopen broad exploration. Hand off fast:

```text
这已经不是“先追回问题定义”的场景了，方向已经足够稳定，更适合进入下游文档/规划流程。
如果你愿意，我下一步会按规划类工作来整理 PRD、technical design 和后续交接材料。
```

## Short Counterexample: Generic Ideation Or Naming

If the user says:

```text
帮我脑暴几个产品名字，或者随便想几个有意思的方向。
```

Do not pretend this is `product-explore`:

```text
这还不是一个明确的产品机会重构场景，更像泛 ideation / naming。
我不会把它硬接成 Product Brief 流程；应该先做更宽松的创意发散，或者先明确你想解决的具体产品问题。
```

## Short Counterexample: Existing Plan Under Challenge

If the user says:

```text
拿现有方案和 docs/code 对照拷打，看看哪里还站不住。
```

Do not rebuild the brief. Hand off to validation:

```text
这已经不是前置探索，而是拿既有方案去对照 docs/code 做压力测试。
我不会重开 Product Brief，而是应该进入下游的设计/领域校验流程，先找最危险的矛盾和边界问题。
```

## Short Lean Path: Overspecified Or Impatient

If the user says:

```text
别问太多，按这个方向快速给我一个 Product Brief，缺口你先标假设。
```

Use the lean path instead of reopening full divergence:

```text
我会走精简路径：先用一句话重述你当前的真实问题定义，再直接给出一个 lean Product Brief。
无法确认的用户、边界和成功信号我会明确标成 assumption 或 validation question，而不是假装它们已经成立。
```

## Short Evidence-Thin Opportunity Case

If the user says:

```text
最近很多人都在讨论 X，这是不是值得做的产品机会？
```

Do not jump from public buzz to a market verdict:

```text
我会先把“很多人在讨论”标成 public signal，而不是已验证的市场事实。
当前只能给初步机会判断：它值得继续看，但还不够证明这就是一个可成立的产品机会。
下一步我会给出最小验证任务，例如：确认真实用户是谁、他们当前怎么替代、以及什么结果会让我继续或放弃。
```

## Short Stronger-Evidence-Required Case

If the user says:

```text
我们现在客户会不会真的愿意为这个功能付费并迁移？
```

Do not pretend public discussion or generic product intuition can answer it:

```text
这不是公开弱信号能回答的问题，我不会把公开讨论、评论热度或泛经验判断直接当成付费意愿结论。
当前只能给初步判断：这个方向也许值得继续，但“客户是否真会付费并迁移”还没有被证明。
下一步的最小 validation task 是：访谈 3-5 个目标客户，记录他们当前替代方案、迁移成本、可接受的付费阈值，以及什么结果会让我继续或放弃这个机会。
```
