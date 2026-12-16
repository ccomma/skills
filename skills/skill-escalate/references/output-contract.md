# 治理输出契约（Governance Output Contract）

把 `skill-escalate` 的升级裁决打包进它的报告契约时，加载本文件。

本文件定义技能已经得出升级判断之后，承载裁决的报告字段。

它不定义技能的核心定位，只约束判断已经清楚之后裁决如何被携带。
它也不定义协调 artifact 的形状；那部分属于 `candidate-ledger-contract.md`。

## 必需章节（Required Sections）

报告必须包含：

1. observed issue（观察到的问题）
2. evidence（证据）
3. findings（发现）
4. layer classification（层级归类）
5. upstream status（上游状态）
6. 状态为 `provisional candidate` 或 `promote now` 时的 candidate class（候选类别）
7. abstract failure mode（抽象后的失败模式）
8. escalation judgment（升级判断）
9. 即时本地修复位置（如有依据）
10. 持久上游修复位置（如有依据）
11. 状态为 `provisional candidate` 时的 promotion trigger（升级触发条件）
12. governance note action（治理记录动作）
13. recommended next workflow（建议的下一步工作流）
14. explicit action options（明确的动作选项）
15. default recommended action（默认推荐动作）
16. layers not to change（不该改动的层）
17. rationale（理由）

## 质量标准（Quality Bar）

一份好的报告：

- 从具体证据出发
- 承载升级裁决，而不是取代它
- 在升级之前先把 findings 列表写明确
- 在路由到持久修复之前先写明上游状态
- 值得写入持久候选记忆时，写明 `Candidate class`
- 指出一个主要的归属层
- 解释抽象，但不过度拟合
- 即时清理和持久修复都重要时，把即时的本地清理与持久的上游修复分开
- 说明持久治理记忆是已创建、已更新还是已跳过
- 写了持久记录时附上持久化回执：动作、完整路径和候选标题
- 不把台账记录与任务级 artifact 混淆，例如 closeout、reconciliation 或 governance escalation 块
- 只推荐一个下一步工作流，而不是罗列一串模糊的选项
- 以明确的动作门结束，而不是假设报告本身已经选好了下一步
- 不该升级时，说明哪些更高层应当保持不动

一份弱的报告：

- 只是复述抱怨
- 把报告本身当作这个工作流的主要产物
- 默认把每一条发现都当作上游问题
- 点名好几层，却不选出一层
- 抽象得太宽，无法落地
- 以「求全」为由建议把所有东西都改一遍
