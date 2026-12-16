# product-plan

> 把已经可以规划的产品方向变成以当前或下一阶段 package 为中心的持久规划栈，并在规划层开始漂移时修复 source-of-truth 一致性。

**流程位置**：产品工程链的第二环 —— `模糊的产品意图 → product-explore → 产品文档与规划（本技能）→ 设计与领域验证（product-validate）→ 实现`。上游输入可以是 product-explore 产出的 `Product Brief`、已接受的产品方向，或需要重规划的既有项目；`Product Brief` 只是重规划输入，不会直接变成当前执行状态。规划真值足够一致后，把「已成形计划是否执行就绪」的问题交给 product-validate，否则直接交给实现流程。

## 什么时候用

- 要把 planning-ready 的产品方向变成持久规划产物，用于严肃的多阶段产品或类似产品工程
- 要创建或修复当前/下一阶段 package 周边的规划层，包括 `DESIGN.md`、roadmap、handoff、PRD、技术设计、测试计划、实施计划和验收证据
- 要对齐持久规划产物与当前执行状态之间的 source-of-truth 归属
- 要诊断或修复 `DESIGN.md`、roadmap、当前/下一阶段 package 与 `CURRENT_HANDOFF.md` 之间的规划漂移
- 要在授权修复规划层之前，先诊断文档职责、加载流程或归属漂移

**不适用**：
- 方向还模糊、需要一份 `Product Brief` —— 交给 product-explore
- 已有计划需要在执行前对着文档或代码接受挑战 —— 交给 product-validate
- 代码执行、重构、调试、验证、代码审查、功能头脑风暴、直接 grilling 计划或实施计划 —— 交给对应工程或验证工作流
- 原型或一次性任务 —— SKILL.md 明确要求保持轻量，一份 README 加简短 handoff 就够

## 做什么

1. **Classify**：确认这是产品上下文工作，若是代码执行、重构、调试、验证或审查就转交。然后分类五件事：项目规模与预期寿命（文档重量不能超过项目重量）、本次是 `cold start` / `midstream replan` / `review mode` / `planning coherence drift` 中的哪种、当前执行状态在哪里且是否与当前或下一阶段 package 对齐、现有文档系统是低质量还是混合还是已高质量、是否需要显式的语言策略。同时判断走低成本路径还是触发高成本预警 —— 只在明确要求全项目审计、需要跨 `DESIGN.md`/roadmap/`CURRENT_HANDOFF.md`/阶段 package 的一致性核对、需要扫描多阶段或历史文档、或最小真值链已暴露无法判定的矛盾这类强信号下预警，并先推荐低成本路径。多个规划产物互相矛盾时，先做 owner 级判断：哪个是持久规划真值、哪个只是当前执行状态、是局部阶段文档漂移还是项目级转向漂移。
2. **Inspect Minimal Context**：先读 `CURRENT_HANDOFF.md`，不默认加载全部历史文档；没有 handoff 就尽早建一个，让项目有未来入口。低成本模式默认只读运行时入口、`CURRENT_HANDOFF.md`、当前阶段 handoff、`DEVELOPMENT_FLOW.md` 和当前问题所需的最小归属层（阶段规划问题读对应 PRD/技术设计/测试计划，阶段排序问题读 roadmap，持久产品边界问题读 `DESIGN.md`），必要时可加一个相邻归属文档、一次窄目录盘点或 `git status`。确认阶段 package 边界：上游规划输入是什么、当前执行状态归谁、阶段 package 是否已存在。若判断需要更大范围，停下来说明低成本路径为何不够、token 会明显增加，再问是否升级。动任何文件前先产出可见清单：列出顶层 docs 和 `docs/` 子目录、映射每个产物到文档层、找出缺失层与质量姿态。存在 `docs/discovery/` 时消费其中的临时发现产物，抽取方向、关键设计决策、边界和 parked ideas 写进 roadmap 与阶段规划，然后把状态行标为 consumed 并注明日期或删除文件。
3. **Repair Or Create Layers**：把内容移到拥有它的层，优先整体重写而不是零散追加；有意识地选择修复深度 `light`（修归属、加载或治理漂移）/ `medium`（重写一两层结构错的）/ `heavy`（仅在现有体系低质、自相矛盾或基本缺失时重塑全栈），不为了文本统一去重写已经很好的文档。常规路径按顺序创建或修复：`DESIGN.md` → roadmap → 运行时入口 → `docs/README.md` → `docs/process/DEVELOPMENT_FLOW.md` → `docs/context/CURRENT_HANDOFF.md` → 当前阶段 `HANDOFF.md` → 阶段 PRD → 阶段技术设计 → 阶段测试计划 → `IMPLEMENTATION_PLAN.md` → `docs/templates/`。PRD、技术设计、测试计划存在之前不创建 `IMPLEMENTATION_PLAN.md`；`IMPLEMENTATION_PLAN.md` 是执行切片文档，不是第二份技术设计。难逆转的技术栈选择写成 ADR，阶段内架构与实现取舍留在阶段技术设计里。
4. **Preserve Evidence**：阶段收尾时合并到 main 并同时推送 main 和阶段分支（阶段分支是证据链的一部分，除非用户明确选择不推）；更新 `docs/context/CURRENT_HANDOFF.md` 供下一次会话使用；更新当前阶段 `ACCEPTANCE.md`，记录命令、结果、最终产物、提交和风险；增量更新 `README.md`，项目完成时整体重写为权威入口。历史阶段若早于这套结构，就用提交、测试和已知产物补一个紧凑的阶段 package。
5. **Hand Off To Validation Or Execution**：上下文架构干净后，判断计划是否该在执行前接受挑战。术语仍模糊、归属文档互相矛盾、当前阶段边界不确定、技术设计需要压测、或代码可能与文档相悖时，先交给设计验证工作流（不清空或改动执行状态文档）；规划真值本身仍不稳定（`DESIGN.md`、roadmap、阶段划分或 `CURRENT_HANDOFF.md` 不一致，或还要判断工作属于当前阶段、未来阶段还是新阶段）时留在本技能。只有规划真值已经足够一致、剩下的问题是已成形 package、PRD、技术设计或 roadmap 切片是否执行就绪时，才交给 product-validate。

## 产出

- 核心归属对象，当前或下一阶段 package：`HANDOFF.md`、`IMPLEMENTATION_PLAN.md`、`ACCEPTANCE.md`
- 规划真值层：`DESIGN.md`（持久产品判断）、roadmap（阶段顺序、目标、出口、前置条件）、`docs/context/CURRENT_HANDOFF.md`（当前执行状态）、阶段 PRD / 技术设计 / 测试计划
- 支撑层：`docs/README.md`、`docs/process/DEVELOPMENT_FLOW.md`、`docs/templates/`、运行时入口文件（如 `AGENTS.md`、`CLAUDE.md`）
- 明确不做：不替代产品探索、计划验证、实施计划以外的编码、调试、验证或审查

## 目录内容

| 文件 | 说明 |
|---|---|
| `SKILL.md` | 技能主体：定位、消费守卫、产物契约、四类规划模式、加载顺序、文档归属表、五步工作流、质量检查 |
| `agents/openai.yaml` | 运行时接口元数据：展示名、短描述与默认提示词 |
| `references/layered-docs.md` | 需要详细结构、命名和阶段收尾形态，或模板与命名示例时加载 |
| `references/entrypoint-family.md` | 存在多个运行时入口文件或入口职责模糊时加载 |
| `references/auxiliary-docs-policy.md` | 仓库在核心规划栈之外有辅助目录或文件时加载 |
| `references/docs-namespace-readme.md` | 创建或修复 `docs/README.md` 时加载 |
| `references/development-flow-format.md` | 创建或修复 `docs/process/DEVELOPMENT_FLOW.md` 时加载 |
| `references/readme-format.md` | 创建或修复 `README.md` 时加载 |
| `references/design-format.md` | 创建或修复 `DESIGN.md` 时加载 |
| `references/design-growth-policy.md` | 触碰 `DESIGN.md` 时与 design-format 配合，限定只有持久产品判断进入 |
| `references/roadmap-format.md` | 创建或修复 roadmap 时加载 |
| `references/prd-format.md` | 创建或修复阶段 PRD 时加载 |
| `references/technical-design-format.md` | 创建或修复阶段技术设计时加载 |
| `references/test-plan-format.md` | 创建或修复阶段测试计划时加载 |
| `references/implementation-plan-format.md` | 创建或修复阶段 `IMPLEMENTATION_PLAN.md` 时加载 |
| `references/handoff-format.md` | 创建或修复 handoff 产物时加载 |
| `references/acceptance-format.md` | 创建或修复验收产物时加载 |
| `references/language-strategy.md` | 内部工作文档、公开入口、模板或可见标签可能需要不同语言处理时加载 |
| `references/consistency-constraints.md` | 跨项目结构漂移是主要关注点时加载 |
| `references/quality-bars.md` | 文档质量、深度或跨项目一致性是主要关注点时加载 |
| `references/project-sizing.md` | 决定默认文档重量前加载 |
| `references/existing-quality-assessment.md` | 决定大范围重写还是局部修复前加载 |
| `references/template-lifecycle.md` | 创建或刷新项目模板时加载 |
| `references/review-mode.md` | review mode 下让评审输出聚焦职责、归属漂移和最小纠正动作 |
| `references/minimal-smoke-prompts.md` | 需要最省的最小在线证明首次响应路由或首步仍符合阶段 package 边界时加载 |
| `references/pressure-tests.md` | 路由和首步已清楚，但风险在 midstream replan、阶段边界、已完成阶段处理或规划真值与 `CURRENT_HANDOFF.md` 关系时加载 |
