---
name: dev-hub
description: 项目、环境与流程的连接入口，环境事实先查本地注册表。当需要发现、访问或登记外部来源和共享服务，按需加载 API Key，或联调、部署、发布、查日志、查配置、连数据库、查看环境及定义或运行跨平台流程时使用。纯本地开发由对应开发技能处理。
---

# dev-hub：把项目、环境、来源和流程连起来

服务器、部署目标、页面入口、日志与配置平台、数据库入口、凭证取用方式，这些环境事实只存在本地注册表 `~/.agents/env/`：不进项目仓库，不靠对话记忆，也不限定用哪一家的平台。本 skill 只做一件事——定流程、串流程：把「项目 × 环境」和流程连起来，列出某条流程在某项目上的每一步用哪个来源的哪个操作、调用哪个技能、在哪里等用户。**来源**指项目之外的一切（日志平台、配置中心、数据库、发布系统、禅道、GitLab、本地代码……），也就是早先版本里说的「平台」。能力本身一律在外部（来源或其他技能），本 skill 不实现任何能力。

- **触发**：见上方 description。
- **第一步**：访问共享服务时先运行 `env source list`；处理项目环境时在项目目录运行 `env which`。`env` 即 `~/.agents/skills/dev-hub/scripts/env`，调用时一律写成 `bash ~/.agents/skills/dev-hub/scripts/env <子命令>`，确保技能重新安装并丢失执行位后仍可用。`env which` 的标准错误会提示所属系统群或项目登记缺口。
- **最强**：事实只有一处，每条带 `verified`（核实日期）和 `verify`（核实命令），标「未核实」的值 CLI 会拒绝使用。注册表分两部分——来源清单（`sources/`，登记项目之外的一切：日志、配置中心、数据库、发布系统、禅道、GitLab、本地代码）和流程配方（`flows/`，用来源的操作、技能和人工操作拼出来），环境无关的步骤和环境相关的步骤可以排在同一条流程里；CLI 不内置任何来源的操作清单，接入一个来源就写一个来源文件，换一套日志平台或发布系统只改注册表。
- **不是本 skill**：不实现任何能力——查日志、部署、造数交给来源上的操作，测试、调试等交给对应的技能，本 skill 只负责把它们排进流程；不代替 devflow（那是另一套开发流程）；保存或恢复会话上下文交给 session-handoff；造数工厂的收银台链路交给该项目内的技能；在代码里定位缺陷根因交给调试类技能，本 skill 只负责把日志取回来。

`~/.agents/env` 还不存在时（例如新电脑第一次用），任何 `env` 命令都会先建好一个空的注册表，然后按「登记新项目」一节登记当前项目；以前登记过的事实要从备份里恢复，备份方式由用户决定。技能包自带 `catalog/`：`catalog/capabilities/` 是能力安装配方，`catalog/sources/` 是来源模板，`catalog/flows/` 是通用流程模板；本机没有对应文件时 `env flow list/plan` 会回落到内置流程，`env source list` 和 `env doctor` 会列出内置来源模板，新电脑不靠对话记忆也能知道有哪些已有能力、来源和流程。

## 新电脑、新 agent 接入顺序

1. 运行 `env doctor`，看本机还缺什么来源、流程、能力、定时任务绑定。
2. 缺能力时运行 `env capability list` 找配方，再运行 `env capability install <key>`；按输出的步骤在当前会话执行：需要 `skill` 的就调用对应技能，需要 `command` 的就在本机执行，需要登录的让用户在浏览器完成，不要收集密码或 token。完成后运行输出里的验证命令，并运行 `env check`。通知渠道（飞书 `lark`、微信 `weixin`）也是来源，同样用 `env capability install` 取安装和登录引导；飞书要把本人的 open_id 登记进来源文件。
3. 用户根据自己的域登记项目：`env init <项目> --repo <目录> --purpose <用途>`，再按需补环境事实段。
4. 用 `env flow plan <流程> <项目> --env <环境>` 检查缺口，按提示补来源或能力；全部就绪后再执行流程或添加定时任务。

能力配方由技能目录维护；内置目录没有的能力，按「遇到没有现成流程的场景」探查后，用 `env source init` 登记来源，并可作为新的 `catalog/capabilities/<key>.yaml` 沉淀（改内置目录前先看交接文档）。

## 发现和访问共享来源

1. 用 `env source list` 按用途找来源，用 `env source show <key>` 查看入口、操作、执行方式和凭证声明。共享来源可直接发现和访问，无需登记当前项目。标为内置模板的来源要先在本机登记并核实。
2. 按操作的 `invoke` 使用已登记命令或加载指定 skill。skill 负责接口、参数和结果解释。若来源声明了结构化凭证，把实际请求命令放在 `env source exec <key> -- <命令> [参数...]` 后执行。
3. 新增需要 API Key 的来源时，在 `access.credentials` 写环境变量与钥匙串引用，运行 `env check`，再从未预置该凭证的会话按本节完成一次只读验证。

```yaml
access:
  entry: https://api.example.invalid
  credentials:
    SERVICE_API_KEY:
      kind: macos-keychain
      service: dev-hub.example
```

`source list` 和 `source show` 只读注册表。`source exec` 优先使用已显式传入的环境变量，否则读取当前 macOS 用户钥匙串里的对应条目，凭证只注入本次命令及其子进程。远程运行时按同名环境变量配置凭证。旧的文字型 `credentials` 仍由原来的工具或登录流程处理。

## 一路做完再汇报：只在底线上停

全部流程（交互会话和定时运行同一标准）默认一路做完再统一汇报：分析、改代码、测试、提交、推送、代码审查、部署、复核、回写或转派按流程连续做完，不逐项等确认；每个有副作用的步骤做之前先回显「目标来自哪个文件哪一条」。只在下面两种情况停下等用户：

1. **命中暂停底线**：`~/.agents/env/index.yaml` 的 `policy.pause`（七条，只写在这一处，条目以那里为准）。流程文件里的人工步骤和 `confirm: yes` 的步骤是流程自己加的暂停点，同样要停。
2. **运行失败**：单元测试、代码审查、构建、部署、自动复核不通过，一律停下；同一次运行不自动重试，已推送的提交不自动回滚，失败证据写进汇报。

除底线外，AI 另按 `policy.rules` 里的信号判断要不要多停，只能多停、不能低于底线，拿不准就停。

**注册表和流程里已经写明的事实，不再问用户。** 入口地址、堡垒机与远程桌面地址、账号、窗口标识、坐标换算、索引名、查询写法、操作顺序，流程文件、来源文件或项目文件里写了就照着做：先用 `env flow plan`、`env source show <key>`、`env show <项目> <路径>` 查，查不到再问。停下来问用户只限两类——用户本人必须提供的东西（验证码、登录授权、密码输入），以及命中 `policy.pause` 或流程里的人工步骤。人工步骤如果只是「打开某个已登记入口」，自己按登记的地址打开，不要把入口地址和账号再问一遍。

**取证没做成，就写「未验证」，不猜。** 流程里的取证步骤（查日志、查库、读配置、远程桌面操作）没做成时，结论里把这一项标成「未验证」，并写清卡在哪一步、试过什么；已证实的部分和没拿到证据的推测分开写，不用「应该是」「大概率」代替证据。

停下之后：

- 停下的条目不阻塞同一次运行里的其他条目，全部跑完后统一汇报；汇报里对每个处理过的条目写明停或没停、依据是哪一条。
- 停下时已经写了代码的，把改动存成补丁并还原工作区（只还原这次改动过的文件）；用户确认后从补丁继续，不重复实现。补丁和等确认的记录放在哪里，由具体流程写明（定时处理 Bug 的流程见 `flows/fix-bug-all.yaml`）。
- 定时运行的结果通知走飞书来源 `lark`（`sources/lark.yaml`）：发送前用 `lark.whoami` 核对登记的 open_id，核对不上就不发。微信来源 `weixin` 是可选渠道，只发「等你确认」「失败」两类提醒，没安装或没登录时跳过，并在汇报里写「微信未发送」。交互会话不发送。

## 定时自动执行（原生定时）

定时任务声明放 `~/.agents/env/schedules/<key>.yaml`，本机原生定时任务 ID 放 `schedules/.state/<key>.json`；声明可移植，ID 属于本机。CLI 不能直接调用原生定时工具，必须由 agent 按下面的顺序操作：

1. 交互会话里用 `env schedule add <key> --flow ... --project ... --env ... --cron ... --timezone ... --unattended ...` 创建声明；随后把 `env flow plan` 的步骤、写操作和环境回显给用户确认一次，因为创建后运行时不再逐次确认。
2. `env schedule prompt <key>` 生成 `message`，不要自己改写时间或时区进去；原生定时工具按以下固定映射创建：
   - `name`: `[dev-hub] <key>`
   - `cron_expression` / `timezone`: 取声明里的 `cron` / `timezone`
   - `message`: 取 `env schedule prompt <key>` 的输出
   - `reuse_session`: `0`（每次新会话执行）
   - `notify_trae_bot`: `1`（结果通知用户）
3. 创建成功后运行 `env schedule bind <key> <native_id>`，把返回的任务 ID 记录到本机。
4. 新电脑或新 agent：先 `env schedule plan-sync`，按输出的 `[create]` / `[pause]` / `[check]` 调用原生定时的对应动作，再 `env schedule bind` 记录新的本机 ID。禁用声明用 `env schedule remove` 或 `env schedule add --disabled`，删除原生任务必须用原生工具的 delete。
5. 无人值守规则：
   - `allow-write` 表示用户在创建定时任务时已预先授权流程里的读写步骤；运行方式和交互会话相同（见「一路做完再汇报」）：一路做完再统一汇报，只在命中 `policy.pause`、走到流程里的人工步骤、运行失败或需要超出流程范围的判断时停下；停下的条目不阻塞其他条目，把证据和待处理事项写进最终汇报。
   - 生产环境（`prod` / `production` / `prd`）禁止自动写操作；`env schedule add/check` 会拒绝生产环境的 `allow-write`，`prompt` 也会再次声明。
   - 定时运行期间禁止创建或复制其他定时任务；同一任务不重入，写操作前按流程做幂等回查；失败不要强行回写成功状态。
   - `env schedule status` 只反映本机绑定记录，实际原生任务状态用原生定时的 list/get 核对。

## CLI

目标一律从注册表读取。

| 命令 | 用途 |
|---|---|
| `env which [目录]` | 按目录找所属项目 key（标准输出只有 key）；所属系统群、关系，以及没登记时的提示在标准错误里 |
| `env list` | 列出全部项目 |
| `env init <项目> [--repo 目录] [--purpose 用途] [--parent 系统群key] [--with logs,db,relations]` | 新建项目文件并登记到 `index.yaml`；`--parent` 标上所属系统群（已有的项目也可以补标）；`--with` 在已有文件里补上指定段的骨架，已有的内容不动 |
| `env check [项目]` | 按 `schema.yaml` 校验项目文件；不写项目名时连同 `index.yaml`、来源文件（`sources/`）、流程文件（`flows/`）、定时任务（`schedules/`）以及本机存在的 `playbooks/*.md`（YAML frontmatter，含条目核实日期/失效条件、已知盲区、带触发事实的已知更优路径）与 `scripts/*.{py,sh}`（文件头核实元数据）一起做结构与过期（`stale_days` 标待复核）校验，绝不自动执行 `verify` 命令；含公司专属事实的 playbook 与脚本只留本机注册表，不推入共享技能仓库 |
| `env source list` / `env source show <key>` / `env source init <key> --purpose <用途>` | 列出来源、查看入口和操作、按骨架新建来源 |
| `env source exec <key> -- <命令> [参数...]` | 加载已登记来源的结构化凭证，运行本次命令并返回它的退出码 |
| `env flow list` / `env flow init <key> --purpose <用途>` | 列出流程配方；按骨架新建一个流程文件 |
| `env flow plan <流程> <项目> [--env dev]` | 逐步检查流程在这个项目上能不能做，只列计划、不执行：按 `--env` 精确校验分环境段落（`envs.<环境>` 是否已登记及该环境或段级 `verified` 是否已核实），自动列出匹配该项目与环境 `scope` 的本机 `playbooks/*.md`（含已知更优路径、已知盲区及超期 `待复核` 提醒）；引用操作的步骤列出用哪个来源、执行什么命令或由谁完成、是否要先等用户确认，没绑定来源的步骤列出缺什么，技能步骤列出调用哪个技能、传什么参数，人工步骤列出在哪里等用户；标为可选的步骤没绑定时跳过；必需步骤全部就绪时退出码为 0 |
| `env doctor` | 检查注册表概况：本机登记的项目/来源/流程/定时任务数量、内置能力及检测状态、本机缺少的来源模板和流程模板、定时任务绑定状态；新电脑或新会话先跑它 |
| `env capability list` / `env capability show <key>` / `env capability install <key>` | 查看内置能力配方；`install` 会检查 detect、在本机没有时从内置模板补齐来源文件，并输出 agent 在当前会话按序执行的安装/登录步骤和验证命令 |
| `env schedule add <key> --flow <流程> --project <项目> --env <环境> --cron "<5段cron>" --timezone <时区> --unattended <策略> [--purpose <用途>] [--params k=v,...] [--disabled]` | 新建定时任务声明（`schedules/<key>.yaml`）；`unattended` 为 `notify-only` / `read-only` / `allow-write`，生产环境禁止 `allow-write` |
| `env schedule list` / `env schedule show <key>` / `env schedule check [key]` / `env schedule remove <key>` | 查看、校验、删除定时任务声明；`env check` 会自动校验全部定时任务 |
| `env schedule prompt <key>` | 生成交给原生定时任务的 `message`（不含时间和时区）；`allow-write` 会写明预授权读写步骤和运行方式（一路做完再汇报、只在底线上停） |
| `env schedule bind <key> <native_id>` / `env schedule unbind <key>` / `env schedule plan-sync` / `env schedule status` | 记录或移除本机原生定时任务 ID；输出 create/update/pause 的同步计划；查看已启用和绑定状态 |
| `env db <项目> [--env dev\|test] '<只读 SQL>'` | 用项目 `db` 段登记的地址、账号和密码取用命令查库，只允许 `SELECT` / `SHOW` / `DESCRIBE` / `EXPLAIN`；项目按环境登记地址（`db.envs.<环境>`）时必须带 `--env` |
| `env db <项目> --env <环境> --confirm '<SQL>'` | 写库；调用前必须已向用户回显目标和 SQL；写库命中 `policy.pause`，要先得到用户确认（dev、test 上约定的造数改数据除外） |
| `env show <项目> [点号路径]` | 打印项目注册表原文，或某一条的值 |
| `env open <项目> [--launch]` | 入口地址与登录方式；`--launch` 用浏览器打开 |
| `env logs <项目> [--env dev\|test] [--minutes 30] [--limit 200] [--pretty] [--all-services] '<查询条件>'` | 查平台日志；`--env` 不写时默认查 test，要查 dev 必须显式传；流过滤和按服务过滤（`logs.platform.per_service`，已核实时）由 CLI 自动带上，`--all-services` 取消按服务过滤。查询条件用日志平台自己的语法写（VictoriaLogs 例如 `level:error`），`'*'` 表示全部；最多返回 `--limit` 条，条数等于上限说明被截断了 |
| `env logs <项目> --self` | 查项目自身日志；只对登记了 `logs.local.files` 的项目可用 |
| `env health <项目>` | 依次执行登记的健康检查 |
| `env deploy <项目> [--env dev] [--repo <代码库名>] [--confirm]` | 回显部署计划；加 `--confirm` 才真正执行；部署的是本地仓库当前分支的提交，按环境区分的部署方式必须带 `--env`；项目有多个可部署的代码库、要部署的不是主代码库时，用 `--repo` 指定代码库清单（`repos`）里的名称 |

## 换一套来源时：只改注册表，不改 CLI

CLI 只做三件事——读注册表、把模板里的 `{{name}}` 换成注册表里的值、执行。来源之间的差异全部写在注册表里：

- **日志**：由 `logs.platform.kind` 决定。`VictoriaLogs` 是内置适配器；其他平台写 `kind: command`，把查询命令写进 `cmd`（字符串，或按环境写的 `dev:` / `test:` 映射）。模板里可用 `{{env}}` `{{minutes}}` `{{limit}}` `{{query}}` `{{start}}` `{{end}}` `{{project}}` `{{repo}}`，以及 `logs.platform` 下的其他字段（例如按环境写的入口 `entry`、取令牌的 `credentials`）。
- **发布**：公共发布系统登记在来源清单里（Zadig 是 `sources/zadig.yaml`，命令模板写在它的 `facts` 里），项目的 `deploy` 段写 `platform: <key>` 和项目自己的取值。项目自己专用的发布方式把 `mode` 写成 `command`，在 `deploy` 下直接写 `plan_cmd`（只读，回显将要发生什么）和 `run_cmd`（执行）；本地文件同步到服务器写 `mode: file-sync`。
- **发布模板的取值**：可用 `{{project}}` `{{env}}` `{{repo}}` `{{branch}}` `{{commit}}` `{{pushed}}`，以及来源事实和 `deploy` 下的各个字段；按环境不同的值写在 `deploy.envs.<环境>` 下，会覆盖同名字段。
- **占位符只到第一层**：`{{name}}` 对应一个顶层字段；数组、哈希整段给成 JSON，要在模板里用 jq 取。
- **配置中心、健康检查**：注册表只登记入口和只读命令（`read_only`、`health.checks`），CLI 不解释。**数据库**由 `db.platform: <来源 key>` 加项目自己的地址、账号、密码取用命令组成，`env db` 负责连接。

## 铁律

1. **目标只从注册表拿。** 主机、路径、账号、分支、项目名一律用 `env show` 取，不写进命令，也不凭记忆补。
2. **「未核实」先核实再用。** CLI 报「未核实」时，先执行该条的 `verify` 核实并回写注册表，不要绕过，也不要把没核实的值改成已核实。
3. **一路做完再汇报，只在底线上停。** `~/.agents/env/index.yaml` 的 `policy` 是确认规则的唯一来源：`policy.auto` 里的直接做；命中 `policy.pause`（暂停底线）或运行失败时停下等用户确认。有副作用的动作（提交、推送、部署、写库等）执行前先说出「目标来自 `projects/<项目>.yaml` 的哪一条」，然后按 `policy.pause` 判断是否停下。流程和 AI 的判断只能比底线多停，不能低于底线；流程里的人工步骤和 `confirm: yes` 的步骤是流程自己加的暂停点。规则细节见「一路做完再汇报」。
4. **凭证只写取用方式。** 密钥文件名、钥匙串条目名、用户名可以写；密码、私钥、token 不进任何文件，也不出现在回复里。
5. **改了注册表、来源文件或 CLI 就验证。** 运行 `env check`；再重跑 `env health`、`env show`、`env logs`、`env deploy`（不带 `--confirm`）。改了来源文件里的命令模板或 CLI 时，还要用 `ruby -ryaml` 解析全部 YAML、用 `bash -n` 检查 CLI。
6. **读其他域代码前先拉最新。** 要看其他项目或其他代码库的源码（判断契约、字段、错误码、行为）时，先在该代码库执行 `git pull --ff-only` 拉取最新，再读源码下结论；本地有未提交改动或拉取冲突时停下说明。不用本地旧副本判断——2026-12-30 商服源码停在 12-14，据此误判「源码与部署不一致」，拉最新后结论相反。
7. **改代码、提交、推送、部署必须先走 `develop-change` / `ship-change`。** 同一会话内即使最初是排查或问答，只要任务切换到**改代码、提交、推送或部署**，在执行 `git commit` 或 `env deploy` 之前必须先运行 `env flow plan ship-change <项目> --env <环境>`（新需求先用 `develop-change`），严格按步骤执行 `code-self-review → commit → push → code-review → deploy`。**没有 `code-self-review` 证据和提交后双轴 `code-review` 报告，不得进入部署**；只内联看一眼 diff 不能替代技能自审与独立审查。

## 登记新项目

`env which` 报未登记时，运行 `env init <项目> --purpose <用途>`：项目名用小写字母、数字、连字符，仓库目录默认当前目录。登记后 `env which` 就能认出这个项目。

其余信息等用到时再补，不要一上来就向用户要一大堆环境信息。

**项目按什么粒度登记。** 一个业务系统（一个业务域）登记成一个项目，域内的各个服务是它的代码库，写进代码库清单（`repos`）：不要把每个服务各登记成一个项目，也不要把几个业务系统合成一个项目。

**所属系统群。** 一个系统群（例如一个大系统，下面有若干个子系统）本身也登记成一个普通项目，它的成员项目用 `parent` 指向它：`env init <项目> --purpose <用途> --parent <系统群 key>`，已登记的项目也可以用这条命令补上。不写 `parent` 就是独立项目。系统群可以有多层。一个项目只能属于一个系统群，不能指向自己，也不能成环，`env check` 会拦住这些写法。系统群没有自己的目录时，登记它的 `--repo` 写 `不适用`。

**其他关系。** 建在什么之上、替代了什么、依赖什么这类不是父子的关系，写在项目文件的关系清单 `relations` 里（`env init <项目> --with relations` 生成骨架），每条写关联哪个项目（`project`，必须是已登记的项目）和是什么关系（`type`）。`env which` 会列出所属系统群（由近到远）、本项目声明的关系，以及其他项目声明在本项目上的关系。

**`env which` 提示「属于某系统群，系统本身还没登记」时**：当前目录在某个系统群的目录下，但没有登记成项目。先用 `env show <系统群 key>` 了解这个系统群，再确认当前目录是不是一个独立的业务系统。是，就用 `env init <项目> --purpose <用途> --parent <系统群 key>` 登记；只是其中某个已登记项目的一部分，把路径加进那个项目的代码库清单。拿不准是哪一种时问用户，不要自己归类。

**文档跟着系统走。** 各系统自己的资料登记在它自己项目文件的 `docs` 段；系统群共用的资料登记在系统群的项目文件里，不重复登记到各成员项目。

**登记的目录不存在时**（`env check` 提醒「目录不存在」）：多半是用户还没把代码取到本机，也可能路径写错了。向用户确认并请用户 clone，再重跑 `env check`；不要猜一个路径填进去，不要改成别的目录，也不要删掉这条登记。还没取到本机的系统不用预先登记，用到时再处理。

**本 skill 是通用机制。** 这些规则里不写任何具体的系统名：有哪些系统群、层级和关系，只登记在注册表的项目文件里，换一台电脑、换一个团队只换注册表。

**改本 skill 之前**（`SKILL.md`、`schema.yaml`、`scripts/`）：先用 session-handoff 技能读取本 skill 的交接文档（`~/.agents/session-handoffs/dev-hub-交接.md`），里面记着已经定下的做法和被否掉的做法；没有交接文档时再新建。

一个项目可以有多个代码库。代码库清单（`repos`）里每个代码库写本地路径和对应的 GitLab 仓库，主代码库的路径写在 `repo`；部署其他代码库时用 `env deploy <项目> --repo <代码库名>`。

项目各部分的负责人（前端、后端等各是谁、禅道账号名、负责哪些代码路径）登记在项目文件的 `members` 段，用 `env init <项目> --with members` 生成骨架后填写；流程里要把 Bug 转派给其他负责人、或判断 Bug 是否由当前操作者负责时，用 `env show <项目> members` 取。

`members` 每条的键依次是 `part`（负责的部分）、`name`（姓名）、`zentao`（禅道账号名），可选写 `paths`（负责的代码路径列表，每条写成「代码库名:glob」，代码库名取项目 `repos` 里的 `name`，例如 `yijiaofei:**/property/**`、`yongyi-yjf:src/**`）。按根因文件判断责任人时：用根因文件的路径匹配 `paths`，命中哪个成员就归谁；成员的 `zentao` 等于当前禅道登录账号（`zentao auth status` 的 `data.account`）是本人负责，命中其他成员是他组负责，命中不到、命中多人或有歧义时把候选回显给用户确认，不要猜。`fix-bug` 流程按这个约定执行：先复现 Bug，再给推荐修改方案，再按根因文件判断负责人——本人负责就修改，他组或前端负责就指派并备注。

## 项目文件的格式只由 schema.yaml 规定

项目文件的顶层键、顺序和各段必备字段，只写在 `~/.agents/skills/dev-hub/schema.yaml` 这一个文件里。CLI 每次读取项目文件时都会按它校验，不合规的文件不会被使用。

- **不要手工新建项目文件，也不要手工往文件里插入新的段。** 新段用 `env init <项目> --with <段名>` 生成骨架，再把「未核实」换成核实过的值。
- **多个项目共用的来源只登记一次。** 来源事实写在 `sources/<key>.yaml`，项目文件该段只写 `platform: <key>` 和来源文件 `project_fields` 列出的键；不要在每个项目里重复写来源入口。
- **项目绑定来源有两个位置。** 内置命令（查日志、查库、部署、健康检查、打开页面）读取的来源，在该段写 `platform: <key>`；其余来源写在项目的 `sources` 段（`env init <项目> --with sources` 生成骨架），键名只能取该来源 `project_fields` 列出的键。没有 `project_fields` 也没有 `provider` 的来源是共用来源（例如禅道、本地代码、GitLab），不需要项目绑定。
- **`parent`、代码库清单 `repos`、关系清单 `relations`、成员 `members`、来源绑定 `sources` 出现没定义的键时，`env check` 不通过。**
- **环境事实段**（`entry`、`deploy`、`health`、`logs`、`config`、`db`、`api`、`credentials`、`services`、`local`）都要在段内直接写 `verified`（以 `YYYY-MM-DD` 开头）和 `verify`（可执行的核实命令）。拿不准的值写「未核实」，原因写在 `#` 注释里。
- **确定项目没有某种能力时**，整段写「不适用」并注明原因，例如 `logs: 不适用 # 纯前端，没有服务端日志`。
- **要增减顶层键或改变段落结构时**，先改 `schema.yaml`，再运行 `env check`；不要只在某个项目文件里另起一种写法。

## 来源与流程：注册表的两部分

- **第一部分：来源清单 `~/.agents/env/sources/<key>.yaml`。** 一个来源一个文件（日志、配置中心、数据库、发布、造数、禅道、GitLab、本地代码……），写与项目无关的事实。键固定、按序：`key`（标识）、`purpose`（用途）、`provider`（可选；由某个项目自己提供的来源写 `provider: <项目 key>`，例如造数工厂由 `test-center` 提供）、`project_fields`（可选；哪些键由项目提供）、访问方式 `access`（只有 `entry` 入口和 `credentials` 凭证取用方式两个键）、操作清单 `operations`、事实 `facts`（各来源特有的事实，每条带用途说明 `desc`、取值 `value` 和核实方式 `verify`；没有时写 `{}`）、`verified`（核实日期）、`verify`（核实命令）。出现没定义的键，`env check` 不通过。
- **操作清单写这个来源能做的事。** 每条操作依次写 `name`、`desc`、`effect`（`read` 只读，`write` 会改动数据，`seed` 造测试数据）、`invoke`（`command` 执行 `run` 里的命令，`skill` 调用 `skill` 里的技能，`agent` 由你自己完成）、`run`（`invoke` 为 `command` 时必写）、`skill`（`invoke` 为 `skill` 时必写）、`params`（参数名，和 `run` 里的 `<参数名>` 对应）、`optional`（项目没有绑定这个来源时是否跳过）。内置命令（查库、查日志、部署、健康检查、打开页面）也登记为对应来源上的操作，`run` 指向现有命令；本地代码来源的操作（读文件、搜索等）定义操作，实现方式写由 agent 自己完成。
- **接入新来源时先自己探查**，把能做的事分解成操作写进来源文件。第一次分解不全没关系，流程用到缺的操作时 `env flow plan` 报出来再补。
- 多个项目共用的来源登记在来源清单里，项目文件只写 `platform: <key>` 和项目自己的取值。CLI 读取时把来源的 `access`、`facts` 里的取值和项目自己的取值合并到该段的 `platform` 下，所以 `env show <项目> logs.platform.entry` 取到的是合并后的值。`env source list` 看已登记的来源。
- **第二部分：流程配方 `~/.agents/env/flows/<key>.yaml`。** 一个流程一个文件，`steps` 里每一步依次写 `name`（做什么）、类型键（`uses` / `skill` / `manual` / `flow` 四选一，见下一节），再按需写 `with`（参数）、`do`（补充说明）、`confirm`、`optional`，没有时不写。排查问题用现成的 `troubleshoot` 流程（查错误日志 → 按订单号追这笔交易的日志，或按 traceId 用 `--all-services` 查所有相关服务的日志（查询条件写 `traceId:"<traceId>"`） → 需要时读配置、只读查库）。`env flow list` 看已有流程；`env flow plan <流程> <项目> --env <环境>` 逐步检查这个流程在该项目上能不能做，并列出每一步用什么、没绑定的来源和要向用户问的问题。
- **格式同样由 `schema.yaml` 规定。** 来源文件、流程文件和定时文件的键都是固定的，出现没定义的键，`env check` 不通过。新来源用 `env source init <key> --purpose <用途>` 生成骨架（内置目录有模板时直接复制），新流程用 `env flow init <key> --purpose <用途>`；新定时任务用 `env schedule add ...`；`env check` 会连同这些文件一起校验。

## 流程的步骤

`env flow plan` 只把计划列出来，不执行任何一步；流程由你按 `steps` 的顺序执行。

| 步骤 | 类型键的写法 | 怎么执行 |
|---|---|---|
| 引用来源的操作 | `uses: <来源 key>.<操作名>` | 按 `env flow plan` 打印的执行方式做：`invoke: command` 运行打印的命令，参数取 `with` 里的值；`invoke: skill` 调用该技能；`invoke: agent` 按操作的说明自己完成 |
| 调用技能 | `skill: <技能名>` | 用 Skill 工具调用该技能，把 `with` 里的参数传给它（没有参数时不写 `with`） |
| 人工步骤 | `manual: <让用户做什么或确认什么>` | 流程自己加的暂停点：走到这里停下，把前面的结果回显给用户，等用户完成或确认后再继续；定时运行时只停当前条目，不阻塞其他条目 |
| 子流程步骤 | `flow: <流程 key>` | 把子流程的步骤按顺序展开在这一步下面执行 |

- 环境无关的步骤（单元测试、代码审查等）和环境相关的步骤（查日志、部署）可以排在同一条流程里。
- 传参数：引用操作和调用技能的写法相同，都在步骤里写 `with: { 参数名: 值 }`；引用操作时参数名必须是该操作 `params` 里列出的。值可以指向前面的结果，例如 Bug 号写「来自第 1 步取到的 Bug」。
- 每步可以用 `do` 写补充说明，但不再重复写命令，命令只写在来源文件的操作里。
- 技能步骤只写技能名和参数，不复制技能内容。该用哪个技能先看本会话可用的技能列表，有合适的直接用；没有合适的再向用户确认是否另写一个。
- **Git 提交和推送是基础执行操作，不依赖提交类 skill。** 流程用本地代码来源 `local-code.commit` 直接暂存并提交，推送用登记的来源（如 `gitlab.push`）。提交代码或测试改动前必须完成 `code-self-review`，自审证据须对应本次实际 diff（回读范围、结论和验证结果）；改动后必须重新自审变更部分，测试或语法检查不能替代自审。跨会话提交时先核对原执行者的自审证据；缺失则回读待提交的本次任务改动并补审，无法区分他人改动时停下。纯文档变更无需代码自审。禁止跳过 Git hooks。
- 环境事实（仓库路径、环境名、目标地址）仍按铁律 1 用 `env show` 取，不写进流程文件。
- 流程可以调用流程：`flow` 指向另一个流程，`env flow plan` 会把子流程的步骤展开列出（步骤号形如 `2.1.`）。发现问题的流程和修复问题的流程分开写，修复流程的最后用子流程步骤重新验证，需要时再用一个更大的流程把它们串起来。流程不能调用自己，两个流程也不能互相调用，`env check` 会把循环调用报出来。
- **确认规则跟着操作走。** `effect: write` 的操作在计划里标「有副作用」，执行前先回显目标来源，是否停下按铁律 3 用 `index.yaml` 的 `policy.pause` 判断；流程只能多停（`confirm: yes`），不能低于底线。`effect: seed`（造测试数据，在 dev、test 上可以直接做）不自动要求停下。技能步骤必写 `confirm`（`yes` 表示这一步无论是否命中底线都要停下等用户确认；`no` 表示按 `policy.pause` 判断）；引用操作的步骤 `confirm` 只能写 `yes`；人工步骤和子流程步骤不写 `confirm`。
- **`optional: yes`**：技能步骤表示本会话没有这个技能时跳过；引用操作的步骤表示这个操作在本流程里需要时才做，项目没有绑定来源时跳过（操作自己标了 `optional: yes` 的，在所有流程里都是这样）。人工步骤和子流程步骤不写 `optional`。

## 建流程的规则

用户简单描述了要做的事，先按四项反问，问清楚再生成流程：

1. 什么时候用；
2. 需要用户提供什么（Bug 号、环境名等）；
3. 每一步做什么（每一步要能落到一个来源的操作、一个技能、一次人工确认或另一条流程上）；
4. 在哪里停下来等用户：只在命中 `policy.pause`、运行失败或流程自己要停的地方写人工步骤，不逐项等确认。

四项齐了才生成流程，并且必须在一个真实项目上跑过 `env flow plan`，把结果给用户看，才算建好。

## 遇到没有现成流程的场景

排查问题、部署有现成的流程；自动化测试、造数改数、验证某个业务流程这类新场景，按下面的顺序把流程拼出来：

1. `env flow list` 看有没有现成流程。排查问题直接用 `troubleshoot`；有，就运行 `env flow plan <流程> <项目> --env <环境>`，按下面的第 4、5 步处理计划里列出的缺口（标为可选而跳过的步骤不用补，用到时再登记），然后照 `steps` 执行。
2. 没有现成流程时，按「建流程的规则」问清四项，再把要做的事拆成步骤，每一步对应一个来源的操作（`env source list` 里某个来源的某个操作）、一个技能、一次人工操作或另一个已有流程。
3. 运行 `env check <项目>`，看哪些来源已经绑定、哪些值还没核实。已绑定的，用 `env show` 取目标后直接执行。
4. 缺的先自己探查，只用已登记的只读入口（例如 `config.platform.read_only`、`api.read_only`、`env db`），不改任何东西。例：项目没有登记数据库时，用配置中心读它的配置，找 `spring.datasource.url`、`username`、`password` 这几项，把地址、端口、库名、账号名登记进 `db` 段，`password_cmd` 写一条能输出密码的只读取用命令，密码本身不登记。
5. 探查不出来的，再向用户要，一次问清：这一步需要什么操作、有没有类似的来源（`env flow plan` 会把这些问题列出来）、入口是什么、凭证从哪里取。
6. 拿到答案后：新来源用 `env source init` 登记并核实；内置命令读取的来源，在项目对应段用 `env init <项目> --with <段名>` 补上骨架并写 `platform: <key>`；其余来源在项目的 `sources` 段绑定。`env check` 通过再继续。
7. 整个流程跑通后，用 `env flow init <key> --purpose <用途>` 生成骨架，把步骤按四种步骤的写法填进去，`env check` 通过、并在一个真实项目上跑过 `env flow plan` 且结果给用户看过之后，下次直接复用。项目自己特有的调用方式仍写在项目文件对应的段里（写法参考 `test-center` 的 `api.cashier_flow`）。
