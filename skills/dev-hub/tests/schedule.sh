#!/bin/bash
# 内置能力目录、env doctor 和定时任务声明功能的用例
# 用法：bash tests/schedule.sh [技能目录]（全程用临时注册表，不碰 ~/.agents/env）
set -u
SKILL="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
CLI="$SKILL/scripts/env"
T="$(mktemp -d "${TMPDIR:-/tmp}/devhub-schedule.XXXXXX")"
export ENV_REG_ROOT="$T/reg"
pass=0; fail=0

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
env_cli() { bash "$CLI" "$@"; }

env_cli check >/dev/null || { echo "空注册表都不通过："; env_cli check; exit 1; }

# 新电脑空注册表：doctor 能看到内置能力和模板
t "doctor 列出内置能力 zentao" 'zentao.*禅道能力' env_cli doctor
t "doctor 列出内置流程模板 fix-bug" 'fix-bug.*内置模板' env_cli doctor
t "空注册表没有定时任务" '还没有登记定时任务' env_cli doctor
t "capability list 列出 zentao" 'zentao.*来源未登记' env_cli capability list

# 能力接入：补齐来源模板、输出安装/登录/验证步骤
t "capability install 补齐来源模板" '已从内置模板复制到.*sources/zentao\.yaml' env_cli capability install zentao
t "capability install 输出 skill 步骤" '调用技能 zentao-cli' env_cli capability install zentao
t "capability install 输出验证命令" 'zentao auth status --verify' env_cli capability install zentao
t "来源文件已存在时 install 不覆盖" '已登记，保留原文件不改动' env_cli capability install zentao
[ -f "$ENV_REG_ROOT/sources/zentao.yaml" ] && { pass=$((pass + 1)); echo "  ok   来源文件存在"; } || { fail=$((fail + 1)); echo "  FAIL 来源文件不存在"; }

# 通知渠道能力：飞书来源要登记本人 open_id，微信可选
t "capability list 列出 lark" 'lark.*来源未登记' env_cli capability list
t "capability install lark 输出安装引导" 'npx @larksuite/cli@latest install' env_cli capability install lark
t "capability install lark 要求登记 open_id" 'onBehalfOf\.openId' env_cli capability install lark
t "capability install weixin 输出安装和登录引导" 'x weixin login' env_cli capability install weixin
sed -i '' 's/value: 未核实/value: ou_0123456789abcdef0123456789abcdef/' "$ENV_REG_ROOT/sources/lark.yaml"
t "open_id 是标识不是密钥，env check 不报明文" '^\[通过\]' env_cli check

# 流程模板回落：本机没有 flows/，也能用内置 unit-test 生成计划
mkdir -p "$T/app"
env_cli init app --repo "$T/app" --purpose "测试项目" >/dev/null
t "flow list 能看到内置 fix-bug" 'fix-bug.*内置模板' env_cli flow list
t "flow plan 回落到内置 unit-test" '全部步骤就绪' env_cli flow plan unit-test app --env dev
t "unit-test 模板：通过即继续，失败才停" '测试没有全部通过时停下' env_cli flow plan unit-test app --env dev
t "write 操作不再一律等确认，按 policy.pause 判断" '是否停下按 index\.yaml 的 policy\.pause 判断' env_cli flow plan fix-bug app --env dev
t "fix-bug 候选提交不等于目标环境部署" '找到候选修复提交；目标环境部署未核验' env_cli flow plan fix-bug app --env dev
t "fix-bug 部署后核对运行版本才复核" '实际运行版本与最终修复提交的关联' env_cli flow plan fix-bug app --env dev

# 定时任务声明与校验
t "schedule add 创建 dev 全自动声明" '已创建定时任务声明' env_cli schedule add auto-fix --flow fix-bug --project app --env dev --cron "0 9 * * 1-5" --timezone Asia/Shanghai --unattended allow-write
t "schedule add 参数写入 yaml" 'unattended: allow-write' cat "$ENV_REG_ROOT/schedules/auto-fix.yaml"
t "schedule check 通过" '全部 1 个定时任务符合规范' env_cli schedule check
t "env check 包含定时任务校验" '全部 1 个定时任务符合规范' env_cli check
t "schedule list 显示未绑定" 'auto-fix.*未绑定' env_cli schedule list
t "schedule prompt 包含项目和环境" '项目 app.*环境 dev' env_cli schedule prompt auto-fix
t "schedule prompt 明确预授权写操作" '已预先授权的无人值守任务.*读写步骤' env_cli schedule prompt auto-fix
t "schedule prompt 明确禁止递归创建定时任务" '不要在定时任务运行期间创建或复制其他定时任务' env_cli schedule prompt auto-fix
t "schedule prompt 写明一路做完再汇报、只在底线上停" '一路做完再统一汇报，不逐项等确认.*policy\.pause.*不阻塞其他条目' sh -c 'bash "$1" schedule prompt auto-fix | tr "\n" " "' sh "$CLI"
t "schedule plan-sync 输出 create 计划" '\[create\] auto-fix.*\[dev-hub\] auto-fix.*reuse_session=0' env_cli schedule plan-sync
t "schedule bind 记录原生任务 ID" '已记录本机绑定：auto-fix → native-123' env_cli schedule bind auto-fix native-123
t "schedule status 显示已绑定" 'auto-fix.*已绑定 native-123' env_cli schedule status
t "plan-sync 已绑定后改为核对" '\[check\] auto-fix.*native-123' env_cli schedule plan-sync
t "schedule unbind 移除本机绑定" '已移除本机绑定：auto-fix' env_cli schedule unbind auto-fix
t "unbind 后声明仍保留" 'auto-fix.*未绑定' env_cli schedule status

# 生产环境边界
t "生产环境 allow-write 被拒绝" '生产环境（prod）禁止自动写操作' env_cli schedule add prod-job --flow fix-bug --project app --env prod --cron "0 9 * * *" --timezone Asia/Shanghai --unattended allow-write
t "被拒绝的声明不落盘" '^1$' test -f "$ENV_REG_ROOT/schedules/prod-job.yaml"
t "生产环境 read-only 允许" '已创建定时任务声明' env_cli schedule add prod-read --flow fix-bug --project app --env prod --cron "0 9 * * *" --timezone Asia/Shanghai --unattended read-only
t "非法 cron 被拒绝" '5 段标准 cron' env_cli schedule add bad-cron --flow fix-bug --project app --env dev --cron "0 0 9 * * *" --timezone Asia/Shanghai --unattended allow-write
t "禁用声明用 --disabled" 'enabled: false' sh -c 'bash "$1" schedule add paused --flow fix-bug --project app --env dev --cron "0 9 * * *" --timezone Asia/Shanghai --unattended notify-only --disabled && cat "$ENV_REG_ROOT/schedules/paused.yaml"' sh "$CLI"
t "禁用且未绑定显示 skip" '\[skip\] paused' env_cli schedule plan-sync
t "schedule remove 删除声明" '已删除定时任务声明：auto-fix' env_cli schedule remove auto-fix
t "删除后 check 通过" '全部 2 个定时任务符合规范' env_cli schedule check

rm -rf "$T"
echo "通过 $pass 个，失败 $fail 个"
[ "$fail" -eq 0 ]
