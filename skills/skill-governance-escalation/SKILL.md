---
name: skill-governance-escalation
description: 对一个具体问题做证据驱动的升级裁决——留在本地、记为可复用候选、或升级为持久上游修复。当局部症状真实、但持久修复层仍不确定，需要判断该在哪一层修时使用。不适用于单个 skill 的漂移修复、多个 skill 的边界冲突、设计新 skill。
---

# Skill Governance Escalation

把一个具体问题压缩成一个明确的升级裁决，并路由到正确的修复层，不过度抽象。裁决三态：`local-only` / `provisional candidate` / `promote now`。

## 内核五要素

- 内核句：把具体问题压缩成一个升级裁决，并路由到正确修复层
- 触发边界：局部问题真实，但持久修复层不确定
- 第一步：先 auto-audit 当前证据，产 findings，再裁决
- 最强项：防止不必要升级，同时推动必要上游修复
- 不是本 skill：单 skill 漂移（skill-maintain）、多 skill 边界（skill-referee）、设计新 skill（skill-architect）、直接修项目文档（属主 workflow）

## 裁决三态

- `local-only` —— 只本地修，不写持久候选
- `provisional candidate` —— 记为可复用候选，暂不强制升级
- `promote now` —— 证据已够，立即升级上游修复

`Candidate class`（固定四类，仅引导路由，不取代 verdict）：`governance` / `architecture` / `boundary` / `runtime-platform`。

## 步骤

1. 自动审计：从具体证据出发（什么错了 / 在哪 / 期望什么 / 是否复现 / 本地修是否仍需）。审计信号：headings-only 模板、中英混杂标题、本地上下文泄漏。产 findings 列表，每项标 `local-only finding` / `upstream-check candidate` / `runtime/platform candidate`。先别升级。
2. 判升级状态：按 `references/escalation-tests.md` 决定三态之一，再定是否写持久候选。
3. 定修复层：本地修 vs 持久上游修分开；层级 = artifact instance / reusable workflow / multi-skill boundary / meta-skill / runtime 约束。
4. 抽象失败模式：把具体症状收敛成最窄可复用失败模式（如 ownership drift / portability leakage），避免只复述文件名或基于单次意外定规则。
5. 裁决 + 路由：
   - 单 skill → skill-maintain；单 skill 结构改动 → skill-architect；多 skill 归属 → skill-referee；项目文档 → 属主 workflow；runtime 约束 → 记约束停止
   - 持久候选写入遵循 `references/candidate-ledger-contract.md`
6. 产出报告 + 动作门：报告含 findings / 层级 / 状态 / 候选类 / 抽象模式 / 本地修点 / 上游修点 / 建议 workflow / 动作门三选（A 记录候选 / B 立即下游修复 / C 暂不处理）。

## 输出（治理报告）

用用户语言，报告必须含：observed issue / evidence / findings / layer / upstream status / candidate class / abstract failure mode / escalation judgment / 本地修点 / 上游修点 / promotion trigger / note action / 建议 workflow / 动作门（A/B/C + 默认动作）/ 不该改的层。

三态动作语义：`local-only` → C；`provisional candidate` → A；`promote now` → B。

未按步骤执行的（如没读 `escalation-tests.md` 就判三态、该写持久候选而没写），在报告里写明跳过了什么、为什么；不写等于没有执行。

写持久候选后，同一条回复要说明 written/updated + 完整路径 + 候选标题。

## 确定性校验（仅本轮顺带改了 skill 文件时执行）

裁决本身不改文件；只有顺带按第 5 步对某个 skill 做了路由内的小修、动了 SKILL.md 时，才逐项过一遍：

- frontmatter `name` 等于目录名
- SKILL.md 本地相对链接不断链
- 每个 reference 都被 SKILL.md 引用且带加载条件
- `agents/openai.yaml`（若有）display_name / default_prompt 与 skill 名一致

## 支持文件

- `references/candidate-ledger-contract.md` —— 候选台账契约（台账形状 / 字段所有权 / Candidate Closeout / Reconciliation / Governance Escalation），写持久候选前必读
- `references/escalation-tests.md` —— 升级判断与压力场景，判三态前必读
- `references/output-contract.md` —— 治理报告字段与质量线，打包报告时读
