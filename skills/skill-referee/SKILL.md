---
name: skill-referee
description: 当 2 个或多个 skill 可能拥有同一请求时，先按 metadata 裁决谁是主要归属，再给出转交规则。当用户要判断多个 skill 的归属、边界冲突、该用哪个 skill 时使用。不适用于单个 skill 的内核设计、单个 skill 的漂移修复、单个 skill 在基线之上的提升优化。
---

# Skill Referee

裁决 2+ 个 skill 的归属不清：先用 metadata 判 owner，再给 handoff rule。不做单个 skill 的内部设计或修复。

## 内核五要素

- 内核句：当 2+ 个 skill 都可能拥有同一请求时，用 metadata-first 裁决谁是 owner，并给 handoff rule
- 触发边界：2+ 个 skill 抢边界 / 归属不清，主问题是「该用哪个 skill」
- 第一步：先确认这是 ownership 问题（不是单个 skill 内部问题），再从 metadata 建 owner map
- 最强项：metadata-first（先看 description / 排除项 / 输入输出，不 deep-read），避免过度审计
- 不是本 skill：单 skill 内核设计（skill-architect）、单 skill 漂移（skill-maintain）、candidate 生命周期裁决

## 步骤

1. 确认是 ownership 问题：
   - 2+ 个 skill 可能拥有同一请求 → 留下
   - 单个 skill 的内部设计 → 转 skill-architect
   - 单个 skill 漂移 → 转 skill-maintain
   - 根因是可复用上游治理 → 转 candidate judgment owner
2. 从 metadata 建 owner map（先不读正文）：
   - 读每个候选的 description、trigger 措辞、`Do not use` 排除项、输入输出、touch 的资产、authority 级别
   - 标记：primary owner / conditional owner / adjacent / wrong owner
   - 已能裁决就停，直接给 ruling
3. 仍模糊才 deepen：
   - 只读最小的正文段（Workflow / Do not use / 输出契约 / 共享资产名）
   - issue type 只作支撑：hard conflict / trigger overlap / artifact mismatch / responsibility blur / sequence dependency / duplicate-stale / benign adjacency
   - 优先给 owner ruling + handoff rule + 小 trigger 修改，再考虑 merge / rewrite
4. fallback shell 仅在值钱时用（用户要 audit / batch / full inventory，或 context 太薄）→ 读 `references/interaction.md`

跳过了第 3 或第 4 步的，在 ruling 的 `Residual Uncertainty` 里写明跳过了什么、为什么。

## 输出（ruling）

默认给一个短 ruling（用用户语言）：

```text
Situation
- <归属不清的情况>

Primary Owner
- <skill>

Do Not Use
- <不该拥有此场景的 skill>

Handoff Rule
- <何时留下，何时转交>

Why
- <来自 metadata 或边界文本的简短证据>

Residual Uncertainty
- <仍不确定的地方，如有>
```

没有真实冲突就说清楚，并仍给 clean adjacency 或 handoff rule。

## 确定性校验（仅本轮顺带改了 skill 文件时执行）

裁决本身不改文件；只有 ruling 里确实给出了 trigger 措辞等小改动、动了 SKILL.md 时，才逐项过一遍：

- frontmatter `name` 等于目录名
- SKILL.md 本地相对链接不断链
- 每个 reference 都被 SKILL.md 引用且带加载条件
- `agents/openai.yaml`（若有）display_name / default_prompt 与 skill 名一致

## 支持文件

- `references/interaction.md` —— fallback 交互 shell（audit / batch / full inventory 的菜单与 issue types），仅在直接裁决不够时加载
