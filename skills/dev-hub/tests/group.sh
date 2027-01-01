#!/bin/bash
# dev-hub 项目分组功能的用例：parent / relations / 目录不存在提醒 / env which 回落提示
# 用法：bash tests/group.sh [技能目录]   （全程用临时注册表，不碰 ~/.agents/env）
set -u
SKILL="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
# macOS 的 sed -i 要带一个空串参数
sedi() { if sed --version >/dev/null 2>&1; then sed -i "$@"; else /usr/bin/sed -i '' "$@"; fi; }
CLI="$SKILL/scripts/env"
T="$(mktemp -d "${TMPDIR:-/tmp}/devhub-case.XXXXXX")"
export ENV_REG_ROOT="$T/reg"
pass=0; fail=0

# mk <key> <purpose> <repo> [parent行] [relations文本]
mk() {
  local key="$1" purpose="$2" repo="$3" parent="${4:-}" rel="${5:-}"
  local f="$ENV_REG_ROOT/projects/$key.yaml"
  mkdir -p "$ENV_REG_ROOT/projects"
  { echo "key: $key"; echo "purpose: $purpose"; echo "repo: $repo"
    [ -n "$parent" ] && { echo; echo "$parent"; }
    [ -n "$rel" ] && { echo; printf '%s\n' "$rel"; }
  } >"$f"
  grep -q "^  $key:" "$ENV_REG_ROOT/index.yaml" || printf '  %s:\n    file: projects/%s.yaml\n    purpose: %s\n' "$key" "$key" "$purpose" >>"$ENV_REG_ROOT/index.yaml"
}

t() {
  local name="$1" pattern="$2"; shift 2
  local out rc
  out="$("$@" 2>&1)"; rc=$?
  if printf '%s\n%s' "$out" "$rc" | grep -qE -- "$pattern"; then
    pass=$((pass + 1)); echo "  ok   $name"
  else
    fail=$((fail + 1)); echo "  FAIL $name"; echo "       期望匹配: $pattern"; printf '%s\n' "$out" | sed 's/^/       实际: /'; echo "       实际退出码: $rc"
  fi
}
# 所有命令都经 bash 调用 CLI：技能管理工具重新安装技能后，文件的可执行位会丢
env_cli() { bash "$CLI" "$@"; }
no() { local name="$1" pattern="$2"; shift 2; t "$name（不应出现）" "^$(( 999 - 999 ))\$" "true"; } # 占位，不使用

env_cli check >/dev/null || { echo "空注册表都不通过："; env_cli check; exit 1; }

mkdir -p "$T/code/grp/child" "$T/code/grp/other" "$T/code/app/src" "$T/elsewhere"
env_cli init grp --repo "$T/code/grp" --purpose "示例系统群" >/dev/null
env_cli init child --repo "$T/code/grp/child" --purpose "示例子系统" --parent grp >/dev/null
env_cli init app --repo "$T/code/app" --purpose "独立项目" --with relations >/dev/null
env_cli init child --with relations >/dev/null
sedi 's/^  - project: 未核实$/  - project: app/; s/^    type: 未核实$/    type: 依赖/' "$ENV_REG_ROOT/projects/child.yaml" "$ENV_REG_ROOT/projects/app.yaml"
sedi 's/^  - project: app$/  - project: child/; s/^    type: 依赖$/    type: 建在它之上/' "$ENV_REG_ROOT/projects/app.yaml"

t "init --parent 写进项目文件" "^parent: grp$" grep '^parent:' "$ENV_REG_ROOT/projects/child.yaml"
t "parent 排在 repo 之后、relations 之前" '^repo parent relations $' awk '/^(repo|parent|repos|relations):/{sub(":", "", $1); printf "%s ", $1} END{print ""}' "$ENV_REG_ROOT/projects/child.yaml"
t "已有所属系统群时 --parent 拒绝修改" '已有|请直接编辑' env_cli init child --parent app
in_copy() { # in_copy <sed 表达式> <项目>：在注册表的副本里改这个项目的文件，再跑 env check
  local re="$1" p="$2"
  rm -rf "$T/reg2"; cp -R "$ENV_REG_ROOT" "$T/reg2"
  sedi "$re" "$T/reg2/projects/$p.yaml"
  ENV_REG_ROOT="$T/reg2" env_cli check "$p"
}
t "parent 指向没登记的项目" 'parent 指向的 nope 没有登记' in_copy 's/^parent: grp/parent: nope/' child
t "parent 指向自己" 'parent 不能指向自己' in_copy 's/^parent: grp/parent: child/' child
t "关系指向没登记的项目" 'relations 第 1 条 关联的 nope 没有登记' in_copy 's/^  - project: app$/  - project: nope/' child
t "关系指向自己" 'relations 第 1 条 不能关联自己' in_copy 's/^  - project: app$/  - project: child/' child
t "关系条目多出键" 'relations 第 1 条 的键应依次为 project、type' in_copy 's/^    type: 依赖$/    type: 依赖\n    note: x/' child
t "关系清单不是列表" 'relations 必须是列表' in_copy 's/^relations:.*/relations: { project: app }/; /^  - project/d; /^    type:/d' child

# 成环：a → b → a
mk cyc-a "环 A" "$T/code/app" "parent: cyc-b" ""
mk cyc-b "环 B" "$T/code/app" "parent: cyc-a" ""
t "parent 成环" 'parent 成环：cyc-a → cyc-b → cyc-a' env_cli check
sedi 's/^parent: cyc-a$/# parent: cyc-a/' "$ENV_REG_ROOT/projects/cyc-b.yaml"

# 目录不存在
mk ghost "没 clone 的项目" "$T/code/ghost" "" "repos:
  - name: ghost-web
    path: $T/code/ghost/web
    remote: 未核实
    verified: 未核实
    verify: 未核实"
t "主代码库目录不存在时提醒" '提醒：repo 目录不存在：.*没 clone|提醒：repo 目录不存在' env_cli check ghost
t "代码库目录不存在时提醒 clone" "提醒：repos 第 1 个代码库 ghost-web 的目录不存在.*clone" env_cli check ghost
t "目录不存在只是提醒，不算不合规" '^0$' env_cli check ghost
mk nodir "没有独立目录的系统群" "不适用" "" ""
t "repo 写不适用时不报目录不存在" '通过] nodir.yaml' env_cli check nodir
t "repo 写不适用时没有目录提醒" '^$' sh -c 'bash "$1" check nodir 2>&1 | grep "目录不存在"; true' sh "$CLI"

# env which
t "已登记项目输出 key" '^child$' env_cli which "$T/code/grp/child"
t "已登记项目显示所属系统群" '\[env\] 所属系统群: grp' env_cli which "$T/code/grp/child"
t "已登记项目显示关系（正向）" '\[env\] 关系: 本项目 → app：依赖' env_cli which "$T/code/grp/child"
t "已登记项目显示关系（反向）" 'app → 本项目：建在它之上' env_cli which "$T/code/grp/child"
t "系统群本身" '^grp$' env_cli which "$T/code/grp"
t "独立项目显示无所属系统群" '所属系统群: 无' env_cli which "$T/code/app"
t "项目子目录仍认出项目" '^app$' env_cli which "$T/code/app/src"
t "系统群下未登记的目录：退出码 1" '^1$' env_cli which "$T/code/grp/other"
t "系统群下未登记的目录：提示" '当前目录没有登记项目.*属于系统群 grp.*还没有登记' env_cli which "$T/code/grp/other"
t "系统群下未登记的目录：给出登记命令" "env init <项目> --purpose <用途> --parent grp" env_cli which "$T/code/grp/other"
t "无关目录仍提示未登记" '当前目录没有登记项目' env_cli which "$T/elsewhere"
t "无关目录不提示系统群" '没有登记项目' env_cli which "$T/elsewhere"
t "多层系统群：由近到远" '所属系统群: grp' env_cli which "$T/code/grp/child"
mk skeleton "关系骨架没填" "$T/elsewhere" "" "relations:
  - project: 未核实
    type: 未核实"
t "关系骨架没填时不显示关系" '\[env\] 关系: 无' env_cli which "$T/elsewhere"

# 技能被重新安装后文件可能没有可执行位：一律用 bash 调用，不依赖可执行位
rm -rf "$T/skill-noexec"; cp -R "$SKILL" "$T/skill-noexec"
find "$T/skill-noexec" -type f -exec chmod a-x {} +
t "去掉全部可执行位后 env which 仍可用" '^child$' bash "$T/skill-noexec/scripts/env" which "$T/code/grp/child"
t "去掉全部可执行位后 env init 仍可用" '^0$' mkdir -p "$T/code/late"
env_cli init late --repo "$T/code/late" --purpose "后登记的项目" --parent grp

# L0 Playbook 与 L1 注册表脚本的结构、缺 verified 拦截与过期标待复核检查
mkdir -p "$ENV_REG_ROOT/playbooks" "$ENV_REG_ROOT/scripts"
cat > "$ENV_REG_ROOT/playbooks/sample-pb.md" <<'EOF'
---
key: sample-pb
purpose: 示例高频排障手册
scope: app（只读排查）
entries:
  - id: err-sample
    title: 示例错误码排查
    stale_when: 权限表结构或错误码枚举变更
    verified: 2027-01-01
    verify: 'echo ok'
blind_spots:
  - id: ext-kyc-gap
    problem: 外部渠道侧审核明细未落库
    needed_capability: 外部渠道只读状态查询接口
    verified: 2027-01-01
    verify: 'echo ok'
preferred_paths:
  - id: db-over-ui
    trigger_fact: 使用远程桌面后台页面查询已落库的权限或订单表
    preferred_path: 优先使用只读脚本直连备库查询
    verified: 2027-01-01
    verify: 'echo ok'
---
# 示例手册正文
EOF

cat > "$ENV_REG_ROOT/scripts/sample_ro.py" <<'EOF'
#!/usr/bin/env python3
# key: sample_ro
# purpose: 示例只读查库脚本
# scope: app（只读查询）
# verified: 2027-01-01
# verify: 'python3 --version'
print("ok")
EOF

t "合规 Playbook 与注册表脚本通过 env check" '\[通过\] sample-pb\.md' env_cli check
t "env check 汇总包含 Playbook 与脚本数量" '1 个 Playbook、1 个注册表脚本符合规范' env_cli check

rm -rf "$T/reg-pb-bad"; cp -R "$ENV_REG_ROOT" "$T/reg-pb-bad"
sedi '/verified: 2027-01-01/d' "$T/reg-pb-bad/playbooks/sample-pb.md"
t "Playbook 条目缺 verified 被 env check 拦截" '\[不合规\] sample-pb\.md' sh -c 'ENV_REG_ROOT="$1" bash "$2" check' sh "$T/reg-pb-bad" "$CLI"

rm -rf "$T/reg-pb-stale"; cp -R "$ENV_REG_ROOT" "$T/reg-pb-stale"
sedi 's/verified: 2027-01-01/verified: 2026-01-01/' "$T/reg-pb-stale/playbooks/sample-pb.md"
t "过期 Playbook 条目被标为待复核提醒" '待复核' sh -c 'ENV_REG_ROOT="$1" bash "$2" check' sh "$T/reg-pb-stale" "$CLI"

# Phase 1：flow plan 按 --env 精确判定分环境就绪/未登记 + 自动挂载匹配项目的 L0 Playbook + C/US-ASCII 编码自愈
mkdir -p "$ENV_REG_ROOT/sources" "$ENV_REG_ROOT/flows"
cat > "$ENV_REG_ROOT/sources/mockdb.yaml" <<'EOF'
key: mockdb
purpose: 测试分环境只读查库来源
project_fields: [host, port, database, account, password_cmd, envs]
access:
  entry: 由项目 db 段分环境登记
  credentials: 只登记取用命令
operations:
  - name: query
    desc: 只读查库
    effect: read
    invoke: command
    run: echo query <项目> <环境>
    params: [项目, 环境]
    optional: no
facts: {}
verified: 2027-01-01
verify: 'echo ok'
EOF

cat > "$ENV_REG_ROOT/flows/db-ro.yaml" <<'EOF'
key: db-ro
purpose: 验证分环境只读查库与关联 Playbook 提示
steps:
  - name: 优先只读查库
    uses: mockdb.query
    with: { 项目: app, 环境: prod }
    optional: yes
  - name: 人工复核结论
    manual: 回显已证实与待确认事项
verified: 2027-01-01
verify: 'echo ok'
EOF

cat >> "$ENV_REG_ROOT/projects/app.yaml" <<'EOF'

deploy:
  mode: command
  label: 中文发布说明
  plan_cmd: echo "计划：${ENV_T_label}"
  run_cmd: echo "执行：${ENV_T_label}"
  verified: 2027-01-01
  verify: 'echo ok'

db:
  platform: mockdb
  database: default_db
  envs:
    dev:
      host: 127.0.0.1
      port: 4000
      account: dev_ro
      password_cmd: echo fake
    prod:
      host: 127.0.0.2
      port: 4000
      account: prod_ro
      password_cmd: echo fake
      database: prod_db
      verified: 2027-01-01
      verify: 'echo ok'
  verified: 未核实
  verify: 未核实
EOF

sedi 's/^scope: app（只读排查）$/scope: app（prod 只读排查）/' "$ENV_REG_ROOT/playbooks/sample-pb.md"

t "分环境 prod 已独立核实时 flow plan 判定就绪而非跳过" '优先只读查库［mockdb\.query］就绪' env_cli flow plan db-ro app --env prod
t "分环境 dev 继承顶层未核实时 flow plan 不误判就绪" '有值未核实.*可选操作，这次跳过' env_cli flow plan db-ro app --env dev
t "分环境 test 未登记时 flow plan 识别未登记该环境" '没有登记 test 环境' env_cli flow plan db-ro app --env test
t "flow plan 自动挂载匹配项目与环境的 Playbook 更优路径和盲区" '关联 Playbook.*sample-pb.*db-over-ui.*ext-kyc-gap' sh -c 'bash "$1" flow plan db-ro app --env prod | tr "\n" " "' sh "$CLI"
t "flow plan 不向不匹配的环境误挂载 prod Playbook" '^$' sh -c 'bash "$1" flow plan db-ro app --env dev | grep "sample-pb"; true' sh "$CLI"
t "LC_ALL=C 非交互环境下含中文模板渲染不报编码错误" '计划：中文发布说明' sh -c 'LC_ALL=C LANG=C bash "$1" deploy app --env dev' sh "$CLI"

rm -rf "$T"
echo "通过 $pass 个，失败 $fail 个"
[ "$fail" -eq 0 ]
