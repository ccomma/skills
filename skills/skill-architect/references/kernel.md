# 内核提取与 intake

一个 job：把 skill 想法压成最小可教的核心，再决定结构。请求太模糊时先做 intake，再回来提取内核。

## 五要素（先产出这五行）

```text
内核句（Kernel sentence）：这个 skill 存在的目的是……
触发边界（Trigger boundary）：当……时触发
第一步（First move）：触发后先做……
最强项（Strongest thing）：它最强在……
不是本 skill（Not-this-skill-if）：若……则不成立，这是不对的 skill
```

## 压缩标准（每行都要过）

- 短到能快速复述
- 具体到能排除邻近 skill
- 强到弱模型能照做
- 稳到能扛住后面章节 / bundle 改动

任何一行需要一段话才说得清，说明内核还糊。

## 怎么提取

1. **定 owned job**：这个 skill 独占、邻近 skill 不该占的活是什么；什么请求 / 失败模式该触发它。
2. **定 first move**：触发后、在分支 / 菜单 / 支持组件出现之前，先做的那个具体动作。宁可一个，不要一堆选项。
3. **定 strongest thing**：比通用 prompt / 邻近 skill / 普通文档强在哪。答不清晰就先别展开结构。
4. **画负边界**：什么必须为真它才是对的 owner；为假时该去哪。
5. **压紧凑**：两行在说同一件事就再压；一行只在描述打包 / 文件布局 / 解释风格，就不是内核。

## 失败模式

- 从章节 / bundle 部件开始，内核还没说
- trigger 宽，但 strongest 还糊
- first move 其实是一堆选项的菜单
- strongest 只是「它很全面 / 结构好」
- 负边界要靠举好几个例子才说得清
- 内核只描述 `references/`、`scripts/`、报告分区这类打包

## 请求太模糊 → intake

内核没法诚实填满五行时，先 intake，只补缺的那几行，别把 intake 做成完整设计。

**快问**（请求大体清晰时一起问）：

1. 它该存在是为了做什么？
2. 没有它会怎样出错？
3. 触发后先做什么？
4. 它尤其擅长 / 应该最强在哪？
5. 什么明确该排除在外？
6. 有哪些邻近 skill 必须避开重叠？

**跳过 intake**：用户已经给了 skill 名、触发条件、owned job、边界、first move、strongest thing 时，别强制走固定选项。

intake 补满缺行后，**立刻回来提取内核**，不要从 intake 直接跳去结构展开。
