# product-validate

> 把一份看起来可执行的计划压测到下一个正确动作明确：`execute`、`execute with bounded repairs`、`replan`，或继续停在 `blocked by unresolved trunk question`。

**流程位置**：产品工程链的第三环 —— `模糊的产品意图 → product-explore → product-plan → 设计与领域验证（本技能）→ 实现`。上游是 product-plan：它负责持久规划上下文和文档架构，本技能不重建规划栈；product-explore 负责模糊产品方向。下游是实现：一旦 verdict 为 `execute` 或 `execute with bounded repairs`，执行就交给实现工作流。

## 什么时候用

- 已有真实计划进入执行就绪评审：阶段 package、PRD、技术设计、测试计划、roadmap 切片、design doc 或等价持久产物
- 计划已经看起来接近实现，但可能仍藏着会阻断执行的隐藏歧义，需要对着文档、代码和归属关系挑战
- 需要判断下一步到底是执行、带受限修复执行、重规划，还是仍被一个 trunk question 卡住
- 术语冲突已经变成执行阻断问题：语言不一致会改变 actor、scope、contract、acceptance、阶段归属或架构边界

**不适用**：
- 模糊探索、首次规划、规划栈创建、实施切片 —— 交给 product-explore 或 product-plan
- 编码、调试、验证、代码审查 —— 交给工程工作流
- 只是术语表或领域模型澄清，且语言漂移不阻断当前执行决策 —— 交给 `grill-with-docs`
- 从零创建或替换计划、直接改当前执行状态 handoff 产物、把推测性的验证分支悄悄变成已接受的执行状态

## 做什么

1. **Load the smallest useful context**：阶段级默认读当前执行状态 handoff、当前阶段 handoff，再读被挑战的计划产物；项目级先读被挑战的 roadmap 或 design doc 章节，只有需要核对矛盾时才读当前 handoff；只有在需要确认或证伪某个说法时才读 ADR、代码和测试。
2. **Find the first trunk question**：在给任何 verdict 之前先找出第一个 trunk question —— 选那个能压缩最多不确定性或暴露最危险隐藏假设的未解问题；优先反事实、场景、时序边界、权限边界、版本边界、归属边界、生命周期复用类问题，而不是描述性复述；若仓库真值、PRD、技术设计、验收、roadmap 或当前 handoff 已经互相矛盾，先明确指出矛盾再问更大的问题；仓库已能回答的问题就查证后进入下一个 trunk question。
3. **Ask the next highest-leverage question**：用真实挑战的口吻提问，写清为什么它重要、你推荐的答案、以及答案不同时需要改哪个产物；矛盾已可见时先陈述矛盾，不要把它埋进问题里。
4. **After each answer or new repo evidence**：新证据与当前解释冲突就先暴露冲突再继续同一条分支；检验 trunk question 是真的解决了还是只被口头安抚；仍然模糊时按「点名仍未解决的核心 → 给出基于仓库证据的当前推荐 → 问下一个能压缩同一问题的更尖锐问题」追问；不退回泛泛复述，也不在没点名未解核心前问新的通用问题；actor、contract、生命周期或状态归属语义没定住时，就在追问里直接点名这个未解核心。
5. **Route terminology by impact**：若只是术语漂移、没有执行影响，交给 `grill-with-docs`；若术语冲突改变 actor、scope、contract、acceptance、阶段归属或架构边界，就留在本技能，把语言不一致当作 trunk question 的一部分。
6. **Keep grilling**：一直压到主要矛盾、依赖、归属、生命周期和场景问题都解决或被明确 park。
7. **Write back to the owning artifact**：把决策写回它所属的 PRD、技术设计、测试计划、roadmap、design doc 或其他 source-of-truth 产物，不在多处重复同一套理由；若结果意味着真实计划变更，先交回规划，再让执行状态文档移动。
8. **Conclude with the default gate contract**：收尾给出 `trunk question`、`recommended answer`、`required doc repair` 和 `verdict` 四项。

## 产出

- 默认 gate contract：`trunk question`（最影响执行就绪的那一个未解或刚解决的问题）、`recommended answer`（当前仓库证据和本轮压测支持的最佳答案）、`required doc repair`（verdict 可信之前所需的最小归属产物改动）、`verdict`
- `verdict` 四选一及条件：
  - `execute`：trunk question 已解决，剩余问题不改变阶段意图、核心 actor 或 scope、正在实现的核心契约
  - `execute with bounded repairs`：只剩措辞、示例、验收覆盖、轻微文档同步等窄修复，且不改变阶段意图、核心 actor 或 scope、核心契约；truth owner、生命周期复用、激活时机、恢复、重放、版本化、验收契约或执行阻断性术语仍未解决时不得给这个结论，也不能把它当兜底
  - `replan`：计划必须重新定义 actor、scope、阶段归属、归属关系、架构契约或 roadmap 顺序，下一步是回到规划
  - `blocked by unresolved trunk question`：现有证据还不足以支撑 `execute` 或 `replan`，下一轮应继续攻同一个 trunk question 而不是扩大评审
- 写回结果：决策只落在拥有它的真值产物里，不创建平行真值
- 明确不做：不重建规划栈、不直接更新执行状态 handoff、不把推测性验证分支悄悄转成已接受执行状态

## 目录内容

| 文件 | 说明 |
|---|---|
| `SKILL.md` | 技能主体：执行就绪定位、边界、八步工作流、verdict contract、规则与 reference 加载指引 |
| `agents/openai.yaml` | 运行时接口元数据：展示名、短描述与默认提示词 |
| `references/validation-lenses.md` | 决定要挑战什么时加载 |
| `references/terminology-governance.md` | 语言精确性是风险一部分时加载 |
| `references/writeback-rules.md` | 需要选择把已解决结论记在哪里时加载 |
| `references/adr-format.md` | 某个决策可能值得写成 ADR 时加载 |
| `references/minimal-smoke-prompts.md` | 需要最省的最小在线证明 owner 和首步仍符合 execution-readiness gate 时加载 |
| `references/pressure-tests.md` | 在称本技能成熟之前加载 |
| `references/regression-tests.md` | 仅当首轮 smoke 已干净、剩余风险是多轮抗安抚稳定性时加载 |
