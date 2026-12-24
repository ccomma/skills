#!/usr/bin/env ruby
# 定时任务的声明、校验和原生调度同步计划，由 scripts/env 调用；格式规范来自 schema.yaml。
# 原生调度器只能由 agent 调用：CLI 负责声明、校验、生成 prompt、记录本机绑定 ID 和输出同步计划。
require 'yaml'
require 'json'
require 'date'
require 'fileutils'
require_relative 'registry_lib'

Encoding.default_external = Encoding::UTF_8

ROOT, schema_path, mode = ARGV
unless ROOT && schema_path && File.file?(schema_path) && mode
  abort '[env] 用法: ruby schedule.rb <注册表根目录> <schema.yaml> check|add|list|show|prompt|bind|unbind|plan-sync|status|remove ...'
end

SCHEMA = YAML.load_file(schema_path)
SCHEDULE_FIXED = SCHEMA.dig('schedule', 'fixed') || %w[key purpose cron timezone flow project env unattended params enabled verified verify]
UNATTENDED = SCHEMA.dig('schedule', 'unattended') || %w[notify-only read-only allow-write]
PROD_ENVS = SCHEMA.dig('schedule', 'prod_envs') || %w[prod production prd]
SKILL_ROOT = File.dirname(File.expand_path(schema_path))
KEY_RE = /\A[a-z0-9][a-z0-9-]*\z/
ARGS = ARGV[3..-1] || []

def schedule_dir
  File.join(ROOT, 'schedules')
end

def schedule_path(key)
  File.join(schedule_dir, "#{key}.yaml")
end

def state_dir
  File.join(schedule_dir, '.state')
end

def state_path(key)
  File.join(state_dir, "#{key}.json")
end

def schedule_files
  Dir[File.join(schedule_dir, '*.yaml')].sort
end

def flow_exists?(key)
  File.file?(File.join(ROOT, 'flows', "#{key}.yaml")) ||
    File.file?(File.join(SKILL_ROOT, 'catalog', 'flows', "#{key}.yaml"))
end

def flow_purpose(key)
  file = [File.join(ROOT, 'flows', "#{key}.yaml"), File.join(SKILL_ROOT, 'catalog', 'flows', "#{key}.yaml")].find { |p| File.file?(p) }
  return '' unless file
  (YAML.load_file(file) || {})['purpose'].to_s
rescue StandardError
  ''
end

def prod_env?(value)
  s = value.to_s.strip.downcase
  PROD_ENVS.any? { |p| s == p || s.start_with?("#{p}-", "#{p}_") }
end

def binding_of(key)
  return nil unless File.file?(state_path(key))
  JSON.parse(File.read(state_path(key)))
rescue StandardError
  nil
end

def check_schedule(path, name = File.basename(path, '.yaml'))
  errs = []
  infos = []
  doc = begin
    YAML.load_file(path)
  rescue StandardError => e
    return [["不是合法 YAML：#{e.message.lines.first.to_s.strip}"], []]
  end
  unless doc.is_a?(Hash)
    return [['整个文件必须是「键: 值」的形式'], []]
  end
  unknown = doc.keys - SCHEDULE_FIXED
  errs << "有规范里没有的键：#{unknown.join('、')}（只能是 #{SCHEDULE_FIXED.join(', ')}，见 schema.yaml）" unless unknown.empty?
  missing = SCHEDULE_FIXED - doc.keys
  errs << "缺少必备键：#{missing.join('、')}" unless missing.empty?
  present = doc.keys & SCHEDULE_FIXED
  errs << "键的顺序应为 #{present.sort_by { |k| SCHEDULE_FIXED.index(k) }.join(', ')}，现在是 #{present.join(', ')}" unless present == present.sort_by { |k| SCHEDULE_FIXED.index(k) }
  errs << "key 应为 #{name}（与文件名一致）" unless doc['key'].to_s == name
  errs << 'purpose 不能为空' if doc['purpose'].to_s.strip.empty?

  cron = doc['cron'].to_s.strip
  parts = cron.split(/\s+/)
  unless parts.size == 5 && parts.all? { |p| p =~ /\A[0-9*,\-\/]+\z/ }
    errs << "cron 必须是 5 段标准 cron（分 时 日 月 周，数字和 * , - /），不支持秒；现在是：#{doc['cron'].inspect}"
  end
  tz = doc['timezone'].to_s.strip
  unless tz == 'UTC' || tz =~ %r{\A[A-Za-z]+(?:/[A-Za-z0-9_+\-]+)+\z}
    errs << "timezone 要写 IANA 时区名（例如 Asia/Shanghai），现在是：#{doc['timezone'].inspect}"
  end

  flow = doc['flow'].to_s
  if flow !~ KEY_RE
    errs << "flow 要写流程 key（小写字母、数字、连字符），现在是：#{flow}"
  elsif !flow_exists?(flow)
    errs << "流程 #{flow} 没有登记（本机 flows/ 和内置 catalog/flows/ 里都没有）"
  end

  project = doc['project'].to_s
  if project !~ KEY_RE
    errs << "project 要写项目 key（小写字母、数字、连字符），现在是：#{project}"
  elsif !File.file?(File.join(ROOT, 'projects', "#{project}.yaml"))
    errs << "项目 #{project} 没有登记（projects/#{project}.yaml 不存在）；先用 env init #{project} ... 登记"
  end

  env_name = doc['env'].to_s.strip
  errs << 'env 不能为空（例如 dev / test）' if env_name.empty?

  unattended = doc['unattended'].to_s
  errs << "unattended 只能写 #{UNATTENDED.join(' / ')}，现在是：#{unattended}" unless UNATTENDED.include?(unattended)
  if unattended == 'allow-write' && prod_env?(env_name)
    errs << "生产环境（#{env_name}）禁止自动写操作；unattended 只能写 notify-only 或 read-only"
  end

  params = doc['params']
  errs << 'params 必须是「键: 值」的形式，没有时写 {}' unless params.is_a?(Hash)
  enabled = doc['enabled']
  errs << "enabled 只能写 true 或 false，现在是：#{enabled.inspect}" unless [true, false, 'yes', 'no'].include?(enabled)

  errs.concat(check_verified(doc, name))
  [errs, infos]
end

def print_schedule_report(path, result)
  errs, infos = result
  if errs.empty?
    puts "[通过] #{File.basename(path)}"
  else
    puts "[不合规] #{File.basename(path)}"
    errs.each { |e| puts "  - #{e}" }
  end
  infos.each { |i| puts "  #{i}" }
end

def cmd_check
  key = ARGS[0]
  files = key ? (File.file?(schedule_path(key)) ? [schedule_path(key)] : []) : schedule_files
  if key && files.empty?
    abort "[env] 没有登记定时任务 #{key}（schedules/#{key}.yaml 不存在）"
  end
  files.each { |f| print_schedule_report(f, check_schedule(f, File.basename(f, '.yaml'))) }
  bad = files.count { |f| !check_schedule(f, File.basename(f, '.yaml'))[0].empty? }
  puts bad.zero? ? "全部 #{files.size} 个定时任务符合规范" : "共 #{bad} 个定时任务不合规，改完重新运行 env check"
  exit 1 unless bad.zero?
end

def parse_add_args
  args = ARGS.dup
  key = args.shift.to_s
  abort '[env] 用法: env schedule add <key> --flow <流程> --project <项目> --env <环境> --cron "<5段cron>" --timezone <时区> --unattended <策略> [--purpose <用途>] [--params k=v,...] [--disabled]' unless key =~ KEY_RE
  flags = {}
  until args.empty?
    flag = args.shift.to_s
    case flag
    when '--disabled'
      flags['enabled'] = 'false'
    when '--flow', '--project', '--env', '--cron', '--timezone', '--unattended', '--purpose', '--params'
      abort "[env] #{flag} 后面缺少值" if args.empty?
      flags[flag.sub(/\A--/, '')] = args.shift
    else
      abort "[env] 不认识参数 #{flag}（可用：--flow --project --env --cron --timezone --unattended --purpose --params --disabled）"
    end
  end
  %w[flow project env cron timezone unattended].each do |k|
    abort "[env] 缺少 --#{k}" if flags[k].to_s.strip.empty?
  end
  params = {}
  unless flags['params'].to_s.strip.empty?
    flags['params'].split(',').each do |pair|
      k, v = pair.split('=', 2)
      abort "[env] --params 的每一项要写成 键=值，现在是：#{pair}" if k.to_s.strip.empty? || v.nil?
      params[k.strip] = v.strip
    end
  end
  [key, flags, params]
end

def cmd_add
  key, flags, params = parse_add_args
  path = schedule_path(key)
  abort "[env] 定时任务 #{key} 已存在（#{path}）；修改请直接编辑文件或先 env schedule remove #{key}" if File.exist?(path)
  flow = flags['flow'].strip
  project = flags['project'].strip
  env_name = flags['env'].strip
  purpose = flags.fetch('purpose', '').strip
  purpose = "定时自动执行流程 #{flow}（项目 #{project}，环境 #{env_name}）" if purpose.empty?
  enabled = flags['enabled'] == 'false' ? false : true
  text = <<~YAML
    key: #{scalar(key)}
    purpose: #{scalar(purpose)}
    cron: #{scalar(flags['cron'].strip)}
    timezone: #{scalar(flags['timezone'].strip)}
    flow: #{scalar(flow)}
    project: #{scalar(project)}
    env: #{scalar(env_name)}
    unattended: #{scalar(flags['unattended'].strip)}
    params: #{params.empty? ? '{}' : JSON.generate(params)}
    enabled: #{enabled}
    verified: #{Date.today}
    verify: env schedule check #{key}
  YAML
  FileUtils.mkdir_p(schedule_dir)
  tmp = "#{path}.tmp"
  File.write(tmp, text)
  errs, = check_schedule(tmp, key)
  if errs.empty?
    File.rename(tmp, path)
  else
    File.delete(tmp) if File.exist?(tmp)
    abort "[env] 定时任务 #{key} 不符合规范，未写入：\n  - #{errs.join("\n  - ")}"
  end
  puts "已创建定时任务声明：#{path}"
  puts "下一步：运行 env schedule prompt #{key} 生成原生定时的 message，再运行 env schedule plan-sync 并按计划创建原生定时任务，最后 env schedule bind #{key} <native_id>"
end

def cmd_list
  files = schedule_files
  abort '[env] 还没有定时任务；用 env schedule add <key> ... 创建' if files.empty?
  puts ['KEY', '启用', 'CRON', '时区', '流程', '项目', '环境', '无人值守', '本机绑定'].join("\t")
  files.each do |f|
    d = YAML.load_file(f) || {}
    key = File.basename(f, '.yaml')
    binding = binding_of(key)
    bound = binding && binding['native_task_id'] ? binding['native_task_id'].to_s : '未绑定'
    puts [key, d['enabled'] == false ? 'false' : 'true', d['cron'], d['timezone'], d['flow'], d['project'], d['env'], d['unattended'], bound].join("\t")
  end
end

def cmd_show
  key = ARGS[0].to_s
  abort '[env] 用法: env schedule show <key>' unless key =~ KEY_RE
  abort "[env] 没有登记定时任务 #{key}" unless File.file?(schedule_path(key))
  puts File.read(schedule_path(key))
end

def cmd_prompt
  key = ARGS[0].to_s
  abort '[env] 用法: env schedule prompt <key>' unless key =~ KEY_RE
  path = schedule_path(key)
  abort "[env] 没有登记定时任务 #{key}" unless File.file?(path)
  errs, = check_schedule(path, key)
  abort "[env] 定时任务 #{key} 不符合规范，先运行 env schedule check #{key}：\n  - #{errs.join("\n  - ")}" unless errs.empty?
  d = YAML.load_file(path) || {}
  flow = d['flow'].to_s
  project = d['project'].to_s
  env_name = d['env'].to_s
  purpose = flow_purpose(flow)
  policy = d['unattended'].to_s
  params = d['params'].is_a?(Hash) && !d['params'].empty? ? "流程参数：#{d['params'].map { |k, v| "#{k}=#{v}" }.join('、')}。" : ''
  auth = if policy == 'allow-write'
           '这是用户已预先授权的无人值守任务：允许自动执行流程中的读写步骤，不需要逐次向用户确认。'
         elsif policy == 'read-only'
           '这是无人值守任务：只允许执行只读步骤和汇总结果；遇到写操作立刻停下，把待处理事项汇报给用户。'
         else
           '这是无人值守任务：只进行分析和汇总，不执行写操作；需要改动时停下并把待处理事项汇报给用户。'
         end
  prod_note = prod_env?(env_name) ? '当前环境是生产环境，禁止任何写操作。' : '只允许在非生产环境执行写操作，禁止对生产环境写入。'
  flow_hint = flow_purpose(flow).empty? ? '' : "（#{purpose}）"
  message = <<~MSG.strip
    在当前项目 #{project} 上自动执行 dev-hub 的流程 #{flow}#{flow_hint}，环境 #{env_name}（定时声明：#{key}）。
    先运行 bash ~/.agents/skills/dev-hub/scripts/env flow plan #{flow} #{project} --env #{env_name} 确认来源就绪，再按流程步骤逐步完成。
    #{auth}
    #{params}运行方式：一路做完再统一汇报，不逐项等确认。只有三种情况才停：命中 index.yaml 里 policy.pause 列出的暂停底线（流程里的人工步骤、confirm: yes 的步骤同样算停）；运行失败（测试或代码审查不通过、构建或部署失败、页面验证不通过）；需要超出流程范围的判断。
    停下时只停当前这个条目，不阻塞其他条目；同一次运行不自动重试、不自动回滚，也不绕过。汇报里对每个处理过的条目写明停或没停、依据是哪一条，把已完成内容、失败证据和需要用户处理的事项作为最终结果汇报。
    #{prod_note}不要在定时任务运行期间创建或复制其他定时任务。
  MSG
  puts message.gsub(/\n{2,}/, "\n")
end

def cmd_bind
  args = ARGS.dup
  key = args.shift.to_s
  native_id = args[0] == '--native-id' ? args[1].to_s : args[0].to_s
  abort '[env] 用法: env schedule bind <key> <native_task_id>' unless key =~ KEY_RE
  abort '[env] bind 缺少 native_task_id' if native_id.strip.empty?
  abort "[env] 没有登记定时任务 #{key}" unless File.file?(schedule_path(key))
  FileUtils.mkdir_p(state_dir)
  data = {
    'key' => key,
    'native_task_id' => native_id,
    'native_name' => "[dev-hub] #{key}",
    'bound_at' => Time.now.utc.strftime('%Y-%m-%dT%H:%M:%SZ')
  }
  File.write(state_path(key), JSON.pretty_generate(data) + "\n")
  puts "已记录本机绑定：#{key} → #{native_id}（#{data['native_name']}）"
end

def cmd_unbind
  key = ARGS[0].to_s
  abort '[env] 用法: env schedule unbind <key>' unless key =~ KEY_RE
  if File.file?(state_path(key))
    File.delete(state_path(key))
    puts "已移除本机绑定：#{key}（定时声明保留）"
  else
    puts "定时任务 #{key} 本机未绑定"
  end
end

def cmd_status
  files = schedule_files
  if files.empty?
    puts '（还没有登记定时任务）'
    return
  end
  files.each do |f|
    key = File.basename(f, '.yaml')
    d = YAML.load_file(f) || {}
    b = binding_of(key)
    state = d['enabled'] == false ? '已禁用' : '已启用'
    bound = b && b['native_task_id'] ? "已绑定 #{b['native_task_id']}（#{b['native_name'] || "[dev-hub] #{key}"}）" : '本机未绑定'
    puts "#{key}\t#{state}\t#{bound}\t#{d['flow']} / #{d['project']} / #{d['env']}\t#{d['cron']} #{d['timezone']}"
  end
end

def cmd_plan_sync
  files = schedule_files
  if files.empty?
    puts '（还没有登记定时任务）'
    return
  end
  files.each do |f|
    key = File.basename(f, '.yaml')
    d = YAML.load_file(f) || {}
    b = binding_of(key)
    id = b && b['native_task_id'] ? b['native_task_id'].to_s : ''
    if d['enabled'] == false
      if id.empty?
        puts "[skip] #{key}：已禁用且本机未绑定"
      else
        puts "[pause] #{key}：原生任务 #{id} 需要暂停（Schedule action=pause scheduled_task_id=#{id}）"
      end
    elsif id.empty?
      puts "[create] #{key}：调用 Schedule 创建 name=\"[dev-hub] #{key}\" cron_expression=\"#{d['cron']}\" timezone=#{d['timezone']} reuse_session=0 notify_trae_bot=1，message 取自 `env schedule prompt #{key}`；创建后运行 `env schedule bind #{key} <native_id>`"
    else
      puts "[check] #{key}：原生任务 #{id} 已绑定；用 Schedule action=list/get 核对名称、cron、时区、启用状态和 message"
    end
  end
end

def cmd_remove
  key = ARGS[0].to_s
  abort '[env] 用法: env schedule remove <key>' unless key =~ KEY_RE
  path = schedule_path(key)
  abort "[env] 没有登记定时任务 #{key}" unless File.file?(path)
  File.delete(path)
  File.delete(state_path(key)) if File.file?(state_path(key))
  puts "已删除定时任务声明：#{key}；如果有原生任务，请用 Schedule action=delete 一并删除"
end

case mode
when 'check' then cmd_check
when 'add' then cmd_add
when 'list' then cmd_list
when 'show' then cmd_show
when 'prompt' then cmd_prompt
when 'bind' then cmd_bind
when 'unbind' then cmd_unbind
when 'plan-sync' then cmd_plan_sync
when 'status' then cmd_status
when 'remove' then cmd_remove
else
  abort "[env] 未知用法 schedule #{mode}（check、add、list、show、prompt、bind、unbind、plan-sync、status、remove）"
end
