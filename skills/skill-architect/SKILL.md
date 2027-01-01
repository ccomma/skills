---
name: skill-architect
description: 创建、设计、重构或修改任何 skill（包括只改几行说明的小改）前先锁定内核五要素，再定最小形态与组件并判断是否加 reference 或 script。当用户要新建、设计、改造或修改一个 skill 时，先用本技能锁内核，再动手写 SKILL.md。
---

# Skill Architect

为一个 skill 定架构：**先锁内核，再定最小形态，最后才考虑加结构**。不要从章节 / 模板 / 脚本开始——内核没定清楚之前，不展开任何结构。

## 内核五要素（先产出这五行，再谈结构）

1. **内核句**：这个 skill 存在的目的是什么
2. **触发边界**：什么请求该触发它
3. **第一步**：触发后先做什么（一个具体动作，不是一堆选项）
4. **最强项**：它比通用回答 / 邻近 skill 强在哪
5. **不是本 skill**：什么条件下不该用它，该交给谁

五行要短到能快速复述、具体到能排除邻近 skill、强到弱模型能照做。任何一行需要一大段才说得清，说明内核还没定。

## 两条路径

### 轻量模式（默认；适合 `SKILL.md` 单文件的简单 skill，以及不改变内核的任何修改）

1. 产出内核五要素。
2. 定最小形态：默认单 `SKILL.md`，能不加 reference / script 就不加。
3. 消除重复：两个段落说同一件事就合并。
4. 写清 `do-not-add`：明确禁止加 reference / script / starter 等。
5. 验证：改完后把改动前后的 SKILL.md 分别交给一个没看过这次对话的子代理（为避免宿主同会话缓存旧技能清单，可让子代理直接读取改动前后的独立文件快照），跑同一组测试场景（含目标改进与未改路径回归），确认目标行为确实变了、没改到的路径没坏。改不出可验证的变化就回退。
6. 定出口（动了 SKILL.md 时必做实质核对，不得静默跳过）：
   - 判定出口角色：源于使用反馈且在基线之上提升 → `skill-improve`；把偏离修回基线 → `skill-maintain`；用户明确批准本轮一并落地的治理修改 → `本轮受权直改`。只锁内核、不动文件时到第 4 步结束。
   - 不强制机械递归调用下游 skill，但必须核对对应属主的实质职责已履行（历史台账证据已查 + 第 5 步前后对比已过 + 确定性机械校验已过），并在 `session-handoff` 的 OBSERVE 台账备注中写明 `出口:<skill-improve|skill-maintain|本轮受权直改>(含验收证据)`。若直接改了 SKILL.md 却未履行属主验收或未留出口证据，台账「误触发/漏触发」列须记 `漏触发:<目标出口技能>`。

动了 SKILL.md 就必须走第 5 步；除此之外到这就结束，**不产出 build brief、不读 reference**。

### 完整模式（复杂 skill：需要多 reference / script / 多组件）

1. 产出内核五要素。
2. 请求太模糊 → 先做 intake（见 `references/kernel.md`）。
3. 读 `references/brief.md`，产出 build brief。
4. 组件该放哪、该不该合并 / 拆分 → 读 `references/structure.md`。
5. 按 brief 落地；有校验脚本就跑脚本，再跑最小 smoke。

## build brief 字段（仅完整模式产出）

```text
Kernel sentence / Trigger boundary / First move / Strongest thing / Not-this-skill-if
Minimal shape / Component decisions / Do-not-add
Validation starter（Deterministic checks + Smoke prompts）
Initializer handoff（Initialize + Do not invent）
```

字段名保持英文、顺序固定；说明用中文。`Minimal shape` 是外边界，`Component decisions` 只能细化边界内，`Do-not-add` 是硬清单。

## 原则

- **最小形态优先**：一个 `SKILL.md` 能解决，就不加 reference / script / asset。
- **内核先行**：内核没定，不展开结构。
- **每个组件能自辩**：删掉它损失的是「内核清晰 / 稳定 / 验证」，还是只损失「解释舒服」——只损失解释舒服就删。
- **以用起来好不好为准，不以形式齐不齐为准**：内核和 dominant path 首读可见，弱模型首屏就知道该做什么、不跑偏；形式齐是手段，用起来绕就还是没到位。
- **每条原则有落地**：要么有路径步骤、要么有硬约束、要么有校验 / 冒烟；否则删掉它或落地它。

## 边界

- **创建 / 重构 / 修改 skill 的前置**：任何「新建 / 设计 / 改造 / 修改 skill」的请求，先跑本 skill 锁内核（修改已有 skill 用轻量模式），再交给 skill-creator / initializer 落地；跳过本 skill 直接写 SKILL.md 属于漏用。
- **不是本 skill**：去执行 skill 的业务流程本身；给多个 skill 定边界（走 skill-referee）；修一个角色稳定的 skill 的漂移（走 skill-maintain）。
- **只定架构和 build brief，不做脚手架**：初始化交给下游 initializer，brief 是交接契约。

## 支持文件

- `references/kernel.md` — 内核五要素提取 + 模糊请求 intake
- `references/brief.md` — build brief 协议与实例
- `references/structure.md` — 组件放置 / reference 合并拆分 / bundle 形态
