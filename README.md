# Skills

我个人使用并公开维护的 agent 技能（skill）。

这些技能都设计得小而可组合，便于安装到不同的 agent 技能目录。本仓库是唯一维护的来源，本地的 agent 技能目录可以用软链接指向这里的技能，这样只维护一份。

## 技能

- [`product-explore`](./skills/product-explore/SKILL.md)：在规划之前，把模糊的或过早定成某个方案的产品方向，重新表述成以问题为中心的 `Product Brief`。
- [`product-plan`](./skills/product-plan/SKILL.md)：把已经可以规划的方向，变成围绕当前或下一个阶段包的一套可持续维护的规划文档。
- [`product-validate`](./skills/product-validate/SKILL.md)：在继续执行或重新规划之前，用文档、术语、代码和决策边界去检验现有的产品规划。
- [`skill-escalate`](./skills/skill-escalate/SKILL.md)：先自动审计一个具体问题，再裁决为 `local-only`、`provisional candidate` 或 `promote now`，并把它路由到正确的修复层。
- [`skill-referee`](./skills/skill-referee/SKILL.md)：当多个 skill 的归属不清时，先按 metadata 裁决归属，并给出清晰的交接规则。
- [`skill-architect`](./skills/skill-architect/SKILL.md)：新建、重构或修改（包括小改）一个 skill 之前，先锁定它的内核（目的、触发边界、第一步、最强项、「不是本 skill」），再确定最小形态，并判断是否需要加 reference 或 script。
- [`skill-maintain`](./skills/skill-maintain/SKILL.md)：用最窄的修复，把一个已有 skill 的内核、触发、第一步和边界修回清晰，不重新定义它的角色或内核。
- [`skill-improve`](./skills/skill-improve/SKILL.md)：根据实际使用的反馈，把 skill 从「能用」推到「好用」，只提高上限，不推翻内核。动手前先用 `skill-architect` 确认内核不变，改完做前后对比，并在回复里写明执行情况。
- [`devflow`](./skills/devflow/SKILL.md)：devflow 系列的唯一入口。读取项目索引，判断项目处在从任务拆分到编码交接的哪个阶段，并执行对应阶段的技能。
- [`devflow-tasks`](./skills/devflow-tasks/SKILL.md)：把 PRD 拆成可以分工、估算和验收的任务拆分，每个任务带编号、完成标准、优先级、依赖、PRD 出处和一张任务卡。
- [`devflow-design`](./skills/devflow-design/SKILL.md)：依据任务拆分、PRD、会议结论和现有代码写技术方案，并把拿不准的事整理成待确认清单；任务拆分和技术方案都取 PRD 全文、逐节对照原文来写（第一次写和重做相同），并核对章节引用和漏掉的章节。技术方案写完或改动后，任务拆分、待确认清单和排期矩阵按小节逐节同步，并核对几份文档是否对得上。
- [`devflow-schedule`](./skills/devflow-schedule/SKILL.md)：把任务排成排期矩阵，包含按周的目标、里程碑和风险缓冲，以及带验收条件和依赖的逐日任务。
- [`devflow-api`](./skills/devflow-api/SKILL.md)：写出前端能照着开发、后端能照着实现的接口文档：参数、返回数据、校验规则、错误码和示例。
- [`devflow-handoff`](./skills/devflow-handoff/SKILL.md)：编码前为每一行任务准备任务卡；每做完一行和整批任务后，核对验收、测试、自审和文档回写。本技能不写代码。
- [`code-self-review`](./skills/code-self-review/SKILL.md)：提交前回读自己的改动，检查丢弃返回值的调用、借有副作用的方法做校验、重复查询、无用引入、方法职责混杂和夹带无关改动。
- [`session-handoff`](./skills/session-handoff/SKILL.md)：把会话保存成 Markdown 交接文档，或读取指定的交接文档恢复会话（没指定项目时列出全部交接文档供选择），让另一个模型或会话不用翻旧对话就能接着做。任一技能出结果时记录观测台账；已明确启用私人来源的用户，其长期个人感悟与真实反馈另走 CAPTURE 私有事件，不混入工作交接或认知分析。
- [`personal-cognition`](./skills/personal-cognition/SKILL.md)：统一入口支持即时使用既有知识/方案、认知维护或独立主动分析；按授权摄取 flomo 和 session-handoff 私人会话线索，分角色持续沉淀知识、自我观察与解决方案，以真实实践反馈迭代。
- [`progress-report`](./skills/progress-report/SKILL.md)：根据 PRD 和代码，产出给上级看的简短进度报告，包含完成度百分比和卡点清单。
- [`weekly-report`](./skills/weekly-report/SKILL.md)：从会话交接文档以及飞书文档、会议中，提炼出领导视角的周报。
- [`okr-self-review`](./skills/okr-self-review/SKILL.md)：按飞书 OKR 里已有的 O 和 KR，依据交接文档、git 记录、周报和会议，逐条写出本周期实际做了什么（领导视角），需要时再按权重打分。
- [`dev-hub`](./skills/dev-hub/SKILL.md)：项目、环境与流程的连接入口，原名 env-registry。环境事实只存本地注册表 `~/.agents/env/`：登记项目的部署目标、日志、配置、数据库入口和凭证取用方式；流程把平台步骤、技能步骤和人工操作排在一起，命令行工具只列出计划，不实现任何能力。
- [`auto-test`](./skills/auto-test/SKILL.md)：在指定项目里执行单元测试并给出有证据的结果。从仓库的构建文件认出测试框架和命令，以汇总行为准报告通过、失败和证据位置；编译失败、依赖没装归为「未能完成」，不算测试失败。只执行和报告，不改代码；可作为 dev-hub 流程里的技能步骤被调用。

`devflow-*` 系列和大部分流程类技能用中文编写，由中文请求触发。

## 产品工作流

`product-explore -> product-plan -> product-validate -> 实现`

```mermaid
flowchart TD
    A["模糊的或过早定成方案的产品想法"] --> B["product-explore"]
    B --> B1["产出：以问题为中心的 Product Brief"]

    B1 --> C["product-plan"]
    C --> C1["DESIGN.md"]
    C --> C2["路线图"]
    C --> C3["CURRENT_HANDOFF.md"]
    C --> C4["当前阶段 HANDOFF.md"]
    C --> C5["当前阶段 PRD"]
    C --> C6["当前阶段技术方案"]
    C --> C7["当前阶段测试计划"]

    C5 --> D["IMPLEMENTATION_PLAN.md"]
    C6 --> D
    C7 --> D

    D --> E["product-validate"]
    E --> E1["检查术语、边界和矛盾"]
    E --> E2["需要时回写 DESIGN / PRD / 技术方案 / ADR"]

    E --> F["实现"]
    F --> G["验证与测试"]
    G --> H["ACCEPTANCE.md"]
    H --> I["更新阶段 HANDOFF"]
    I --> J["更新 CURRENT_HANDOFF.md"]

    J --> K{"还有下一个阶段吗？"}
    K -->|有| C
    K -->|没有| L["项目完成"]
```

这三个面向产品的技能应该通过产出物约定来衔接，而不是靠模糊的直觉：

- `product-explore`
  - 想法还比较模糊，或者用户过早地说出了某个方案时使用。
  - 产出：`Product Brief`。
  - 不直接修改 `CURRENT_HANDOFF.md` 这类记录执行状态的文档。
- `product-plan`
  - 方向已经清晰，可以形成长期维护的规划文档时使用。
  - 产出：一套面向严肃多阶段工作的规划文档，围绕当前或下一个阶段包，并与 `DESIGN.md`、路线图、`CURRENT_HANDOFF.md`、各阶段交接文档、PRD、技术方案、测试计划、`IMPLEMENTATION_PLAN.md` 和 `ACCEPTANCE.md` 对齐。
  - 把 `Product Brief` 当作上游输入，不当作当前的执行状态。
- `product-validate`
  - 在规划之后、实现之前使用，或在大幅重新规划之前使用。
  - 用文档、代码、术语和决策边界去检验现有的规划或阶段包。
  - 可以提出文档修正意见和值得记入 ADR 的决策，但不直接接管当前阶段的执行状态。

最常见的路径是：

1. 还原真实的产品问题，直到得到一份可用的 `Product Brief`
2. 把这份简报变成围绕当前或下一个阶段包的规划文档
3. 用 `product-validate` 检验术语、代码和决策边界
4. 规划足够连贯之后，再交给实现

### 文档分层

`product-plan` 把分层的文档模型当作工作模型，而不是它的产品定位。关键区别不在于「一个阶段一个文件夹」还是「一种文档一个文件夹」，而在于**围绕阶段包和当前执行状态，哪一层负责哪一类事实**。

- `DESIGN.md`
  - 保存长期有效的产品判断和设计方向。
  - 最好放在仓库根目录，这样它能和阶段文档、参考文档明显区分开。
- `docs/roadmap/PROJECT_DEVELOPMENT_PLAN.md`
  - 保存阶段的先后顺序、退出条件和前置条件。
- `docs/context/CURRENT_HANDOFF.md`
  - 保存当前的执行状态：进行中的阶段、当前分支、下一步工作和验证命令。
- `docs/phases/phase-XX-<slug>/HANDOFF.md`
  - 保存某一个阶段的交接信息。
- `docs/prd/`、`docs/technical/`、`docs/testing/`
  - 分别保存各阶段的需求、架构约定和测试策略。
- `docs/phases/phase-XX-<slug>/IMPLEMENTATION_PLAN.md`
  - 保存当前阶段的执行拆分和交付顺序。它不是第二份技术方案。
- `docs/phases/phase-XX-<slug>/ACCEPTANCE.md`
  - 保存阶段收尾的证据：执行过的命令、结果、产出物、提交和残余风险。
- `docs/adr/`
  - 保存值得长期保留的跨阶段决策。

规划文档通常按下面的顺序建立：

1. `DESIGN.md`
2. 路线图
3. 运行时入口文件，例如 `AGENTS.md` 或 `CLAUDE.md`
4. `docs/context/CURRENT_HANDOFF.md`
5. 当前阶段的 `HANDOFF.md`
6. 当前阶段的 PRD、技术方案和测试计划
7. 当前阶段的 `IMPLEMENTATION_PLAN.md`
8. 当前阶段的 `ACCEPTANCE.md`

未来的阶段在路线图里通常只需要保持粗略，直到它接近可以实现为止。除非有充分的理由，不要提前把每个未来阶段的 PRD、技术方案和实现计划都完整写出来。

```mermaid
flowchart TD
    A["PRD"] --> A1["定义做什么"]
    A --> A2["定义为谁而做"]
    A --> A3["定义边界和成功标准"]

    B["技术方案"] --> B1["定义系统如何设计"]
    B --> B2["定义模块、接口、数据结构"]
    B --> B3["定义技术约束和取舍"]

    A --> C["IMPLEMENTATION_PLAN"]
    B --> C
    C --> C1["把设计拆成可执行的步骤"]
    C --> C2["安排工作顺序"]
    C --> C3["定义每一步如何验证"]

    C --> D["实现与测试"]
    D --> E["ACCEPTANCE"]

    E --> E1["记录退出条件是否满足"]
    E --> E2["记录实际执行了哪些命令"]
    E --> E3["记录结果、产出物和残余风险"]

    A -. 回答 .-> X["为什么要做"]
    B -. 回答 .-> Y["怎么设计"]
    C -. 回答 .-> Z["怎么交付"]
    E -. 回答 .-> W["是否真的做完了"]
```

## 开发工作流

`devflow-tasks -> devflow-design -> devflow-schedule -> devflow-api -> devflow-handoff -> 实现`

```mermaid
flowchart TD
    A["PRD 与会议结论"] --> B["devflow-tasks"]
    B --> B1["任务拆分"]

    B1 --> C["devflow-design"]
    C --> C1["技术方案"]
    C --> C2["待确认清单"]

    C1 --> D["devflow-schedule"]
    C2 --> D
    D --> D1["排期矩阵"]

    D1 --> E["devflow-api"]
    E --> E1["接口文档"]

    E1 --> F["devflow-handoff"]
    F --> F1["任务卡"]
    F1 --> G["实现"]
    G --> G1["code-self-review"]
    G1 --> H["验收、测试与文档回写"]
```

- `devflow`
  - 是这个系列里唯一需要你直接对话的技能。它读取项目索引（`{项目}-流程索引.md`）来判断当前阶段，以及缺少或可能过期哪些上游文档。
  - 它会替你调用对应阶段的技能，你不需要自己选。
- `devflow-tasks`、`devflow-design`、`devflow-schedule`、`devflow-api`
  - 按顺序产出各自阶段的文档，上游文档缺失时不会跳过。
- `devflow-handoff`
  - 把这些文档和写代码的执行者衔接起来。本技能不写代码。
- `code-self-review`
  - 在测试通过之后、提交代码或宣告完成之前执行。

这个工作流旁边还有三个负责交接和汇报的技能：

- `session-handoff` 在不同的模型和会话之间保存或恢复一个项目的上下文。每个项目在 `~/.agents/session-handoffs/` 下只保留一份交接文档。
- `weekly-report` 根据当周的 `session-handoff` 交接文档，辅以飞书文档和会议，写出给领导看的周报。
- `progress-report` 根据最新的 PRD 和代码，按项目汇报完成度和卡点。它不是周报。

## 技能工作流

`skill-maintain` 负责对单个 skill 进行独立的审计和修复。`skill-escalate` 负责自动审计，并在一个具体问题可能有可复用的上游原因时，选择是否向上升级。`skill-improve` 负责提高一个内核正确的 skill 的上限。

```mermaid
flowchart TD
    A["一个已有 skill 需要审计或修复"] --> B["skill-maintain"]
    B --> B1["单个 skill 的独立发现"]
    B --> B2{"是需要核查上游的候选吗？"}
    B2 -->|否| C["本地修复或审计报告"]
    B2 -->|是，且值得做治理评审| D["skill-escalate"]

    E["具体问题，但不确定该在哪一层做持久修复"] --> D
    D --> D1["先自动审计并给出发现"]
    D --> D2["只升级可复用的候选"]
    D --> D3["即时的本地修复位置 + 持久的上游修复位置"]

    D3 --> F["skill-referee / skill-architect / skill-maintain / 项目工作流 / 运行时约束说明"]
```

这些治理类技能解决的是同一个问题的不同层面：

- 原生 `skill-creator` 或同类初始化器
  - 主要任务是快速创建或搭出一个 skill 包时使用。
  - 产出：一个建好的 skill 目录，或一个通用的起始包。
  - 已经有一份足够稳定的 build brief 时，它可以按这份 brief 来初始化；但它不定义协议，也不能替代「先定内核」的设计。

- `skill-escalate`
  - 一个具体问题应当触发一次明确的治理评审时使用。
  - 产出：发现、层级归类、上游状态、抽象后的失败模式、升级判断、即时本地修复位置、持久上游修复位置、治理记录动作和路由建议。
  - 它先自动审计，只升级那些值得做可复用上游修复的发现，并且能在不污染项目仓库或 skill 包的前提下提出可持久保存的治理候选。

- `skill-referee`
  - 两个或更多 skill 都可能负责同一个请求，需要在重新设计或修复之前先裁决归属时使用。
  - 产出：`Primary Owner`（主责技能）、`Do Not Use`（不该用的技能），以及针对当前情况的交接规则。
  - 当真正不确定的是「这件事该归谁」时，先在重新设计某个具体 skill 之前用它。
- `skill-architect`
  - 边界已经清楚，剩下的问题是如何在做任何结构工作之前先锁定一个 skill 的内核时使用。修改已有 skill（包括只改几行说明的小改）时，同样先用它的轻量模式确认内核和触发边界不变。
  - 产出：内核句、触发边界、第一步、最强项和「不是本 skill」边界，然后是最小形态。简单的 skill 到此为止；复杂的 skill 还会得到组件决策、禁止添加清单、验证起点和给初始化器的交接说明，合起来就是一份 build brief。
  - 它是创建之前的增强步骤：在这里定下游初始化器应该初始化什么、不应该自行发明什么。验证支持、标准示例、封装示例和仓库内的验证，都服从于这个「负责 build brief」的角色。
- `skill-maintain`
  - 一个已有 skill 出现漂移，需要在不重新定义其角色或内核的前提下修复时使用。
  - 产出：默认给出一份 `maintenance verdict`（维护结论），包含漂移诊断、修复深度、「维护还是重新设计」的判断、必要的交接、验证证据和残余风险。
  - 它优先修复最影响首次阅读可用性的问题：内核仍然隐晦、触发模糊、第一步难找、边界缺失，或者主要路径出现得太晚。
  - 即使当前环境里没有更高层的治理评审工作流，它也可以独立使用。
  - 它不适合用来判断多个 skill 是否应该拆分、合并或重新划分职责，不适合从头重新定义一个 skill 的角色或 build brief 协议，也不适合把一次局部修复变成多层的治理评审。
- `skill-improve`
  - 一个 skill 按设计正常运行，但还可以做得更好，并且实际使用的反馈指出了改进空间时使用。
  - 产出：带维度和证据的反馈信号、有针对性的改动，以及验证改进效果的方法。
  - 动手改文件之前，先用 `skill-architect` 轻量模式确认目标 skill 的内核句和触发边界不变；改完做改动前后的对比验证；最后的回复里写明走了哪些步骤、跳过了哪些。
  - 它只提高上限。基线坏了交给 `skill-maintain`，内核或形态必须改变交给 `skill-architect`。

最常见的技能管理路径是：

1. 一个已有 skill 出现漂移，需要在不重新定义其角色或内核的前提下修复，用 `skill-maintain`。
2. 如果这次以修复为先的审计发现了可能可复用的上游原因，可以选择用更高层的治理评审工作流向上升级。
3. 如果主要任务是通用的初始化或快速搭建，从原生创建器或其他初始化器工作流开始。
4. 如果真正的问题是多个 skill 之间归属不清或交接不清，先用 `skill-referee` 裁决归属。
5. 归属问题清楚之后，用 `skill-architect` 先锁定内核，产出 build brief，并定下最小形态。
6. 把这份 brief 交给原生创建器、手动搭建流程或仓库内的初始化器，不再重新讨论内核。
7. 如果建好的 skill 之后出现漂移，用 `skill-maintain` 修复，不悄悄改变原定的 brief。
8. 如果 skill 该做的都做到了，但还可以更好，用 `skill-improve` 根据使用反馈改进，不推翻内核。

这套技能并不试图让「帮我做一个 skill」这类通用请求默认路由到 `skill-architect`。如果这类请求仍然先命中通用的 skill 创建器，这是预期行为，不是这套技能的缺陷。

补充说明：如果之后反复有证据表明某一类初始化器无法安全地使用这份 brief，应把它当作一个上游集成候选或治理候选来处理，而不是悄悄把这个仓库变成那个初始化器的一个分支。

### 配套格式文件

许多成熟的 skill 会在 `references/` 里放配套的格式文件，用来约定反复出现、价值较高的产出物形态，例如产品简报、交接文档、验收证据或 ADR。

经验法则是：

- 用 `skill-architect` 判断是否应该存在某个格式文件
- 用 `skill-maintain` 检查某个格式文件是否缺失、臃肿、含糊、流于形式，或者偏离了它的主 skill，同时保持主 skill 的角色和内核不变

高质量的格式文件应当保持简短，写明什么时候用、什么时候不用，区分必需的结构和可选的细节，并与主 skill 的产出物约定保持一致。

## 安装

克隆本仓库：

```bash
git clone git@github.com:ccomma/skills.git
cd skills
```

安装到指定的技能目录：

```bash
./scripts/install.sh --target ~/.agents/skills
./scripts/install.sh --target ~/.claude/skills
./scripts/install.sh --target ~/.cc-switch/skills
```

按 profile 安装：

```bash
./scripts/install.sh --profile codex
./scripts/install.sh --profile claude
./scripts/install.sh --profile cc-switch
```

默认安装到 Codex 风格的目标目录：

```bash
./scripts/install.sh
```

安装到本机上已经存在的每一个已知目标目录：

```bash
./scripts/install.sh --all
```

安装脚本会在目标技能目录下创建指向本仓库的软链接，不会覆盖已有的非软链接技能目录。如果目标目录里已经有某个技能的真实目录，请先备份或删除它，再安装。

## 维护

在本仓库中按下面的位置编辑技能：

```text
skills/<skill-name>/SKILL.md
skills/<skill-name>/references/
skills/<skill-name>/agents/openai.yaml
skills/<skill-name>/scripts/
```

`agents/openai.yaml` 是可选的；如果存在，它的技能名、显示名称和默认提示词应当保持一致。

许多 skill 还会在 `references/` 里放配套的格式文件，用来约定反复出现的产出物形态，例如产品简报、交接文档、验收证据或 ADR。这些格式文件要保持简短，写明什么时候使用，并与主 skill 的产出物约定保持一致。

重命名、重构一个 skill，或者给它新增 reference、script 之后，不依赖脚本，逐项检查：

- frontmatter 里的 `name` 与目录名一致。
- `SKILL.md` 里的每个本地相对链接都能打开。
- 每个 reference 文件都在 `SKILL.md` 里被引用，并写明了加载条件。
- 存在 `agents/openai.yaml` 时，它的显示名称和默认提示词与该技能一致。

`skill-architect` 自带两个用于校验自身产出的脚本：

```bash
./skills/skill-architect/scripts/check-build-brief.py <build-brief.txt>
./skills/skill-architect/scripts/check-runtime-smoke.sh
```

第一个脚本校验完整模式下写出的 build brief。第二个脚本用一份临时样例运行冒烟测试。

通过软链接安装后，本地的 agent 运行时读取的就是本仓库里的同一份文件，公开维护和个人使用不会出现不一致。

## 安全

`scripts/install.sh` 只写入你选定的目标目录。除非你明确选择了相应的目标目录或 profile，它不会自动修改 `~/.agents/skills`、`~/.cc-switch/skills` 或其他任何 agent 目录。

## 许可证

MIT
