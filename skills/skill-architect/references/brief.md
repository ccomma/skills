# Build Brief 协议与实例

一个 job：把内核变成最小 build brief，让下游 initializer 照着落地而不必重定内核。内核还没定，先回 `kernel.md`。

## 字段（按此顺序，字段名保持英文）

```text
Kernel sentence:
Trigger boundary:
First move:
Strongest thing:
Not-this-skill-if:
Minimal shape:
Component decisions:
- ...
Do-not-add:
- ...
Validation starter:
- Deterministic checks:
- Smoke prompts:
Initializer handoff:
- Initialize:
- Do not invent:
```

## 字段规则

- **五行内核**：照搬 `kernel.md` 的五要素，别扩成段落。
- **Minimal shape**：只写最轻顶层形态，如 `SKILL.md only`、`SKILL.md + 一个 reference`。别因为成熟 bundle 常见就加部件。
- **Component decisions**：每个存活组件写清三件事——它是什么、卸掉什么负担、护的是内核清晰 / 稳定 / 验证哪一项。答案只有「解释舒服」就砍。
- **Do-not-add**：写下游 initializer 可能习惯性加、但现在不该加的东西，是硬清单不是建议。
- **Validation starter**：最小证明集——确定性检查 + 一两个窄 smoke。让最小 smoke 梯子可恢复：默认窄 smoke、通过就停、什么情况才升级。
- **Initializer handoff**：写清「初始化什么、别发明什么」。空的 `Initialize:` / `Do not invent:` 不算消费就绪。

## 最小 brief 变体（简单 skill）

如果最终形态就是 `SKILL.md only`，brief 可以只保留四块，其余省略：

```text
Kernel sentence / Trigger boundary / First move / Strongest thing / Not-this-skill-if
Minimal shape: SKILL.md only
Do-not-add: 不加 reference、不加 script
```

这样「内核 + 外边界 + 禁项」都在，又不为单文件 skill 背完整 14 字段。

## 失败模式

- brief 重复内核，却没写 Minimal shape
- 写了组件，却没写它护什么
- 像通用 starter 清单，不像一个 skill 的边界
- 漏 `Do-not-add`，下游会习惯性 overbuild
- 让 initializer「自己补完设计」，而不是交接一个已冻结的面
- 静默依赖某个具名 creator / 运行时 / 目录布局

## 一个范例（SKILL.md only）

```text
Kernel sentence: 这个 skill 用于在复杂 live 工作流执行前稳定它，防漂移。
Trigger boundary: 当多步工作有阻塞、分支风险、或恢复成本高时触发。
First move: 先画出目标、已知输入、阻塞点、下一个检查点。
Strongest thing: 它最强在强制在危险工作继续前给出显式检查点。
Not-this-skill-if: 任务已经简单且确定，就不是这个 skill。
Minimal shape: SKILL.md only
Component decisions:
- SKILL.md 热路径：承载检查点循环，护内核清晰。
- SKILL.md 恢复规则块：承载重试 / 追问 / 改道 / 延后决策，护内核稳定。
Do-not-add:
- 不加 reference 重述主路径。
- 不加 script，除非某个重复校验变得确定性且脆弱。
Validation starter:
- Deterministic checks: 安装 / 交接前跑 bundle 检查。
- Smoke prompts: 先跑一个窄 smoke 检查检查点循环与拒用边界；通过就停；只有 trigger / authority / cadence / routing 变化才升级。
Initializer handoff:
- Initialize: 建 SKILL.md。
- Do not invent: 不加 reference、不加 script。
```
