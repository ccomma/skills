# 候选台账契约（Candidate Ledger Contract）

定义或使用治理记忆的持久候选契约时，加载本文件。

本文件是以下内容的第一阶段（phase-1）契约属主：

- 台账形状（ledger shape）
- 字段归属（field ownership）
- 状态轴（state axes）
- `Candidate Closeout`
- `Candidate Reconciliation`
- `Governance Escalation`

它只定义协议，本身不强制任何单一工作流成为唯一的执行者。

## 核心原则（Core Principle）

让判断保持集中，同时允许执行保持独立。

- 候选判断属主（candidate judgment owner）决定持久候选的状态和判断字段。
- 修复执行者（repair executor）可以是实际执行修复的任何工作流、技能或当前 agent。
- 存在合适的 artifact 时，修复执行者可以与候选系统协作。
- 修复执行者不需要某个特定的下游技能存在。
- 下游消费方的行为应当依赖这份契约，而不是写死引用某一个具体的工作流名。

## 两条独立的状态轴（Two Separate State Axes）

下面两条轴要分开：

- 裁决轴（verdict axis）：
  - `local-only`
  - `provisional candidate`
  - `promote now`
- 生命周期轴（lifecycle axis）：
  - `open`
  - `promoted`
  - `resolved locally`

默认映射：

- `local-only` -> 不创建候选
- `provisional candidate` -> 创建或更新一个候选，其 `Resolution status` 以 `open` 开始
- `promote now` -> 创建或更新一个候选，其 `Resolution status` 以 `open` 开始

不要在这个模型之上再发明第二个「正式候选」的中间状态。

## 候选类别（Candidate Classes）

每个持久候选使用一个固定的 `Candidate class`：

- `governance`
- `architecture`
- `boundary`
- `runtime-platform`

`Candidate class` 之后可以用来引导默认路由，但不能取代核心的裁决逻辑。

## 标准候选形状（Canonical Candidate Shape）

```md
## <short candidate title>

- Candidate class:
- Observed issue:
- Evidence summary:
- Abstract failure mode:
- Upstream status:
- Immediate local fix locus:
- Durable upstream fix locus:
- Promotion trigger:
- Recommended next workflow:
- Last reviewed:
- Resolution status:
- Resolution note:
```

## 字段归属（Field Ownership）

由候选判断属主拥有的字段：

- `Candidate class`
- `Observed issue`
- `Evidence summary`
- `Abstract failure mode`
- `Upstream status`
- `Immediate local fix locus`
- `Durable upstream fix locus`
- `Promotion trigger`
- `Recommended next workflow`

修复执行者在有效的关闭过程中可以更新的字段：

- `Last reviewed`
- `Resolution status`
- `Resolution note`

修复执行者不应改写判断字段。

## 关闭边界（Closeout Boundary）

- 默认保留候选历史。
- 除非所在环境明确只保留未解决的候选，否则不要删除候选。
- 只有当修复确实完成，并且验证程度足以支持生命周期变化时，才更新关闭字段。
- 不要把台账当作记录未完成尝试的过程日志。
- 关闭条件不满足时，保持台账不变。

## Candidate Closeout

目的：

- 修复已完成
- 执行者准备好更新关闭字段

最小 artifact：

```text
[candidate closeout]
ledger path: <full ledger path>
candidate title: <candidate title>
expected current status: <optional>
```

规则：

- 默认路径：artifact 必须显式传入。
- 只有在万不得已时，才允许回退查找（fallback lookup）。
- 只有当以下条件全部成立时，才允许回退查找：
  - 任务明确与候选相关
  - 台账范围明确且唯一
  - 匹配到的候选唯一
  - 修复与该候选的持久修复位置明确一致
  - 该候选当前的 `Resolution status` 为 `open`
- artifact 只提供位置，不授予关闭资格。
- 如果修复未完成，或者没有达到验证标准，不要更新台账。
- 不要把「已复核但未关闭」的痕迹写进台账。

## Candidate Reconciliation

目的：

- 执行者认为当前的修复应当触发一次新的候选判断机会
- 执行者此时并不声称候选可以关闭

最小 artifact：

```text
[candidate reconciliation]
ledger path: <full ledger path>
candidate title: <candidate title>
reconciliation reason: <enum>
expected current status: <optional>
note: <optional>
```

允许的 `reconciliation reason` 取值：

- `durable-locus-touched`
- `symptom-shape-changed`
- `closeout-readiness-unclear`
- `possible-new-candidate-needed`

规则：

- 只有当执行者明确判断存在新的候选判断机会时，才生成这个 artifact。
- 这个 artifact 请求的是重新判断，它本身不关闭候选。
- 发出 reconciliation artifact 的执行者，不得在同一步中直接修改 `Resolution status`。
- 当症状形态可能发生足够大的变化，导致未来按原始的具体问题做匹配变得不太可靠时，适合使用 reconciliation artifact。

## Governance Escalation

目的：

- 执行者准备修改可复用的治理规则、共享契约或其他持久上游层
- 目前没有已有的候选或 reconciliation 上下文可以为这次升级提供依据

最小 artifact：

```text
[governance escalation]
proposed durable fix locus: <owner or layer to change>
escalation reason: <enum>
concrete trigger issue: <concrete issue>
related candidate title: <optional>
note: <optional>
```

允许的 `escalation reason` 取值：

- `repeated-local-repair`
- `durable-rule-now-clear`
- `shared-owner-directly-touched`
- `candidate-gap-exposed`

规则：

- 这是直接进行升级治理工作之前的一道硬门。
- 普通的本地修复可以不带这个 artifact 进行。
- 没有下面二者之一，不得直接进行持久的治理修改：
  - 已有的候选或 reconciliation 上下文
  - 或一个新的 governance escalation artifact
- 创建这个 artifact 之后，默认不要直接继续进入治理实现。
- 正常的下一步是先做一次新的候选判断，之后再进行持久的治理修改。

## 最小示例（Minimal Examples）

### 1. Candidate Closeout

```text
[candidate closeout]
ledger path: /Users/ccomma/.agents/skill-candidates/CANDIDATES.md
candidate title: High-breadth skill missing explicit consumption guardrails
expected current status: open
```

### 2. Candidate Reconciliation

```text
[candidate reconciliation]
ledger path: /Users/ccomma/.agents/skill-candidates/CANDIDATES.md
candidate title: High-breadth skill missing explicit consumption guardrails
reconciliation reason: symptom-shape-changed
note: 本地修复改变了具体的症状形态，之后按原始问题做匹配可能不太可靠
```

### 3. Governance Escalation

```text
[governance escalation]
proposed durable fix locus: skill-maintain
escalation reason: shared-owner-directly-touched
concrete trigger issue: 当前的修复即将修改共享的维护规则，却没有已有的候选上下文
note: 在这次升级获得新的候选判断之前，暂停直接的治理编辑
```
