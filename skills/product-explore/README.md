# product-explore

> 把模糊、机会不明或过早被方案化的产品意图，变成一份下游规划真正能用的、以问题为形状的 `Product Brief`。

**流程位置**：产品工程链的第一环 —— `模糊的产品意图 → 产品探索（本技能）→ 产品上下文文档与规划 → 设计与领域验证 → 实现`。上游没有前置技能。按 SKILL.md 的第 10 条要求，下一步只按能力类别称呼，不假定具体是哪一个下游技能；它只停在 `Product Brief`，不越界产出 PRD、roadmap、技术设计或实施任务。

## 什么时候用

- 有产品、功能、工作流或服务方向，但仍不清楚这是不是当下值得追的机会
- 过早命名了方案（如「AI 助手」「推荐系统」「dashboard」「自动化」），需要抽出底下最小但强的内核
- 需要在开始规划前先澄清真实问题、用户、价值、边界和成功信号
- 想在写 PRD、roadmap、技术设计或实施计划之前，先对价值、差异化、可行性、脆弱点做第一轮挑战

**不适用**：
- 方向已清晰到可以直接写成 PRD、roadmap、技术设计或实施计划 —— 交给产品上下文文档与规划环节
- 已有确定的 PRD、详细规格或清晰执行计划，只想记录或执行 —— 交给规划或执行流程
- 要用领域文档、代码、ADR 或术语表挑战已有设计或计划 —— 交给 product-validate
- 代码审查、重构、调试、API 设计、架构建议、实现 —— 交给工程工作流
- 通用创意、写作、命名或职业/产品建议，没有具体产品或功能机会
- 需要更深、更不留情面的挑战工作流，而不是第一轮产品探索判断

## 做什么

1. **Question Opportunity**：用用户的语言复述原始意图；判断主要不确定性是「到底有没有机会」还是「机会在但内核不清」；只问最少的高杠杆问题（谁有这个问题、痛点或进展是什么、今天有什么替代或绕行方案、哪些是 fact / signal / assumption / unknown）。证据不足时先给初步机会判断，把缺口标成 `signal`、`assumption` 或 `validation task`，并在同一轮点名下一个验证任务，而不是滑向市场结论或长盘问。普通模糊控制在 3-5 轮，高风险赌注 5-7 轮；用户接受某个框架、要求跳步或追问收益递减时提前停。用户答不上来，就给一个默认假设并明确标记为待验证的 assumption。
2. **Extract Core**：剥掉方案、技术和包装语言，直到能把想法说成用户问题或进展陈述；用 `references/lenses.md` 的默认 lens stack 找最小但强的内核 —— 什么必须成立产品才存在、什么会让它塌缩成一个功能、一层壳或空泛愿望；内核开始显现后才用受约束的发散来打磨它，而不是变成通用头脑风暴；只有机会看起来值得追、且默认 lens 仍留下主要产品风险时，才加载 `references/discovery-methods.md`。
3. **Stress-Test Core**：在四个固定维度挑战内核：`value`（现在为什么有人在意）、`differentiation`（为什么不是更弱的替代品或复制品）、`viability`（为什么现实中能撑住，涉及变现时才算变现）、`fragility`（哪个假设一旦不成立内核就崩）。用用户的语言讲取舍，比较确实有用时才用紧凑表格；用户说「你决定」就给出推荐并解释取舍，同时标注未解决的 assumption 和 validation task；不发明证据。
4. **Converge Brief**：先按 `references/product-brief-format.md` 起草 `Product Brief`，用用户的工作语言写成紧凑的下游交接产物，而不是伪 PRD。内容必须覆盖当前机会判断、最小但强的内核、第一轮价值与差异化结论、仍然重要的未解假设和待办验证任务。
5. **Handoff And Persistence**：总结决定了什么、故意推迟了什么；除非用户明确要求继续，就在 `Product Brief` 处停下；默认内联呈现。只有用户要求保存、项目已有 discovery 或 docs 工作流、或下游文档/规划工作流即将消费它时才落盘；写进仓库前先尊重本地产物归属规则，没有既定 discovery 位置就问用户存在哪里，不要自己发明；符合现有 docs 布局时优先 `docs/discovery/PRODUCT_BRIEF.md`，并标注为等待下游消费，把它当作重规划输入而非当前执行状态。

## 产出

- `Product Brief`：默认在对话中内联给出，是唯一持久产出
- 需要落盘时：`docs/discovery/PRODUCT_BRIEF.md`（仅当符合现有 docs 布局），状态标注为等待下游消费
- 证据标签贯穿全程：`fact`、`signal`、`assumption`、`unknown`、`validation task`，其中公开信号不等于已验证的市场真值
- 明确不产出：PRD、阶段计划、技术设计、实施任务、roadmap、代码、设计验证报告

## 目录内容

| 文件 | 说明 |
|---|---|
| `SKILL.md` | 技能主体：定位、产物契约、触发边界、相邻工作流路由、五步工作流、证据纪律、交互节奏与规则 |
| `agents/openai.yaml` | 运行时接口元数据：展示名、短描述与默认提示词 |
| `references/lenses.md` | Step 2 选择发散与核心抽取 lens 时的默认 lens stack |
| `references/external-evidence.md` | Step 1 机会判断依赖时效性公开信号，或需要给出明确验证任务时加载 |
| `references/discovery-methods.md` | 仅当 Step 1 加默认 lens 仍无法解决主要产品风险时加载 |
| `references/product-brief-format.md` | Step 4 起草 `Product Brief` 前加载 |
| `references/example-flow.md` | 需要具体端到端样例时加载 |
| `references/minimal-smoke-prompts.md` | 需要最小在线证明首次响应路由或首步行为时加载 |
