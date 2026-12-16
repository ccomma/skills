# skill-referee

> 当 2 个或更多 skill 可能拥有同一请求时，先用 metadata 裁决谁是 primary owner，再给 handoff rule。

只做归属裁决，不做单个 skill 的内部设计或修复。

## 什么时候用

- 2 个或更多 skill 抢同一边界，主问题是「该用哪个 skill」
- 用户要判断多个 skill 的归属、边界冲突
- 边界已清，还需明确「什么时候留下、什么时候转交」
- 请求同时碰到多个技能的资产或职责，凭 description 就能看出重叠

**不适用**：
- 单个 skill 的内核或内部结构要重新设计 → `skill-architect`
- 单个 skill 漂移、需要修复 → `skill-maintain`
- 根因是可复用的上游治理问题 → 转 candidate judgment owner
- candidate 生命周期裁决本身 → 不在本技能范围

## 做什么

1. 确认是 ownership 问题：2+ 个 skill 可能拥有同一请求就留下；单个 skill 的内部设计转 `skill-architect`；单个 skill 漂移转 `skill-maintain`；根因可复用上游治理转 candidate judgment owner。
2. 从 metadata 建 owner map，先不读正文：读每个候选的 description、trigger 措辞、`Do not use` 排除项、输入输出、touch 的资产、authority 级别；标为 primary owner / conditional owner / adjacent / wrong owner。已能裁决就停，直接给 ruling。
3. 仍模糊才 deepen：只读最小的正文段（Workflow / Do not use / 输出契约 / 共享资产名）。issue type 只作支撑，可选 hard conflict / trigger overlap / artifact mismatch / responsibility blur / sequence dependency / duplicate-stale / benign adjacency。优先给 owner ruling + handoff rule + 小 trigger 修改，再考虑 merge / rewrite。
4. fallback shell 只在值钱时用：用户要 audit / batch / full inventory，或 context 太薄时，读 `references/interaction.md`。

跳过了第 3 或第 4 步的，在 ruling 的 `Residual Uncertainty` 里写明跳过了什么、为什么。

## 产出

- 一份短 ruling，用用户语言，固定字段：Situation、Primary Owner、Do Not Use、Handoff Rule、Why（来自 metadata 或边界文本的简短证据）、Residual Uncertainty
- 没有真实冲突也要说清楚，并仍给 clean adjacency 或 handoff rule
- 建议的 handoff rule 与小范围 trigger 措辞调整

## 目录内容

| 文件 | 说明 |
|---|---|
| `SKILL.md` | 技能定义：内核五要素、ownership 四步裁决、ruling 字段、确定性校验（仅顺带改了 skill 文件时执行） |
| `references/interaction.md` | fallback 交互 shell（audit / batch / full inventory 的菜单与 issue types），仅在直接裁决不够时加载 |
| `agents/openai.yaml` | 界面元数据：display_name、short_description、default_prompt |
