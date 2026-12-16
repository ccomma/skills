# Skill Referee 交互 reference（Skill Referee Interaction Reference）

当以 metadata 优先的直接裁决路径不够用时，加载本文件。

本 reference 是一个 fallback 交互 shell，而不是该技能的默认身份。

仅在以下情况下使用它：

- 用户明确要求审计、批量比较或完整盘点
- 当前上下文过于单薄，不足以做出可信的属主裁决
- 一次显式的范围、成本或深度选择能实质性减少歧义

如果这个 shell 厘清了一个主要属主，而剩余任务变成了该单一技能的内核、brief 或内部结构重设计，就到此为止，转交给 `skill-architect`，而不是继续 referee 工作流。

## 语言规则（Language Rule）

用用户最新的语言呈现每一个菜单、解释、警告、标题、表头、报告标签和选择摘要。只原样保留选项字母、技能名、路径、命令、frontmatter 键和 issue type 标签。下文的英文标签定义的是稳定的语义，而不是必须使用的显示语言。

不要在最终裁决中原样回显 `Depth B + Strategy F` 之类的内部原始短语。把选择转换成本地化的含义，例如：把 `focused depth + combined strategy` 翻译成用户的语言。选项字母仅在有用时才可以在括号中显示：`<localized meaning> (B)`。

## 入口模式选项（Entry Mode Options）

仅在用户没有提供足够的属主候选、但仍然想要一个显式的 referee 工作流时，才使用此菜单。

- `A. Anchor skill` — 当已经有一个技能可疑、并且想找出最有可能的竞争属主时推荐。
- `B. Direct compare` — 最精确。直接比较 2 个或更多具名技能。
- `C. Smart selection` — 当用户知道存在属主冲突、但不确定该检查哪个簇时推荐。
- `D. Full audit` — 注意，token 消耗高。盘点所有可用技能，并查找大范围的属主冲突。
- `E. Custom concern` — 用户描述归属方面的顾虑，由你把它映射为一个比较范围。

呈现这些选项之后，停下并等待。

## 锚定范围选项（Anchor Scope Options）

在提供了一个锚定技能并找到了 metadata 候选之后使用。

展示锚定技能和候选列表，并附上简短的属主冲突原因，然后提供：

- `A. Recommended scope` — 推荐，成本低。把锚定技能与最强的竞争属主进行比较。
- `B. Expanded adjacent scope` — 成本中等。把可能意外夺取属主权的邻近生命周期技能或共享资产技能包括进来。
- `C. Duplicate/stale-copy check` — 成本低。只检查同名副本或多位置副本。
- `D. All candidates` — 注意，成本较高。比较本轮找到的每一个候选。
- `E. Custom list` — 用户提供确切的技能名或路径。

呈现这些选项之后，停下并等待。

## 智能范围选项（Smart Scope Options）

在用户选择 smart selection 之后使用。

把 metadata 归类为 3-6 个属主范围。把其中一个标记为推荐。典型的范围可以包括项目/规划类工作、修复/治理类工作、文档/文件、研究/分析、自动化/工具使用、重复安装，或其他发现的簇。

提供：

- `A-C. Scope options` — 每一项都附带技能名、推荐状态和属主冲突说明。
- `D. Full audit` — 注意，token 消耗高。
- `E. Custom list` — 用户提供确切的技能名或路径。

呈现这些选项之后，停下并等待。

## 深度选项（Depth Options）

在比较范围已知之后使用。

- `A. quick` — 仅 metadata；最快的属主裁决尝试。
- `B. focused` — 推荐默认值；只深读有可能的竞争属主。
- `C. deep` — 更完整地阅读选中的正文，并在 references 承载真实边界语义时检查它们。
- `D. full` — 注意，token 消耗高；对选定范围做详尽审查。

## 策略选项（Strategy Options）

这些是用来提高或降低裁决置信度的补充视角。它们不是默认的第一步。

在提问之前先推荐一种策略或策略组合。然后提供：

- `A. routing` — 默认推荐；决定哪种情境应使用哪个技能，以及应把哪些排除在外。
- `B. trigger` — 检查触发契约及相邻措辞，看是否存在同时出现的属主权主张。
- `C. convention` — 检查共享资产、文件、目录、任务来源、决策记录或 agent 指令文件。
- `D. sequence` — 检查生命周期顺序，例如 intake -> plan -> create -> review -> validate -> publish。
- `E. merge-split` — 决定这些技能应当合并、拆分、重命名，还是保持分离但有更清晰的转交。
- `F. combined` — 使用推荐的视角组合，例如 routing + trigger。
- `G. full` — 注意，token 消耗高；运行所有视角。

呈现深度和策略选项之后，停下并等待，除非用户已经两者都选好了。

## 裁决结构（Ruling Structure）

用用户的语言呈现标题、字段标签、表头和选择摘要，只保留 issue type 标签和确切的技能名/路径名。

```text
Situation
- <归属不清的情况>

Primary Owner
- <skill>

Do Not Use
- <不应拥有此情形的技能>

Handoff Rule
- <何时留下，何时转交>

Why
- <来自 metadata 或边界文本的简短证据>

Residual Uncertainty
- <仍不确定的地方，如有>
```

如果用户明确要求审计式输出，可以添加：

```text
Scope Reviewed
- metadata inventory: <count>
- full bodies read: <count>
- selected scope: <skills>
- depth: <depth>
- strategy: <strategy>

Findings
1. <group>
   Type: <issue type>
   Risk: <low/medium/high>
   Evidence: <short evidence>
   Recommendation: <action>
```

## 问题类型（Issue Types）

- `hard conflict`：同一情境要求互不相容的属主权主张
- `trigger overlap`：多个技能都可能触发；路由可以修复
- `artifact convention mismatch`：共享文件、目录或资产的属主规则互不相容
- `responsibility blur`：一个技能正在吸收本应由另一个技能拥有的工作
- `sequence dependency`：技能本身都有效，但属主关系取决于顺序
- `duplicate/stale copy`：同一技能存在于多个路径，且行为不一致
- `benign adjacency`：相关，但无需改变属主关系
