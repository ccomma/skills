---
name: skill-maintain
description: 修一个已有 skill 的漂移，把内核、触发边界、第一步、最强项、边界修回清晰，但不重定义角色或内核。当某个 skill 做错了、偏离了本该有的基线，需要修回时使用。不适用于新建或设计 skill、在基线之上做提升优化、多个 skill 的边界冲突。
---

# Skill Maintain

修一个已有 skill 的漂移，不重定义它的角色或内核。把重设计交给 skill-architect。

## 内核五要素

- 内核句：修一个已有 skill 的漂移，把内核/触发/第一步/最强项/边界修回清晰
- 触发边界：用户说某 skill 漂移、不好用、需要修，且不是新建、重设计、多 skill 边界
- 第一步：先确立目标 skill 的角色与内核基线，再审计漂移
- 最强项：区分「维护（最窄修复）」vs「重设计（交给 skill-architect）」，不把维护做成重设计
- 不是本 skill：新建/设计（skill-architect）、增上限（skill-improve）、多 skill 边界（skill-referee）、执行 skill 业务流程本身

## 步骤

1. 定基线：读目标 skill，确认角色、触发边界、内核句、第一步、最强项、`not-this-skill` 边界、dominant path。
2. 审计漂移：先查 `~/.agents/skill-usage/` 里该技能是否有反复出现的失败 / 返工 / 误触发记录，据此判断是漂移还是偶发；台账不存在或没有该技能的任何记录时，记为「无历史证据」，改用其他来源判断，不因此停下，也不编造记录。再找最伤首读可用性的漂移——首 20-30 行没说清做什么、触发模糊/重复、内核仍隐晦、第一步难找、最强项说不清、边界缺失/埋深、dominant path 出现太晚。
3. 选最窄修复深度：措辞 / 段落重写 / reference 修复 / 脚本修复 / bundle 级 / 显式推迟。
   - 修复会重定义角色或内核 → 停，转 skill-architect。
   - 修复要新建第一个 validation starter / live smoke owner / smallest-smoke ladder → 转 skill-architect。
   - 详尽的漂移分类与修复模式见 `references/repair-patterns.md`。
4. 先修 hot path：内核句/最强项/边界弱就先修这些；能删就删，重复就合并；非核心内容只在带来清晰时保留。
5. 验证并收尾：内核显式、第一步清楚、触发锐利、最强项好找、边界够显式、顶层段不撞车、每个存活组件能自辩（删掉/合并/成本）。验证方式与 `skill-improve` 第 5 步一致：把改动前后的 SKILL.md 分别交给一个没看过这次对话的子代理，跑同一句触发话，确认漂移消失、没改到的路径没坏；改不出可验证的变化就回退。
6. 写明执行情况：maintenance verdict 的 `proof / 验收证据` 段写清查了台账里哪些记录、判定为漂移的证据、改了哪几处、验证结果；`残余风险或信心` 段写明跳过了哪些步骤及原因。跳过的步骤不说出来，等于没有执行。

## 确定性校验（机械可查，无需脚本）

修完 skill 后逐项过一遍：

- frontmatter `name` 等于目录名
- SKILL.md 里的本地相对链接能解析，不断链
- 每个 reference 都被 SKILL.md 引用且带加载条件
- `agents/openai.yaml`（若有）的 display_name / default_prompt 与 skill 名一致

## 输出（maintenance verdict）

默认产出 maintenance verdict，含六个稳定段：

- drift 诊断
- 修复深度
- 维护 vs 重设计判断
- handoff 判断（如需）
- proof / 验收证据
- 残余风险或信心

标签可随会话语言，但段语义与顺序不变；保持紧凑、面向决策，不膨胀成协议实例或治理报告。

## 不是本 skill（路由）

- 新建 / 设计 skill → skill-architect
- 反馈优化 / 增上限 → skill-improve
- 多 skill 抢边界 → skill-referee
- 执行 skill 的业务流程本身 → 那个 skill

## 支持文件

- `references/repair-patterns.md` —— 漂移分类与修复模式库（cut / merge / move / deepen），审计后仍看不清修复形状时加载
