#!/usr/bin/env ruby
# 平台能力清单（platforms/）和流程配方（flows/）的生成、校验与计划，由 scripts/env 调用；格式规范同样来自 schema.yaml。
#   ruby catalog.rb <注册表根目录> <schema.yaml> check
#       校验全部平台文件与流程文件；有不合规的退出码为 1
#   ruby catalog.rb <注册表根目录> <schema.yaml> platform list
#   ruby catalog.rb <注册表根目录> <schema.yaml> platform init <key> --capability <能力> --purpose <用途>
#   ruby catalog.rb <注册表根目录> <schema.yaml> flow list
#   ruby catalog.rb <注册表根目录> <schema.yaml> flow init <key> --purpose <用途>
#   ruby catalog.rb <注册表根目录> <schema.yaml> flow plan <流程> <项目> [环境]
#       逐步检查这个流程在该项目上能不能做：哪些步骤就绪、哪些能力没有登记或没核实、要向用户问什么；
#       技能步骤列出调用哪个技能、传什么参数，人工步骤列出在哪里等用户
require 'yaml'
require 'fileutils'
require_relative 'registry_lib'

Encoding.default_external = Encoding::UTF_8

ROOT, schema_path, KIND, mode = ARGV
unless ROOT && schema_path && File.file?(schema_path) && KIND
  abort '[env] 用法: ruby catalog.rb <注册表根目录> <schema.yaml> check | platform list|init | flow list|init|plan'
end

SCHEMA = YAML.load_file(schema_path)
PLATFORM_FIXED = SCHEMA.dig('platform', 'fixed') || []
KEY_RE = /\A[a-z0-9][a-z0-9-]*\z/

# 流程文件的必备键从骨架里取：把占位符换成普通值后再解析
def flow_spec
  doc = YAML.load(SCHEMA.dig('flow', 'skeleton').gsub(/\{\{\w+\}\}/, 'x'))
  [doc.keys, doc['steps'][0].keys]
end
FLOW_KEYS, STEP_KEYS = flow_spec
# 步骤类型由每一步的第二个键决定（格式规范在 schema.yaml 的 flow.step_types）；骨架里第一步用的是平台步骤
STEP_TYPES = SCHEMA.dig('flow', 'step_types') || {}
STEP_BASE = STEP_KEYS.reject { |k| STEP_TYPES.key?(k) } # 类型键之外的键，依次是 name、do、confirm

def platform_path(key)
  File.join(ROOT,'platforms', "#{key}.yaml")
end

def registered_projects
  index = File.join(ROOT,'index.yaml')
  return [] unless File.file?(index)
  ((YAML.load_file(index) || {})['projects'] || {}).keys.map(&:to_s)
end

# 读一个文件，返回 [内容, 错误信息]；读不到时内容为空数组
def read_hash(path, label)
  return [[], "#{label} 不存在（#{path}）"] unless File.file?(path)
  doc = begin
    YAML.load_file(path)
  rescue StandardError => e
    return [[], "#{label} 不是合法 YAML：#{e.message.lines.first.to_s.strip}"]
  end
  return [[], "#{label} 必须是「键: 值」的形式"] unless doc.is_a?(Hash)
  [doc, nil]
end

# ---- 校验 ----

def check_platform(path, name = File.basename(path, '.yaml'))
  doc, err = read_hash(path, name)
  return [[err], []] if err
  errs = []
  infos = []
  errs << "文件开头三个键依次是 key、capability、purpose，现在是 #{doc.keys.first(3).join(', ')}" unless doc.keys.first(3) == %w[key capability purpose]
  fixed = doc.keys & PLATFORM_FIXED
  sorted = fixed.sort_by { |k| PLATFORM_FIXED.index(k) }
  errs << "固定键的顺序应为 #{sorted.join(', ')}，现在是 #{fixed.join(', ')}" unless fixed == sorted
  errs << "key 应为 #{name}（与文件名一致）" unless doc['key'].to_s == name
  errs.concat(check_verified(doc, name))
  if doc.key?('provider')
    errs << "provider 只能是已登记项目的 key（#{registered_projects.join(', ')}），现在是 #{doc['provider']}" unless registered_projects.include?(doc['provider'].to_s)
  end
  if doc.key?('project_fields')
    fields = doc['project_fields']
    errs << 'project_fields 必须是键名列表' unless fields.is_a?(Array) && fields.all?(String)
    bad = (fields.is_a?(Array) ? fields : []) & %w[verified verify platform]
    errs << "project_fields 不能包含 #{bad.join('、')}" unless bad.empty?
  end
  facts = doc.reject { |k, _| PLATFORM_FIXED.include?(k) }
  pending = unverified_paths(facts, '', [])
  infos << "未核实的值（用到时 CLI 会拒绝使用）：#{pending.join('、')}" unless pending.empty?
  each_scalar(facts, '') do |p, v|
    errs << "#{p.sub(/\A\./, '')} 疑似明文密钥；只写取用方式（密钥文件名、钥匙串条目名、用户名）" if secret_like?(v)
  end
  [errs, infos]
end

def check_flow(path, name = File.basename(path, '.yaml'))
  doc, err = read_hash(path, name)
  return [[err], []] if err
  errs = []
  errs << "顶层键应依次为 #{FLOW_KEYS.join(', ')}，现在是 #{doc.keys.join(', ')}" unless doc.keys == FLOW_KEYS
  errs << "key 应为 #{name}（与文件名一致）" unless doc['key'].to_s == name
  errs.concat(check_verified(doc, name))
  steps = doc['steps']
  unless steps.is_a?(Array) && !steps.empty?
    errs << 'steps 至少要有一步'
    return [errs, []]
  end
  steps.each_with_index do |s, i|
    label = "第 #{i + 1} 步"
    unless step_shape_ok?(s)
      errs << "#{label} 的键应依次为 name、#{STEP_TYPES.keys.join(' / ')}（三选一）、do、confirm，可在末尾加 optional"
      next
    end
    value = s['confirm']
    valid = value == true || value == false || %w[yes no 未核实].include?(value.to_s)
    errs << "#{label} 的 confirm 只能写 yes 或 no，现在是 #{value}" unless valid
    if s.key?('optional')
      value = s['optional']
      errs << "#{label} 的 optional 只能写 yes 或 no，现在是 #{value}" unless value == true || value == false || %w[yes no 未核实].include?(value.to_s)
    end
    case s.keys[1]
    when 'uses'
      next if s['uses'].to_s == '未核实'
      uses = s['uses'].to_s
      errs << "#{label} 的 uses 只能写平台 key（小写字母、数字、连字符），现在是 #{uses}" unless uses =~ KEY_RE
      errs << "#{label} 用到的平台能力 #{uses} 没有登记（platforms/#{uses}.yaml 不存在）" unless File.file?(platform_path(uses))
    when 'skill'
      skill = s['skill']
      unless skill.is_a?(Hash) && (skill.keys == ['name'] || skill.keys == %w[name with]) && skill['name'].to_s =~ /\S/
        errs << "#{label} 的 skill 要写 name: <技能名>，有参数时再加 with: {参数: 值}"
        next
      end
      errs << "#{label} 的 skill.name 未核实，先写明调用哪个技能" if skill['name'].to_s.include?('未核实')
      errs << "#{label} 的 skill.with 必须是「参数: 值」的形式" if skill.key?('with') && !skill['with'].is_a?(Hash)
    when 'manual'
      errs << "#{label} 是人工步骤，manual 要写明让用户做什么或确认什么" if s['manual'].to_s.strip.empty? || s['manual'].to_s.include?('未核实')
      errs << "#{label} 是人工步骤，不能加 optional（人工步骤没有可跳过的条件）" if s.key?('optional')
    when 'flow'
      sub = s['flow'].to_s
      errs << "#{label} 的 flow 要写另一个流程的 key（小写字母、数字、连字符），现在是 #{sub}" unless sub =~ KEY_RE
      errs << "#{label} 调用的流程 #{sub} 没有登记（flows/#{sub}.yaml 不存在）" unless File.file?(flow_path(sub))
      errs << "#{label} 调用的流程就是本流程（#{name}），流程不能调用自己" if sub == name
      errs << "#{label} 是子流程步骤，不能加 optional（子流程里的步骤自己决定要不要跳过）" if s.key?('optional')
    end
  end
  [errs, []]
end

def flow_path(key)
  File.join(ROOT, 'flows', "#{key}.yaml")
end

# 一个流程通过子流程步骤调用了哪些流程
def sub_flows_of(key)
  return [] unless File.file?(flow_path(key))
  steps = (YAML.load_file(flow_path(key)) || {})['steps'] || []
  steps.select { |s| s.is_a?(Hash) && s.keys[1] == 'flow' }.map { |s| s['flow'].to_s }
end

# 流程之间的循环调用；没有循环时返回 nil
def flow_loop(flows)
  state = {}
  found = nil
  visit = nil
  visit = lambda do |key, path|
    if state[key] == :open
      found ||= (path[path.index(key)..-1] + [key]).join(' → ')
      return
    end
    return if state[key]
    state[key] = :open
    sub_flows_of(key).each { |sub| visit.call(sub, path + [key]) }
    state[key] = :done
  end
  flows.each { |key| visit.call(key, []) }
  found
end

# 一步的键：name、类型键（第二个）、do、confirm，可在末尾加 optional
def step_shape_ok?(s)
  return false unless s.is_a?(Hash) && STEP_TYPES.key?(s.keys[1])
  (s.keys - %w[optional]) == [STEP_BASE[0], s.keys[1], *STEP_BASE[1..-1]] &&
    (!s.key?('optional') || s.keys.last == 'optional')
end

# 一步在计划里的标签和要用的东西
def step_head(s)
  case s.keys[1]
  when 'skill'
    skill = s['skill']
    params = skill['with'].is_a?(Hash) ? skill['with'].map { |k, v| "#{k}=#{v}" }.join('、') : ''
    ["技能 #{skill['name']}", params.empty? ? '不传参数' : "参数：#{params}"]
  when 'manual'
    ['人工', "执行到这里停下：#{s['manual']}；等用户完成或确认后再继续"]
  when 'flow'
    ["子流程 #{s['flow']}", nil]
  else
    [s['uses'].to_s, nil]
  end
end

def print_report(path, result)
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
  plat_dir = File.join(ROOT,'platforms')
  files = Dir[File.join(plat_dir, '*.yaml')].sort + Dir[File.join(ROOT,'flows', '*.yaml')].sort
  results = files.map { |f| [f, send(File.dirname(f) == plat_dir ? :check_platform : :check_flow, f)] }
  results.each { |f, r| print_report(f, r) }
  loop = flow_loop(files.reject { |f| File.dirname(f) == plat_dir }.map { |f| File.basename(f, '.yaml') })
  puts "[不合规] 流程之间循环调用：#{loop}；把双方都要的步骤抽成一个更小的流程，让它们各自调用它" if loop
  bad = results.count { |_f, r| !r[0].empty? } + (loop ? 1 : 0)
  n_plat = files.count { |f| File.dirname(f) == plat_dir }
  puts bad.zero? ? "全部 #{n_plat} 个平台文件、#{files.size - n_plat} 个流程文件符合规范" : "共 #{bad} 个文件不合规，改完重新运行 env check"
  exit 1 unless bad.zero?
end

# 按骨架生成文件：占位符 {{name}} 换成给出的值；生成结果先校验再写入
def write_from_skeleton(path, name, pairs)
  abort "[env] #{path} 已存在；已有的内容请直接编辑文件" if File.exist?(path)
  text = SCHEMA.dig(KIND, 'skeleton').gsub(/\{\{(\w+)\}\}/) do
    key = Regexp.last_match(1)
    abort "[env] 骨架要 #{key}，但没有提供" unless pairs.key?(key)
    pairs[key]
  end
  tmp = "#{path}.init-tmp"
  File.write(tmp, text)
  errs, = send(KIND =='platform' ? :check_platform : :check_flow, tmp, name)
  File.delete(tmp)
  abort "[env] 生成的内容不符合规范，未写入：#{errs.first}" unless errs.empty?
  FileUtils.mkdir_p(File.dirname(path))
  File.write(path, text)
  puts "已创建 #{path}"
  puts '下一步：打开文件，把「未核实」换成核实过的值，并填写 verified（日期）和 verify（核实命令）；然后运行 env check'
end

def parse_flags(args, allowed)
  out = {}
  until args.empty?
    flag = args.shift.to_s.sub(/\A--/, '')
    abort "[env] 不认识参数 --#{flag}（可用：#{allowed.map { |a| "--#{a} <值>" }.join(' ')}）" unless allowed.include?(flag)
    out[flag] = args.shift
  end
  out
end

# 一步能不能做：返回 [状态说明, 还缺什么（没核实的值）, 是否要问用户, 问用户的原因（no_platform 平台没登记 / no_provider 提供方项目没登记 / no_project 项目自己没登记）]
def step_status(uses, project_key, proj)
  return ['没有登记这种能力', '', true, 'no_platform'] unless File.file?(platform_path(uses))
  plat = YAML.load_file(platform_path(uses)) || {}
  cap = plat['capability'] || uses
  pending = unverified_paths(plat.reject { |k, _| %w[verified verify].include?(k) }, '', [])
  pending << '平台的核实日期' if plat['verified'].to_s.start_with?('未核实')
  provider = plat['provider'].to_s
  if !provider.empty?
    return ["提供方项目 #{provider} 没有登记", '', true, 'no_provider'] unless registered_projects.include?(provider)
    source = "由项目 #{provider} 提供"
  else
    secs = proj.select { |_k, v| v.is_a?(Hash) && v['platform'] == uses }.keys
    return ["项目 #{project_key} 没有登记「#{cap}」", '', true, 'no_project'] if secs.empty?
    source = "#{project_key} 的 #{secs.join('、')} 段"
    secs.each do |sec|
      pending.concat(unverified_paths(proj[sec].reject { |k, _| %w[verified verify platform].include?(k) }, sec, []))
      pending << "#{sec} 段的核实日期" if proj[sec]['verified'].to_s.start_with?('未核实')
    end
  end
  [pending.empty? ? "就绪（#{source}）" : "已登记，但有值未核实（#{source}）", pending.join('、'), false, nil]
end

def cmd_plan
  args = ARGV[4..-1] || []
  i = args.index('--env')
  env = i ? args[i + 1] : nil
  flow_key, project_key = args.reject.with_index { |a, idx| a == '--env' || (idx > 0 && args[idx - 1] == '--env') }
  abort '[env] 用法: env flow plan <流程> <项目> [环境]' unless flow_key && project_key
  flow, err = read_hash(File.join(ROOT,'flows', "#{flow_key}.yaml"), "流程 #{flow_key}")
  abort "[env] #{err}；env flow list 看已有流程" if err
  pfile = File.join(ROOT,'projects', "#{project_key}.yaml")
  abort "[env] 读不到项目 #{project_key}（#{pfile} 不存在；env list 看已有项目）" unless File.file?(pfile)
  proj = YAML.load_file(pfile) || {}

  puts "流程: #{flow_key}（#{flow['purpose']}）"
  puts "项目: #{project_key}    环境: #{env || '未指定'}"
  puts '步骤:'
  questions = {} # 缺的原因 => 涉及的步骤号；同一个原因只问一次
  ask_kinds = []
  todos = {} # 没核实的值 => 涉及的步骤号
  skipped = 0
  ready = true
  # steps 是要展开的步骤；prefix 是步骤号前缀（顶层为空，子流程里形如「2.1.」）；chain 是正在展开的流程 key
  render = lambda do |steps, prefix, chain|
  steps.each_with_index do |s, i|
    no = "#{prefix}#{i + 1}." # 步骤号；汇总信息里不带末尾的点
    ns = no.chomp('.')
    pad = '  ' * (prefix.count('.') + 1)
    tag, how = step_head(s)
    optional = confirm?(s['optional'])
    flag = confirm?(s['confirm']) ? '；有副作用，执行前先回显目标来源并等用户确认' : ''
    if s.keys[1] == 'flow'
      sub = s['flow'].to_s
      abort "[env] 流程循环调用：#{(chain + [sub]).join(' → ')}；先运行 env check 看是哪两个流程互相调用" if chain.include?(sub)
      puts "#{pad}#{no} #{s['name']}［#{tag}］按顺序执行子流程 #{sub} 的步骤#{flag}"
      render.call((YAML.load_file(flow_path(sub)) || {})['steps'] || [], no, chain + [sub])
      next
    end
    if s.keys[1] == 'skill'
      puts "#{pad}#{no} #{s['name']}［#{tag}］由智能体调用该技能，#{how}#{flag}#{optional ? '（可选步骤，本会话没有这个技能时跳过）' : ''}"
      next
    end
    if s.keys[1] == 'manual'
      puts "#{pad}#{no} #{s['name']}［#{tag}］#{how}#{flag}"
      next
    end
    status, missing, ask, why = step_status(s['uses'].to_s, project_key, proj)
    if optional && (ask || !missing.empty?)
      puts "#{pad}#{no} #{s['name']}［#{s['uses']}］#{status}（可选步骤，这次跳过，用到时再登记）"
      skipped += 1
      next
    end
    ready = false if ask || !missing.empty?
    flag = confirm?(s['confirm']) ? '；有副作用，执行前先回显目标来源并等用户确认' : ''
    puts "#{pad}#{no} #{s['name']}［#{s['uses']}］#{status}#{flag}#{optional ? '（可选步骤，需要时才做）' : ''}"
    next if !ask && missing.empty?
    need = if !ask
            missing
          else
            case why
            when 'no_project' then "#{status}：这个项目用哪个实例"
            when 'no_provider' then "#{status}：这个平台由哪个项目提供"
            else "需要 #{s['uses']} 这种能力，注册表里没有：你有没有类似的平台"
            end
          end
    (ask ? questions : todos)[need] ||= []
    (ask ? questions : todos)[need] << ns
    ask_kinds << why if ask
  end
  end
  render.call(flow['steps'] || [], '', [flow_key])
  puts
  if ready
    puts skipped.zero? ? '全部步骤就绪，可以执行。' : "必需的步骤都已就绪，可以执行（跳过了 #{skipped} 个还没登记的可选步骤）。"
  else
    todos.each { |missing, ns| puts "第 #{ns.join('、')} 步先核实 #{missing}，核实后回写注册表再继续。" }
    unless questions.empty?
      puts '需要向用户问清楚（一次问完）：'
      questions.each { |need, ns| puts "  - 第 #{ns.join('、')} 步（#{need}）？入口是什么？凭证从哪里取？" }
      puts "问清后：平台没登记的，用 env platform init <key> --capability <能力> --purpose <用途> 登记；项目缺取值的，用 env init #{project_key} --with <段名> 补上段落；段落里写 platform: <key>，env check 通过后再继续。" if (ask_kinds & %w[no_platform no_provider]).any?
      puts "问清后：用 env init #{project_key} --with <段名> 补上段落，写 platform: <key> 并填好这个项目的取值，env check 通过后再继续。" if ask_kinds.include?('no_project')
    end
    exit 1
  end
end

case [KIND, mode]
when ['check', nil]
  cmd_check
when %w[platform list], %w[flow list]
  dir = File.join(ROOT,KIND =='platform' ? 'platforms' : 'flows')
  files = Dir[File.join(dir, '*.yaml')].sort
  if files.empty?
    puts "（还没有登记任何#{KIND =='platform' ? '平台能力' : '流程'}）"
  else
    files.each do |f|
      d = YAML.load_file(f) || {}
      puts KIND =='platform' ? [d['key'], d['capability'], d['purpose']].join("\t") : [d['key'], d['purpose']].join("\t")
    end
  end
when %w[platform init]
  key = ARGV[4].to_s
  abort '[env] 用法: env platform init <key> --capability <能力> --purpose <用途>' unless key =~ KEY_RE
  flags = parse_flags(ARGV[5..-1] || [], %w[capability purpose])
  abort '[env] 要提供 --capability <能力> 和 --purpose <用途>' if flags.values_at('capability', 'purpose').any? { |v| v.to_s.strip.empty? }
  write_from_skeleton(platform_path(key), key, 'key' => key, 'capability' => scalar(flags['capability'].strip), 'purpose' => scalar(flags['purpose'].strip))
when %w[flow init]
  key = ARGV[4].to_s
  abort '[env] 用法: env flow init <key> --purpose <用途>' unless key =~ KEY_RE
  flags = parse_flags(ARGV[5..-1] || [], %w[purpose])
  abort '[env] 要提供 --purpose <用途>' if flags['purpose'].to_s.strip.empty?
  write_from_skeleton(File.join(ROOT,'flows', "#{key}.yaml"), key, 'key' => key, 'purpose' => scalar(flags['purpose'].strip))
when %w[flow plan]
  cmd_plan
else
  abort "[env] 未知用法 #{KIND} #{mode}（check、platform list|init、flow list|init|plan）"
end
