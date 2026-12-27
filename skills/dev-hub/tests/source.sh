#!/bin/bash
# 在临时注册表验证来源发现和凭证的进程作用域。
set -euo pipefail

skill_dir="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
registry="$(mktemp -d "${TMPDIR:-/tmp}/devhub-source.XXXXXX")"
trap 'rm -rf "$registry"' EXIT
export ENV_REG_ROOT="$registry"
unset TEST_READING_KEY

env_cli() { bash "$skill_dir/scripts/env" "$@"; }

env_cli source init reading --purpose '测试阅读服务' >/dev/null
cat > "$registry/sources/reading.yaml" <<'YAML'
key: reading
purpose: 测试阅读服务
access:
  entry: https://example.invalid
  credentials:
    TEST_READING_KEY:
      kind: macos-keychain
      service: dev-hub.reading-test
operations:
  - name: profile
    desc: 读取个人资料
    effect: read
    invoke: skill
    skill: example-reading
    params: []
    optional: no
facts: {}
verified: 2026-12-27
verify: 'true'
YAML

if ! env_cli source show reading > "$registry/source-info"; then
  echo '来源详情应可从统一入口读取' >&2
  exit 1
fi
grep -q 'example-reading' "$registry/source-info"
grep -q 'TEST_READING_KEY' "$registry/source-info"
env_cli source list > "$registry/source-list"
grep -q '^reading[[:space:]]' "$registry/source-list"
env_cli check > /dev/null

TEST_READING_KEY='fake value with spaces $()' env_cli source exec reading -- \
  /bin/bash -c 'test "$TEST_READING_KEY" = "$1"' bash 'fake value with spaces $()'
test -z "${TEST_READING_KEY:-}"

rc=0
TEST_READING_KEY=fake env_cli source exec reading -- /bin/bash -c 'exit 23' || rc=$?
test "$rc" = 23

# 一段命令字符串不能被当成 shell 代码解释。
if TEST_READING_KEY=fake env_cli source exec reading -- 'true; true' > "$registry/output" 2>&1; then
  echo 'source exec 意外解释了命令字符串' >&2
  exit 1
fi

if env_cli source show ../reading > "$registry/output" 2>&1; then
  echo 'source show 意外接受了路径形式的 key' >&2
  exit 1
fi

# 模板仍可在清单中发现，执行时必须用本机登记。
if env_cli source exec lark -- /bin/true > "$registry/output" 2>&1; then
  echo 'source exec 意外使用了未登记的模板' >&2
  exit 1
fi
grep -q '未登记' "$registry/output"

# 旧来源仍可读取。凭证文字说明不会被解释执行。
env_cli source show lark >/dev/null
env_cli source init lark >/dev/null
env_cli source show lark >/dev/null
if env_cli source exec lark -- /bin/true > "$registry/output" 2>&1; then
  echo 'source exec 意外接受了凭证文字说明' >&2
  exit 1
fi
grep -q '结构化凭证' "$registry/output"

# 即使调用方已提供凭证，未核实的来源也不能执行。
cp "$registry/sources/reading.yaml" "$registry/reading.yaml"
sed 's/^verified:.*/verified: 未核实/' "$registry/reading.yaml" > "$registry/sources/reading.yaml"
if TEST_READING_KEY=fake env_cli source exec reading -- /bin/true > "$registry/output" 2>&1; then
  echo 'source exec 意外执行了未核实的来源' >&2
  exit 1
fi
grep -q '凭证配置未核实' "$registry/output"

sed 's/macos-keychain/unknown/' "$registry/reading.yaml" > "$registry/sources/reading.yaml"
if env_cli check > "$registry/output" 2>&1; then
  echo 'env check 意外接受了未知凭证类型' >&2
  exit 1
fi
grep -q 'macos-keychain' "$registry/output"

echo '来源发现与凭证作用域测试通过'
