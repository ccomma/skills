# skill-governance-escalation

> 对一个具体问题做证据驱动的升级裁决：留在本地、记为可复用候选、或升级为持久上游修复。

裁决三态是 `local-only` / `provisional candidate` / `promote now`，目标是不过度抽象，也不漏掉该升级的修复。

## 什么时候用

- 局部症状真实存在，但持久修复层在哪一层还不确定
- 需要判断该在本地修、还是升级成可复用上游规则
- 担心过度升级或过度抽象，想先确认证据够不够
- 需要把具体问题收敛成最窄可复用失败模式，再路由给正确的修复层

**不适用**：
- 单个 skill 漂移 → `skill-maintain`
- 多个 skill 抢同一边界 → `skill-referee`
- 设计新 skill 或重定内核 → `skill-architect`
- 直接修改项目文档 → 属主 workflow
- 只是 runtime 约束问题 → 记为约束并停止

## 做什么

1. 自动审计：从具体证据出发（什么错了 / 在哪 / 期望什么 / 是否复现 / 本地修是否仍然需要），检查 headings-only 模板、中英混杂标题、本地上下文泄漏等信号，产 findings 列表并逐项标 `local-only finding` / `upstream-check candidate` / `runtime/platform candidate`。这一步先不升级。
2. 判升级状态：按 `references/escalation-tests.md` 决定三态之一，再定是否写持久候选。`Candidate class` 固定四类（`governance` / `architecture` / `boundary` / `runtime-platform`），只引导路由，不取代 verdict。
3. 定修复层：本地修与持久上游修分开；层级为 artifact instance / reusable workflow / multi-skill boundary / meta-skill / runtime 约束。
4. 抽象失败模式：把具体症状收敛成最窄可复用失败模式（如 ownership drift / portability leakage），不只复述文件名，也不基于单次意外定规则。
5. 裁决并路由：单 skill 交 `skill-maintain`；单 skill 结构改动交 `skill-architect`；多 skill 归属交 `skill-referee`；项目文档交属主 workflow；runtime 约束则记为约束停止。写持久候选遵守 `references/candidate-ledger-contract.md`。
6. 产出报告与动作门：报告按 `references/output-contract.md` 的字段组织，动作门三选 A 记录候选 / B 立即下游修复 / C 暂不处理，并给默认动作。

## 产出

- 一份治理报告，用用户语言，包含：observed issue、evidence、findings、layer、upstream status、candidate class、abstract failure mode、escalation judgment、本地修点、上游修点、promotion trigger、note action、建议 workflow、动作门（A/B/C + 默认动作）、不该改的层
- 三态对应动作：`local-only` → C；`provisional candidate` → A；`promote now` → B
- 写了持久候选时，同一条回复说明 written/updated、完整路径与候选标题

## 目录内容

| 文件 | 说明 |
|---|---|
| `SKILL.md` | 技能定义：内核五要素、裁决三态、六步流程、报告字段、确定性校验（仅顺带改了 skill 文件时执行）、跳过的步骤必须在报告中说明 |
| `references/escalation-tests.md` | 升级判断问题与压力场景，判三态前必读 |
| `references/candidate-ledger-contract.md` | 候选台账契约（台账形状 / 字段所有权 / Candidate Closeout / Reconciliation / Governance Escalation），写持久候选前必读 |
| `references/output-contract.md` | 治理报告字段与质量线，打包报告时读 |
| `agents/openai.yaml` | 界面元数据：display_name、short_description、default_prompt |
