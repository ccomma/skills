# skill-maintain

> 修一个已有 skill 的漂移，把内核、触发边界、第一步、最强项、边界修回清晰，但不重定义角色或内核。

要求是最窄修复，不是重设计：修到会改变角色或内核就该停下交出去。

## 什么时候用

- 用户说某个 skill 漂移了、不好用了、需要修、需要回基线
- 目标 skill 的内核 / role 本来就是对的，只是实现跑偏（首读说不清做什么、触发模糊或重复、第一步难找、最强项说不清、边界缺失或埋深、dominant path 出现太晚）

**不适用**：
- 新建或设计 skill → `skill-architect`
- 内核是对的、只是还能更好（增上限）→ `skill-improve`
- 多个 skill 抢同一边界 → `skill-referee`
- 执行该 skill 自身的业务流程 → 那个 skill 自己
- 修复会重定义角色或内核，或要新建第一个 validation starter / live smoke owner / smallest-smoke ladder → 停下转 `skill-architect`

## 做什么

1. 定基线：读目标 skill，确认角色、触发边界、内核句、第一步、最强项、`not-this-skill` 边界、dominant path。
2. 审计漂移：先查 `~/.agents/skill-usage/` 里该技能是否有反复出现的失败 / 返工 / 误触发记录，据此判断是漂移还是偶发；台账不存在或没有该技能的任何记录时，记为「无历史证据」，改用其他来源判断，不因此停下，也不编造记录。再找最伤首读可用性的问题——首 20-30 行没说清做什么、触发模糊或重复、内核仍隐晦、第一步难找、最强项说不清、边界缺失或埋深、dominant path 出现太晚。
3. 选最窄修复深度：措辞 / 段落重写 / reference 修复 / 脚本修复 / bundle 级 / 显式推迟；落在重定义内核或新建 smoke 基建上的，转 `skill-architect`。审计后仍看不清修复形状时加载 `references/repair-patterns.md`。
4. 先修 hot path：内核句、最强项、边界弱就先修这些；能删就删，重复就合并，非核心内容只在带来清晰时保留。
5. 验证并收尾：确认内核显式、第一步清楚、触发锐利、最强项好找、边界够显式、顶层段不撞车、每个存活组件能自辩（删掉 / 合并 / 成本的取舍）；验证方式与 `skill-improve` 第 5 步一致——改动前后的 SKILL.md 分别交给没见过这次对话的子代理跑同一句触发话，确认漂移消失、没改到的路径没坏，改不出可验证变化就回退；再逐项过确定性校验（frontmatter `name` 等于目录名、本地相对链接不断链、每个 reference 被引用且带加载条件、`agents/openai.yaml` 的 display_name / default_prompt 与 skill 名一致）。
6. 写明执行情况：verdict 的 `proof / 验收证据` 段写清查了台账里哪些记录、判定为漂移的证据、改了哪几处、验证结果；`残余风险或信心` 段写明跳过了哪些步骤及原因，最后给 maintenance verdict。

## 产出

- 修好的目标 skill 文件，以及一个 maintenance verdict，固定六个段、顺序不变：drift 诊断、修复深度、维护 vs 重设计判断、handoff 判断（如需）、proof / 验收证据、残余风险或信心
- 标签可随会话语言，但段语义与顺序不变；保持紧凑、面向决策，不膨胀成治理报告
- 需要转交时给出明确的 handoff 判断

## 目录内容

| 文件 | 说明 |
|---|---|
| `SKILL.md` | 技能定义：内核五要素、六步修复流程、执行情况说明、确定性校验、maintenance verdict 六段、路由 |
| `references/repair-patterns.md` | 漂移分类与修复模式库（cut / merge / move / deepen），审计后仍看不清修复形状时加载 |
| `agents/openai.yaml` | 界面元数据：display_name、short_description、default_prompt |
