#!/usr/bin/env ruby
# 来源（sources/）和流程（flows/）的生成、校验与计划，由 scripts/env 调用；格式规范同样来自 schema.yaml。
#   ruby catalog.rb <注册表根目录> <schema.yaml> check
#       校验全部来源文件与流程文件；有不合规的退出码为 1
#   ruby catalog.rb <注册表根目录> <schema.yaml> source list|show|init|exec
#   ruby catalog.rb <注册表根目录> <schema.yaml> source init <key> --purpose <用途>
#   ruby catalog.rb <注册表根目录> <schema.yaml> flow list
#   ruby catalog.rb <注册表根目录> <schema.yaml> flow init <key> --purpose <用途>
#   ruby catalog.rb <注册表根目录> <schema.yaml> flow plan <流程> <项目> [环境]
#       逐步检查这个流程在该项目上能不能做：哪些步骤就绪、哪些来源没有绑定或没核实、要向用户问什么；
#       来源操作列出执行什么，技能步骤列出调用哪个技能，人工步骤列出在哪里等用户
require 'yaml'
require 'fileutils'
require 'etc'
require 'open3'
require_relative 'registry_lib'

Encoding.default_external = Encoding::UTF_8

ROOT, schema_path, KIND, mode = ARGV
unless ROOT && schema_path && File.file?(schema_path) && KIND
  abort '[env] 用法: ruby catalog.rb <注册表根目录> <schema.yaml> check | source list|show|init|exec | flow list|init|plan'
end

SCHEMA = YAML.load_file(schema_path)
SOURCE_FIXED = SCHEMA.dig('source', 'fixed') || []
SOURCE_OPTIONAL = %w[provider project_fields]
ACCESS_KEYS = SCHEMA.dig('source', 'access_keys') || []
CREDENTIAL_KEYS = SCHEMA.dig('source', 'credential_keys') || []
ENV_NAME_RE = /\A[A-Z_][A-Z0-9_]*\z/
OPERATION_KEYS = SCHEMA.dig('source', 'operation_keys') || []
OPERATION_REQUIRED = %w[name desc effect invoke params optional]
CAPABILITY_FIXED = SCHEMA.dig('capability', 'fixed') || []
CAPABILITY_STEP_KEYS = SCHEMA.dig('capability', 'step_keys') || []
PLAYBOOK_FIXED = SCHEMA.dig('playbook', 'fixed') || []
PLAYBOOK_ENTRY_KEYS = SCHEMA.dig('playbook', 'entry_keys') || []
PLAYBOOK_BLIND_KEYS = SCHEMA.dig('playbook', 'blind_spot_keys') || []
PLAYBOOK_PREF_KEYS = SCHEMA.dig('playbook', 'preferred_path_keys') || []
SCRIPT_META_FIXED = SCHEMA.dig('script_meta', 'fixed') || []
STALE_DAYS = SCHEMA['stale_days'] || 30
SKILL_ROOT = File.dirname(File.expand_path(schema_path))
CATALOG_DIR = File.join(SKILL_ROOT, 'catalog')
KEY_RE = /\A[a-z0-9][a-z0-9-]*\z/
YES_NO = [true, false, 'yes', 'no'].freeze

def catalog_file(kind, key)
  File.join(CATALOG_DIR, kind, "#{key}.yaml")
end

# 流程优先读本机 flows/，没有时回落到技能内置 catalog/flows/
def find_flow_file(key)
  [flow_path(key), catalog_file('flows', key)].find { |p| File.file?(p) }
end

def flow_available?(key)
  !find_flow_file(key).nil?
end

# 来源模板：只在本机 sources/ 没有该来源时用于初始化，不替代本机已登记的来源
def source_template_file(key)
  p = catalog_file('sources', key)
  File.file?(p) ? p : nil
end

# 流程文件的必备键从骨架里取：把占位符换成普通值后再解析
def flow_spec
  doc = YAML.load(SCHEMA.dig('flow', 'skeleton').gsub(/\{\{\w+\}\}/, 'x'))
  doc.keys
end
FLOW_KEYS = flow_spec
# 步骤类型由每一步的第二个键决定（格式规范在 schema.yaml 的 flow.step_types）
STEP_TYPES = SCHEMA.dig('flow', 'step_types') || {}
STEP_EXTRA = %w[with do confirm optional]

def source_path(key)
  File.join(ROOT, 'sources', "#{key}.yaml")
end

def flow_path(key)
  File.join(ROOT, 'flows', "#{key}.yaml")
end

def registered_projects
  index = File.join(ROOT, 'index.yaml')
  return [] unless File.file?(index)
  ((YAML.load_file(index) || {})['projects'] || {}).keys.map(&:to_s)
end

def load_source(key)
  return nil unless File.file?(source_path(key))
  YAML.load_file(source_path(key)) || {}
rescue StandardError
  {}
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

def ordered?(keys, order)
  keys == keys.sort_by { |k| order.index(k) }
end

def yes_no_ok?(value)
  YES_NO.include?(value) || value.to_s == '未核实'
end

# ---- 校验 ----

def check_source(path, name = File.basename(path, '.yaml'))
  doc, err = read_hash(path, name)
  return [[err], []] if err
  validate_source(doc, name)
end

def check_source_credentials(credentials)
  return [] if credentials.is_a?(String) && !credentials.strip.empty?
  unless credentials.is_a?(Hash) && !credentials.empty?
    return ['access.credentials 必须是取用说明或非空的环境变量映射']
  end

  credentials.flat_map do |name, entry|
    unless name.is_a?(String) && ENV_NAME_RE.match?(name)
      next ['access.credentials 的键必须是大写环境变量名']
    end
    label = "access.credentials.#{name}"
    unless entry.is_a?(Hash) && entry.keys.sort_by(&:to_s) == CREDENTIAL_KEYS.sort
      next ["#{label} 必须包含 #{CREDENTIAL_KEYS.join('、')}"]
    end
    errs = []
    errs << "#{label}.kind 只能写 macos-keychain" unless entry['kind'] == 'macos-keychain'
    service = entry['service']
    errs << "#{label}.service 必须是非空的钥匙串服务名" unless service.is_a?(String) && !service.strip.empty? && !service.include?("\0")
    errs
  end
end

def validate_source(doc, name)
  errs = []
  infos = []
  unknown = doc.keys - SOURCE_FIXED
  errs << "有规范里没有的键：#{unknown.join('、')}（只能是 #{SOURCE_FIXED.join(', ')}，见 schema.yaml）" unless unknown.empty?
  present = doc.keys & SOURCE_FIXED
  errs << "键的顺序应为 #{present.sort_by { |k| SOURCE_FIXED.index(k) }.join(', ')}，现在是 #{present.join(', ')}" unless ordered?(present, SOURCE_FIXED)
  (SOURCE_FIXED - SOURCE_OPTIONAL).each { |k| errs << "缺少必备键 #{k}" unless doc.key?(k) }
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
  access = doc['access']
  if access.is_a?(Hash)
    bad = access.keys - ACCESS_KEYS
    errs << "access 有规范里没有的键：#{bad.join('、')}（只能是 #{ACCESS_KEYS.join(', ')}）" unless bad.empty?
    errs << 'access 缺少入口 entry（一个地址，或按环境写 dev: / test:）' unless access.key?('entry') && !access['entry'].nil?
    errs.concat(check_source_credentials(access['credentials']))
    errs << 'access.entry 只能是一个地址，或按环境写的「环境: 地址」' unless access['entry'].is_a?(String) || access['entry'].is_a?(Hash) || access['entry'].nil?
  else
    errs << 'access 必须是「键: 值」的形式（entry、credentials）'
  end
  ops = doc['operations']
  unless ops.is_a?(Array) && !ops.empty?
    errs << 'operations 至少要有一个操作'
  else
    names = []
    ops.each_with_index do |op, i|
      label = "第 #{i + 1} 个操作"
      unless op.is_a?(Hash)
        errs << "#{label} 必须是「键: 值」的形式"
        next
      end
      bad = op.keys - OPERATION_KEYS
      errs << "#{label} 有规范里没有的键：#{bad.join('、')}（只能是 #{OPERATION_KEYS.join(', ')}）" unless bad.empty?
      errs << "#{label} 的键顺序应为 #{(op.keys & OPERATION_KEYS).sort_by { |k| OPERATION_KEYS.index(k) }.join(', ')}，现在是 #{(op.keys & OPERATION_KEYS).join(', ')}" unless ordered?(op.keys & OPERATION_KEYS, OPERATION_KEYS)
      OPERATION_REQUIRED.each { |k| errs << "#{label} 缺少必备字段 #{k}" unless op.key?(k) }
      oname = op['name'].to_s
      if oname =~ KEY_RE
        names << oname
      elsif oname !~ /未核实/
        errs << "#{label} 的 name 只能用小写字母、数字、连字符，现在是 #{oname}"
      end
      errs << "#{label} 的 effect 只能写 read（只读）、write（会改动数据）或 seed（造测试数据），现在是 #{op['effect']}" unless %w[read write seed].include?(op['effect'])
      case op['invoke']
      when 'command'
        errs << "#{label} 的实现方式是 command，必须写 run（要执行的命令）" if op['run'].to_s.strip.empty?
        errs << "#{label} 的实现方式是 command，不能写 skill" if op.key?('skill')
        params = op['params'].is_a?(Array) ? op['params'] : []
        used = op['run'].to_s.scan(/<([^<>]+)>/).flatten.uniq
        errs << "#{label} 的 run 里用到的参数 #{(used - params).join('、')} 没有列在 params 里" unless (used - params).empty?
      when 'skill'
        errs << "#{label} 的实现方式是 skill，必须写 skill（技能名）" if op['skill'].to_s.strip.empty?
        errs << "#{label} 的实现方式是 skill，不能写 run" if op.key?('run')
      when 'agent'
        errs << "#{label} 的实现方式是 agent，不能写 run 或 skill" if op.key?('run') || op.key?('skill')
      else
        errs << "#{label} 的 invoke 只能写 agent、skill 或 command，现在是 #{op['invoke']}"
      end
      errs << "#{label} 的 params 必须是参数名列表" if op.key?('params') && !(op['params'].is_a?(Array) && op['params'].all?(String))
      errs << "#{label} 的 optional 只能写 yes 或 no，现在是 #{op['optional']}" if op.key?('optional') && !yes_no_ok?(op['optional'])
    end
    dups = names.group_by(&:itself).select { |_n, xs| xs.size > 1 }.keys
    errs << "操作重名：#{dups.join('、')}" unless dups.empty?
  end
  facts = doc['facts']
  if facts.nil?
    errs << '缺少 facts（来源特有的事实）；没有时写 {}'
  elsif facts.is_a?(Hash)
    facts.each do |fname, fact|
      unless fact.is_a?(Hash) && fact.keys == %w[desc value verify]
        errs << "facts.#{fname} 必须依次写 desc（用途说明）、value（取值）、verify（核实方式）"
        next
      end
      errs << "facts.#{fname} 的 desc 不能为空" if fact['desc'].to_s.strip.empty?
      errs << "facts.#{fname} 的 verify（核实方式）不能为空" if fact['verify'].to_s.strip.empty?
    end
  else
    errs << 'facts 必须是「名称: { desc, value, verify }」的形式；没有时写 {}'
  end
  pending = unverified_paths({ 'access' => access, 'facts' => facts.is_a?(Hash) ? facts.transform_values { |f| f.is_a?(Hash) ? f['value'] : f } : nil }, '', [])
  infos << "未核实的值（用到时 CLI 会拒绝使用）：#{pending.join('、')}" unless pending.empty?
  each_scalar({ 'access' => access, 'facts' => facts, 'operations' => ops.is_a?(Array) ? ops.map { |o| o.is_a?(Hash) ? o['run'] : nil } : nil }, '') do |p, v|
    errs << "#{p.sub(/\A\./, '')} 疑似明文密钥；只写取用方式（密钥文件名、钥匙串条目名、用户名）" if secret_like?(v)
  end
  [errs, infos]
end

# 流程步骤里引用的来源操作：返回 [来源文件内容, 操作]；来源或操作不存在时返回 nil
def operation_of(ref)
  skey, oname = ref.split('.', 2)
  src = load_source(skey.to_s)
  return nil unless src
  op = (src['operations'] || []).find { |o| o.is_a?(Hash) && o['name'].to_s == oname }
  op ? [src, op] : nil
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
    type = s.is_a?(Hash) ? s.keys[1] : nil
    unless STEP_TYPES.key?(type) && (s.keys - STEP_EXTRA) == ['name', type] && ordered?(s.keys & STEP_EXTRA, STEP_EXTRA)
      errs << "#{label} 的键应依次为 name、#{STEP_TYPES.keys.join(' / ')}（四选一）、with、do、confirm、optional，后面四个没有时不写"
      next
    end
    errs << "#{label} 的 name（做什么）不能为空" if s['name'].to_s.strip.empty?
    if s.key?('with') && !s['with'].is_a?(Hash)
      errs << "#{label} 的 with 必须是「参数: 值」的形式"
    end
    case type
    when 'uses'
      ref = s['uses'].to_s
      if ref.include?('未核实')
        next
      elsif ref !~ /\A[a-z0-9][a-z0-9-]*\.[a-z0-9][a-z0-9-]*\z/
        errs << "#{label} 的 uses 要写 <来源 key>.<操作名>，现在是 #{ref}"
        next
      elsif operation_of(ref).nil?
        skey = ref.split('.', 2).first
        errs << File.file?(source_path(skey)) ? "#{label} 用到的操作 #{ref} 没有登记（sources/#{skey}.yaml 的 operations 里没有它）" : "#{label} 用到的来源 #{skey} 没有登记（sources/#{skey}.yaml 不存在）"
        next
      end
      op = operation_of(ref)[1]
      errs << "#{label} 的 optional 只能写 yes，而且只能加在引用操作的步骤上" if s.key?('optional') && !(s['optional'] == true || s['optional'].to_s == 'yes')
      unless s['confirm'].nil? || s['confirm'] == true || s['confirm'].to_s == 'yes'
        errs << "#{label} 的 confirm 只能写 yes（这一步一定停下等用户确认，比 index.yaml 的 policy.pause 多停一次），不能低于注册表底线；不写 confirm 时按操作的 effect 和 policy.pause 执行"
      end
      if s.key?('with')
        params = op['params'].is_a?(Array) ? op['params'] : []
        bad = s['with'].keys - params
        errs << "#{label} 传的参数 #{bad.join('、')} 不在操作 #{ref} 的 params 里（#{params.join('、')}）" unless bad.empty?
      end
    when 'skill'
      errs << "#{label} 的 skill 要写技能名" if s['skill'].to_s.strip.empty? || s['skill'].to_s.include?('未核实')
      errs << "#{label} 是技能步骤，confirm 必写 yes 或 no（yes：这一步一定停下等用户确认；no：是否停下按 index.yaml 的 policy.pause 判断）" unless yes_no_ok?(s['confirm'])
      errs << "#{label} 是技能步骤，不写 optional（本会话没有这个技能时自动跳过）" if s.key?('optional')
    when 'manual'
      errs << "#{label} 是人工步骤，manual 要写明让用户做什么或确认什么" if s['manual'].to_s.strip.empty? || s['manual'].to_s.include?('未核实')
      errs << "#{label} 是人工步骤，不写 confirm（停不停由 manual 的说明决定）" if s.key?('confirm')
      errs << "#{label} 是人工步骤，不写 optional（人工步骤没有可跳过的条件）" if s.key?('optional')
    when 'flow'
      sub = s['flow'].to_s
      errs << "#{label} 的 flow 要写另一个流程的 key（小写字母、数字、连字符），现在是 #{sub}" unless sub =~ KEY_RE
      errs << "#{label} 调用的流程 #{sub} 没有登记（本机 flows/ 和内置 catalog/flows/ 里都没有）" unless flow_available?(sub)
      errs << "#{label} 调用的流程就是本流程（#{name}），流程不能调用自己" if sub == name
      errs << "#{label} 是子流程步骤，不写 confirm（确认规则由子流程里各步骤自己决定）" if s.key?('confirm')
      errs << "#{label} 是子流程步骤，不写 optional（子流程里的步骤自己决定要不要跳过）" if s.key?('optional')
    end
  end
  [errs, []]
end

# 一个流程通过子流程步骤调用了哪些流程
def sub_flows_of(key)
  file = find_flow_file(key)
  return [] unless file
  steps = (YAML.load_file(file) || {})['steps'] || []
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

def check_stale_info(section, label, infos)
  date = parse_date(section['verified'])
  return unless date && (Date.today - date).to_i > STALE_DAYS
  infos << "提醒：#{label} 已 #{(Date.today - date).to_i} 天未核实（#{date}，待复核：使用前先回到权威事实核对）"
end

def check_playbook_items(list, field_name, allowed_keys, errs, infos)
  unless list.is_a?(Array)
    errs << "#{field_name} 必须是列表（没有时写 []）"
    return
  end
  ids = []
  list.each_with_index do |item, idx|
    label = "#{field_name}[#{idx + 1}]"
    unless item.is_a?(Hash)
      errs << "#{label} 必须是「键: 值」的形式"
      next
    end
    bad = item.keys - allowed_keys
    errs << "#{label} 有规范里没有的键：#{bad.join('、')}（只能是 #{allowed_keys.join(', ')}）" unless bad.empty?
    allowed_keys.each do |k|
      errs << "#{label} 缺少必备字段 #{k}" if !item.key?(k) || item[k].to_s.strip.empty?
    end
    if item['id'].to_s =~ KEY_RE
      ids << item['id'].to_s
    elsif !item['id'].to_s.strip.empty?
      errs << "#{label} 的 id 只能用小写字母、数字、连字符，现在是 #{item['id']}"
    end
    errs.concat(check_verified(item, label)) if item.key?('verified') || item.key?('verify')
    check_stale_info(item, "#{field_name}(#{item['id'] || idx + 1})", infos)
  end
  dups = ids.group_by(&:itself).select { |_k, v| v.size > 1 }.keys
  errs << "#{field_name} 里有重复的 id：#{dups.join('、')}" unless dups.empty?
end

def check_playbook(path, name = File.basename(path, '.md'))
  raw = File.read(path)
  m = /\A---\r?\n(.*?\r?\n)---\r?\n/m.match(raw)
  return [['缺少顶部 YAML frontmatter（以 --- 包裹 key / purpose / scope / entries / blind_spots / preferred_paths）'], []] unless m
  doc = begin
    YAML.load(m[1])
  rescue StandardError => e
    return [["frontmatter 不是合法 YAML：#{e.message.lines.first.to_s.strip}"], []]
  end
  return [['frontmatter 必须是「键: 值」的形式'], []] unless doc.is_a?(Hash)
  errs = []
  infos = []
  unknown = doc.keys - PLAYBOOK_FIXED
  errs << "有规范里没有的键：#{unknown.join('、')}（只能是 #{PLAYBOOK_FIXED.join(', ')}，见 schema.yaml）" unless unknown.empty?
  present = doc.keys & PLAYBOOK_FIXED
  errs << "键顺序应为 #{present.sort_by { |k| PLAYBOOK_FIXED.index(k) }.join(', ')}，现在是 #{present.join(', ')}" unless ordered?(present, PLAYBOOK_FIXED)
  PLAYBOOK_FIXED.each { |k| errs << "缺少必备键 #{k}" unless doc.key?(k) }
  errs << "key 应为 #{name}（与文件名一致）" unless doc['key'].to_s == name
  errs << 'purpose 不能为空' if doc['purpose'].to_s.strip.empty?
  errs << 'scope（适用范围）不能为空' if doc['scope'].to_s.strip.empty?
  if doc['entries'].is_a?(Array) && doc['entries'].empty?
    errs << 'entries 至少要有一条高频问题记录'
  else
    check_playbook_items(doc['entries'], 'entries', PLAYBOOK_ENTRY_KEYS, errs, infos)
  end
  check_playbook_items(doc['blind_spots'], 'blind_spots', PLAYBOOK_BLIND_KEYS, errs, infos) if doc.key?('blind_spots')
  check_playbook_items(doc['preferred_paths'], 'preferred_paths', PLAYBOOK_PREF_KEYS, errs, infos) if doc.key?('preferred_paths')
  [errs, infos]
end

def check_reg_script(path, name = File.basename(path, File.extname(path)))
  header_lines = []
  File.foreach(path).with_index do |line, idx|
    break if idx > 30
    next if idx.zero? && line.start_with?('#!')
    m = /\A#\s*(key|purpose|scope|verified|verify):\s*(.*)\z/.match(line.chomp)
    header_lines << "#{m[1]}: #{m[2]}" if m
  end
  return [['缺少文件头元数据注释（前 30 行需含 # key: / # purpose: / # scope: / # verified: / # verify:）'], []] if header_lines.empty?
  doc = begin
    YAML.load(header_lines.join("\n"))
  rescue StandardError => e
    return [["文件头元数据不是合法 YAML：#{e.message.lines.first.to_s.strip}"], []]
  end
  return [['文件头元数据解析失败'], []] unless doc.is_a?(Hash)
  errs = []
  infos = []
  SCRIPT_META_FIXED.each { |k| errs << "文件头缺少 # #{k}:" if !doc.key?(k) || doc[k].to_s.strip.empty? }
  errs << "key 应为 #{name}（与脚本文件名一致）" if doc.key?('key') && doc['key'].to_s != name
  errs.concat(check_verified(doc, name))
  check_stale_info(doc, name, infos)
  [errs, infos]
end

def cmd_check
  src_dir = File.join(ROOT, 'sources')
  flow_dir = File.join(ROOT, 'flows')
  pb_dir = File.join(ROOT, 'playbooks')
  sc_dir = File.join(ROOT, 'scripts')
  src_files = Dir[File.join(src_dir, '*.yaml')].sort
  flow_files = Dir[File.join(flow_dir, '*.yaml')].sort
  pb_files = Dir.exist?(pb_dir) ? Dir[File.join(pb_dir, '*.md')].sort : []
  sc_files = Dir.exist?(sc_dir) ? Dir[File.join(sc_dir, '*.{py,sh}')].sort : []
  results = src_files.map { |f| [f, check_source(f)] } +
            flow_files.map { |f| [f, check_flow(f)] } +
            pb_files.map { |f| [f, check_playbook(f)] } +
            sc_files.map { |f| [f, check_reg_script(f)] }
  results.each { |f, r| print_report(f, r) }
  loop = flow_loop(flow_files.map { |f| File.basename(f, '.yaml') })
  puts "[不合规] 流程之间循环调用：#{loop}；把双方都要的步骤抽成一个更小的流程，让它们各自调用它" if loop
  bad = results.count { |_f, r| !r[0].empty? } + (loop ? 1 : 0)
  extra = []
  extra << "#{pb_files.size} 个 Playbook" unless pb_files.empty?
  extra << "#{sc_files.size} 个注册表脚本" unless sc_files.empty?
  extra_s = extra.empty? ? '' : "、#{extra.join('、')}"
  puts bad.zero? ? "全部 #{src_files.size} 个来源文件、#{flow_files.size} 个流程文件#{extra_s}符合规范" : "共 #{bad} 个文件不合规，改完重新运行 env check"
  exit 1 unless bad.zero?
end

def source_definition(key, allow_template:)
  path = source_path(key)
  unless File.file?(path)
    path = source_template_file(key) if allow_template
    abort "[env] 来源 #{key} 未登记；用 env source list 查看可用来源" unless allow_template && path
  end
  doc, err = read_hash(path, key)
  abort "[env] #{err}" if err
  errs, = validate_source(doc, key)
  abort "[env] 来源 #{key} 不合规：#{errs.first}" unless errs.empty?
  doc
end

def source_credential(name, entry)
  inherited = ENV[name]
  return inherited unless inherited.to_s.empty?

  account = Etc.getpwuid(Process.uid).name
  out, _, status = Open3.capture3('/usr/bin/security', 'find-generic-password',
                                 '-a', account, '-s', entry.fetch('service'), '-w')
  value = out.chomp
  return value if status.success? && !value.empty? && !value.include?("\0")

  abort "[env] 无法从 macOS 登录钥匙串加载 #{name}；请核对来源登记和钥匙串访问权限"
rescue Errno::ENOENT
  abort "[env] 当前运行环境没有 macOS 钥匙串工具；请在 Agent 环境配置 #{name}"
end

def cmd_source_exec(key, command)
  source = source_definition(key, allow_template: false)
  credentials = source.fetch('access').fetch('credentials')
  abort "[env] 来源 #{key} 没有结构化凭证；请查看 env source show #{key}" unless credentials.is_a?(Hash)
  if parse_date(source['verified']).nil? || !unverified_paths(credentials, '', []).empty?
    abort "[env] 来源 #{key} 的凭证配置未核实；请先核实并更新注册表"
  end
  environment = credentials.to_h { |name, entry| [name, source_credential(name, entry)] }
  exec(environment, [command.first, command.first], *command.drop(1))
rescue SystemCallError
  abort '[env] 无法启动命令；请检查命令路径和执行权限'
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
  errs, = send(KIND == 'source' ? :check_source : :check_flow, tmp, name)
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

# 一步能不能做：返回 [状态说明, 还缺什么（没核实的值）, 是否要问用户, 问用户的原因（no_source 来源没登记 / no_provider 提供方项目没登记 / no_project 项目没有绑定）]
def step_status(skey, oname, project_key, proj, env = nil)
  return ['没有登记这个来源', '', true, 'no_source'] unless File.file?(source_path(skey))
  src, = operation_of("#{skey}.#{oname}")
  return ["来源 #{skey} 没有登记操作 #{oname}", '', true, 'no_source'] unless src
  pending = unverified_paths({ 'access' => src['access'], 'facts' => (src['facts'] || {}).transform_values { |f| f.is_a?(Hash) ? f['value'] : f } }, '', [])
  pending << '来源的核实日期' if src['verified'].to_s.start_with?('未核实')
  provider = src['provider'].to_s
  fields = src['project_fields'].is_a?(Array) ? src['project_fields'] : []
  if !provider.empty?
    return ["提供方项目 #{provider} 没有登记", '', true, 'no_provider'] unless registered_projects.include?(provider)
    source = "由项目 #{provider} 提供"
  elsif !fields.empty?
    secs = proj.select { |_k, v| v.is_a?(Hash) && v['platform'] == skey }.keys
    bound = proj['sources'].is_a?(Hash) ? proj['sources'][skey] : nil
    if secs.empty? && bound.nil?
      return ["项目 #{project_key} 没有绑定来源 #{skey}", '', true, 'no_project']
    end
    secs.each do |sec|
      sec_doc = proj[sec]
      envs_map = sec_doc['envs'].is_a?(Hash) && !sec_doc['envs'].empty? ? sec_doc['envs'] : nil
      if !env.to_s.empty? && envs_map
        unless envs_map.key?(env)
          return ["项目 #{project_key} 的 #{sec} 段没有登记 #{env} 环境（已登记：#{envs_map.keys.join('、')}）", '', true, 'no_project']
        end
        env_cfg = envs_map[env].is_a?(Hash) ? envs_map[env] : {}
        eff = sec_doc.reject { |k, _| %w[verified verify platform envs].include?(k) }
                     .merge(env_cfg.reject { |k, _| %w[verified verify].include?(k) })
        eff_ver = env_cfg.key?('verified') ? env_cfg['verified'] : sec_doc['verified']
        pending.concat(unverified_paths(eff, "#{sec}.envs.#{env}", []))
        pending << "#{sec} 段（#{env} 环境）的核实日期" if eff_ver.to_s.start_with?('未核实')
      else
        pending.concat(unverified_paths(sec_doc.reject { |k, _| %w[verified verify platform].include?(k) }, sec, []))
        pending << "#{sec} 段的核实日期" if sec_doc['verified'].to_s.start_with?('未核实')
      end
    end
    if bound.is_a?(Hash)
      pending.concat(unverified_paths(bound.reject { |k, _| %w[verified verify].include?(k) }, "sources.#{skey}", []))
      pending << "sources.#{skey} 的核实日期" if bound['verified'].to_s.start_with?('未核实')
    end
    source = "#{project_key} 的#{secs.map { |s| " #{s} 段" }.join('、')}#{bound ? '、sources 段' : ''}"
  else
    source = '共用来源，不需要项目提供取值'
  end
  [pending.empty? ? "就绪（#{source}）" : "已登记，但有值未核实（#{source}）", pending.join('、'), false, nil]
end

# with 里的参数在计划里的写法
def with_text(with)
  with.is_a?(Hash) && !with.empty? ? "；参数：#{with.map { |k, v| "#{k}=#{v}" }.join('、')}" : ''
end

# 一步在计划里的执行方式
def step_how(type, value, with)
  params = with_text(with)
  case type
  when 'skill'
    ["技能 #{value}", "由智能体调用该技能#{params}"]
  when 'manual'
    ['人工', "执行到这里停下（流程自己加的暂停点）：#{value}；等用户完成或确认后再继续"]
  when 'flow'
    ["子流程 #{value}", nil]
  end
end

KNOWN_SCOPE_ENVS = %w[dev test sit uat staging pre prod production prd].freeze

def matching_playbooks(project_key, env)
  pb_dir = File.join(ROOT, 'playbooks')
  return [] unless Dir.exist?(pb_dir)
  Dir[File.join(pb_dir, '*.md')].sort.map do |path|
    m = /\A---\r?\n(.*?\r?\n)---\r?\n/m.match(File.read(path))
    next unless m
    doc = YAML.load(m[1]) rescue nil
    next unless doc.is_a?(Hash)
    scope = doc['scope'].to_s
    tokens = scope.scan(/[a-z0-9][a-z0-9-]*/)
    env_tokens = tokens & KNOWN_SCOPE_ENVS
    proj_tokens = tokens - env_tokens
    proj_ok = scope.include?('全部') || tokens.include?('all') || proj_tokens.include?(project_key)
    env_ok = env.to_s.empty? || env_tokens.empty? || env_tokens.include?(env)
    [path, doc] if proj_ok && env_ok
  end.compact
end

def print_matching_playbooks(project_key, env)
  matched = matching_playbooks(project_key, env)
  return if matched.empty?
  puts '关联 Playbook（执行前优先对照）:'
  matched.each do |path, doc|
    entries = doc['entries'].is_a?(Array) ? doc['entries'] : []
    prefs = doc['preferred_paths'].is_a?(Array) ? doc['preferred_paths'] : []
    blinds = doc['blind_spots'].is_a?(Array) ? doc['blind_spots'] : []
    stale_ids = (entries + prefs + blinds).map do |it|
      next unless it.is_a?(Hash)
      d = parse_date(it['verified'])
      "#{it['id']}(#{d})" if d && (Date.today - d).to_i > STALE_DAYS
    end.compact
    stale_tag = stale_ids.empty? ? '' : "；[待复核：#{stale_ids.join('、')} 已超 #{STALE_DAYS} 天未核实]"
    puts "  - #{doc['key']}（#{path}）：高频条目 #{entries.size} 条#{stale_tag}"
    prefs.each do |pr|
      next unless pr.is_a?(Hash)
      puts "    更优路径 [#{pr['id']}]：当「#{pr['trigger_fact']}」→ #{pr['preferred_path']}"
    end
    blinds.each do |bl|
      next unless bl.is_a?(Hash)
      puts "    已知盲区 [#{bl['id']}]：#{bl['problem']}（需：#{bl['needed_capability']}）"
    end
  end
end

def cmd_plan
  args = ARGV[4..-1] || []
  i = args.index('--env')
  env = i ? args[i + 1] : nil
  flow_key, project_key = args.reject.with_index { |a, idx| a == '--env' || (idx > 0 && args[idx - 1] == '--env') }
  abort '[env] 用法: env flow plan <流程> <项目> [环境]' unless flow_key && project_key
  flow_file = find_flow_file(flow_key)
  abort "[env] 流程 #{flow_key} 没有登记（本机 flows/ 和内置 catalog/flows/ 里都没有）；env flow list 看已有流程" unless flow_file
  flow, err = read_hash(flow_file, "流程 #{flow_key}")
  abort "[env] #{err}；env flow list 看已有流程" if err
  pfile = File.join(ROOT, 'projects', "#{project_key}.yaml")
  abort "[env] 读不到项目 #{project_key}（#{pfile} 不存在；env list 看已有项目）" unless File.file?(pfile)
  proj = YAML.load_file(pfile) || {}

  puts "流程: #{flow_key}（#{flow['purpose']}）"
  puts "项目: #{project_key}    环境: #{env || '未指定'}"
  print_matching_playbooks(project_key, env)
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
    type = s.keys[1]
    tag, how = step_how(type, s[type], s['with'])
    do_note = s['do'] ? "；注意：#{s['do']}" : ''
    if type == 'flow'
      sub = s['flow'].to_s
      abort "[env] 流程循环调用：#{(chain + [sub]).join(' → ')}；先运行 env check 看是哪两个流程互相调用" if chain.include?(sub)
      puts "#{pad}#{no} #{s['name']}［#{tag}］按顺序执行子流程 #{sub} 的步骤#{do_note}"
      sub_file = find_flow_file(sub)
      abort "[env] 流程 #{sub} 没有登记（本机 flows/ 和内置 catalog/flows/ 里都没有）" unless sub_file
      render.call((YAML.load_file(sub_file) || {})['steps'] || [], no, chain + [sub])
      next
    end
    if %w[skill manual].include?(type)
      flag = if type == 'skill' && confirm?(s['confirm'])
               '；有副作用，执行前先回显目标来源，这一步一定停下等用户确认'
             elsif type == 'skill'
               '；是否停下按 index.yaml 的 policy.pause 判断'
             else
               ''
             end
      puts "#{pad}#{no} #{s['name']}［#{tag}］#{how}#{flag}#{do_note}"
      next
    end
    skey, oname = s['uses'].to_s.split('.', 2)
    status, missing, ask, why = step_status(skey, oname, project_key, proj, env)
    op = operation_of(s['uses'].to_s)
    op = op[1] if op
    optional = op && (confirm?(op['optional']) || confirm?(s['optional']))
    if optional && (ask || !missing.empty?)
      puts "#{pad}#{no} #{s['name']}［#{skey}.#{oname}］#{status}（可选操作，这次跳过，用到时再登记）"
      skipped += 1
      next
    end
    ready = false if ask || !missing.empty?
    if op
      case op['invoke']
      when 'command'
        how = "执行：#{op['run']}"
      when 'skill'
        how = "调用技能 #{op['skill']}"
      else
        how = '由智能体用自己的工具完成'
      end
      how += with_text(s['with'])
    else
      how = ''
    end
    write = op && op['effect'] == 'write'
    flag = if confirm?(s['confirm'])
             '；有副作用，执行前先回显目标来源，这一步一定停下等用户确认'
           elsif write
             '；有副作用，执行前先回显目标来源；是否停下按 index.yaml 的 policy.pause 判断'
           else
             ''
           end
    puts "#{pad}#{no} #{s['name']}［#{skey}.#{oname}］#{status}；#{how}#{flag}#{optional ? '（可选操作，需要时才做）' : ''}#{do_note}"
    next if !ask && missing.empty?
    need = if !ask
            missing
          else
            case why
            when 'no_project' then "#{status}：这个项目用哪个实例、提供哪些取值"
            when 'no_provider' then "#{status}：这个来源由哪个项目提供"
            else "需要 #{skey} 这种来源，注册表里没有：你有没有类似的"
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
    puts skipped.zero? ? '全部步骤就绪，可以执行。' : "必需的步骤都已就绪，可以执行（跳过了 #{skipped} 个还没登记的可选操作）。"
  else
    todos.each { |missing, ns| puts "第 #{ns.join('、')} 步先核实 #{missing}，核实后回写注册表再继续。" }
    unless questions.empty?
      puts '需要向用户问清楚（一次问完）：'
      questions.each { |need, ns| puts "  - 第 #{ns.join('、')} 步（#{need}）？入口是什么？凭证从哪里取？" }
      puts "问清后：来源没登记的，用 env source init <key> --purpose <用途>（内置目录有模板时直接复制；也可先 env capability list 看有没有安装配方）；项目缺取值的，用 env init #{project_key} --with <段名> 补上段落，段落里写 platform: <来源 key>（内置命令读取的来源）或在 sources 段绑定，env check 通过后再继续。" if (ask_kinds & %w[no_source no_provider]).any?
      puts "问清后：用 env init #{project_key} --with <段名> 补上段落，写 platform: <来源 key> 并填好这个项目的取值（或在项目文件的 sources 段绑定），env check 通过后再继续。" if ask_kinds.include?('no_project')
    end
    exit 1
  end
end

# ---- 内置能力目录 catalog/capabilities/*.yaml ----

def capability_files
  Dir[File.join(CATALOG_DIR, 'capabilities', '*.yaml')].sort
end

def capability_path(key)
  catalog_file('capabilities', key)
end

def check_capability(path, name = File.basename(path, '.yaml'))
  doc, err = read_hash(path, "能力 #{name}")
  return [[err], []] if err
  errs = []
  infos = []
  unknown = doc.keys - CAPABILITY_FIXED
  errs << "有规范里没有的键：#{unknown.join('、')}（只能是 #{CAPABILITY_FIXED.join(', ')}，见 schema.yaml）" unless unknown.empty?
  present = doc.keys & CAPABILITY_FIXED
  errs << "键的顺序应为 #{present.sort_by { |k| CAPABILITY_FIXED.index(k) }.join(', ')}，现在是 #{present.join(', ')}" unless ordered?(present, CAPABILITY_FIXED)
  (CAPABILITY_FIXED - %w[steps source_template]).each { |k| errs << "缺少必备键 #{k}" unless doc.key?(k) }
  errs << "key 应为 #{name}（与文件名一致）" unless doc['key'].to_s == name
  errs << "purpose 不能为空" if doc['purpose'].to_s.strip.empty?
  errs << "provides 只能用小写字母、数字、连字符，现在是 #{doc['provides']}" unless doc['provides'].to_s =~ KEY_RE
  errs << "detect 不能为空" if doc['detect'].to_s.strip.empty?
  errs << "verify 不能为空" if doc['verify'].to_s.strip.empty?
  tpl = doc['source_template'].to_s
  if tpl.empty?
    errs << "缺少 source_template（内置来源模板路径，例如 catalog/sources/#{doc['provides']}.yaml）"
  elsif !File.file?(File.expand_path(tpl, SKILL_ROOT))
    errs << "source_template 指向的文件不存在：#{tpl}（相对技能目录 #{SKILL_ROOT}）"
  end
  steps = doc['steps']
  unless steps.is_a?(Array) && !steps.empty?
    errs << 'steps 至少要有一项安装指引'
  else
    steps.each_with_index do |s, i|
      label = "第 #{i + 1} 步"
      unless s.is_a?(Hash)
        errs << "#{label} 必须是「键: 值」的形式"
        next
      end
      bad = s.keys - CAPABILITY_STEP_KEYS
      errs << "#{label} 有规范里没有的键：#{bad.join('、')}（只能是 #{CAPABILITY_STEP_KEYS.join(', ')}）" unless bad.empty?
      errs << "#{label} 的键顺序应为 #{(s.keys & CAPABILITY_STEP_KEYS).sort_by { |k| CAPABILITY_STEP_KEYS.index(k) }.join(', ')}，现在是 #{(s.keys & CAPABILITY_STEP_KEYS).join(', ')}" unless ordered?(s.keys & CAPABILITY_STEP_KEYS, CAPABILITY_STEP_KEYS)
      %w[name invoke].each { |k| errs << "#{label} 缺少必备字段 #{k}" unless s.key?(k) }
      errs << "#{label} 的 name 不能为空" if s['name'].to_s.strip.empty?
      case s['invoke']
      when 'command'
        errs << "#{label} 的 invoke 是 command，必须写 run" if s['run'].to_s.strip.empty?
        errs << "#{label} 的 invoke 是 command，不能写 skill" if s.key?('skill')
      when 'skill'
        errs << "#{label} 的 invoke 是 skill，必须写 skill" if s['skill'].to_s.strip.empty?
        errs << "#{label} 的 invoke 是 skill，不能写 run" if s.key?('run')
      when 'manual'
        errs << "#{label} 的 invoke 是 manual，不能写 run 或 skill" if s.key?('run') || s.key?('skill')
      else
        errs << "#{label} 的 invoke 只能写 command、skill 或 manual，现在是 #{s['invoke']}"
      end
      errs << "#{label} 的 optional 只能写 yes 或 no" if s.key?('optional') && !yes_no_ok?(s['optional'])
    end
  end
  [errs, infos]
end

def capability_for(key)
  file = capability_path(key)
  abort "[env] 内置能力目录里没有 #{key}（catalog/capabilities/#{key}.yaml 不存在）；env capability list 看已有能力" unless File.file?(file)
  errs, = check_capability(file, key)
  abort "[env] 能力 #{key} 的配方不符合规范：\n  - #{errs.join("\n  - ")}" unless errs.empty?
  [file, YAML.load_file(file) || {}]
end

def detect_ok?(cmd)
  system('bash', '-c', cmd.to_s, out: File::NULL, err: File::NULL)
end

def cmd_capability_list
  files = capability_files
  if files.empty?
    puts '（内置目录还没有能力配方）'
    return
  end
  files.each do |f|
    name = File.basename(f, '.yaml')
    errs, = check_capability(f, name)
    if errs.empty?
      doc = YAML.load_file(f) || {}
      state = detect_ok?(doc['detect']) ? '检测通过' : 'CLI 未就绪'
      src = File.file?(source_path(doc['provides'].to_s)) ? '来源已登记' : '来源未登记'
      puts [doc['key'], doc['purpose'], state, src].join("\t")
    else
      puts [name, '配方不合规', errs.first].join("\t")
    end
  end
end

def cmd_capability_show
  key = ARGV[4].to_s
  abort '[env] 用法: env capability show <key>' unless key =~ KEY_RE
  file, = capability_for(key)
  puts File.read(file)
end

def cmd_capability_install
  key = ARGV[4].to_s
  abort '[env] 用法: env capability install <key>' unless key =~ KEY_RE
  _, doc = capability_for(key)
  provides = doc['provides'].to_s
  puts "能力: #{key} — #{doc['purpose']}"
  detected = detect_ok?(doc['detect'])
  puts "检测: #{doc['detect']} → #{detected ? '已就绪' : '未就绪（按下面步骤安装 CLI）'}"
  tpl = File.expand_path(doc['source_template'].to_s, SKILL_ROOT)
  if File.file?(source_path(provides))
    puts "本机来源: #{source_path(provides)} 已登记，保留原文件不改动"
  elsif File.file?(tpl)
    FileUtils.mkdir_p(File.dirname(source_path(provides)))
    FileUtils.cp(tpl, source_path(provides))
    puts "本机来源: 已从内置模板复制到 #{source_path(provides)}"
  else
    abort "[env] 来源模板不存在：#{tpl}"
  end
  puts '执行步骤（由 agent 在当前会话依次完成）：'
  (doc['steps'] || []).each_with_index do |s, i|
    how = case s['invoke']
          when 'command' then "执行：#{s['run']}"
          when 'skill' then "调用技能 #{s['skill']}"
          else '人工处理'
          end
    opt = s['optional'].to_s == 'yes' || s['optional'] == true ? '（需要时才做）' : ''
    puts "  #{i + 1}. #{s['name']}［#{s['invoke']}］#{how}#{opt}"
    puts "     #{s['do']}" if s['do']
  end
  puts "验证: #{doc['verify']}"
  puts '完成后运行 env check，并把安装/登录结果回报用户；不要把密码、token 写进注册表。'
end

case [KIND, mode]
when ['check', nil]
  cmd_check
when %w[source list], %w[flow list]
  is_src = KIND == 'source'
  files = Dir[File.join(ROOT, is_src ? 'sources' : 'flows', '*.yaml')].sort
  if files.empty?
    local_keys = []
  else
    local_keys = files.map { |f| File.basename(f, '.yaml') }
  end
  builtin = Dir[File.join(CATALOG_DIR, is_src ? 'sources' : 'flows', '*.yaml')].sort.select do |f|
    !local_keys.include?(File.basename(f, '.yaml'))
  end
  if files.empty? && builtin.empty?
    puts "（还没有登记任何#{is_src ? '来源' : '流程'}）"
  else
    files.each do |f|
      d = YAML.load_file(f) || {}
      if is_src
        puts [d['key'], d['purpose'], "#{(d['operations'] || []).size} 个操作"].join("\t")
      else
        puts [d['key'], d['purpose']].join("\t")
      end
    end
    builtin.each do |f|
      d = YAML.load_file(f) || {}
      if is_src
        puts [d['key'], d['purpose'], "#{(d['operations'] || []).size} 个操作", '内置模板（本机未登记，可用 env source init 或 env capability install 补齐）'].join("\t")
      else
        puts [d['key'], d['purpose'], '内置模板（本机未登记，可直接用 flow plan 或复制到本机 flows/）'].join("\t")
      end
    end
  end
when %w[source show]
  key = ARGV[4].to_s
  abort '[env] 用法: env source show <key>' unless key =~ KEY_RE && ARGV.size == 5
  puts YAML.dump(source_definition(key, allow_template: true))
when %w[source exec]
  key = ARGV[4].to_s
  unless key =~ KEY_RE && ARGV[5] == '--' && !ARGV[6].to_s.empty?
    abort '[env] 用法: env source exec <key> -- <命令> [参数...]'
  end
  cmd_source_exec(key, ARGV.drop(6))
when %w[source init]
  key = ARGV[4].to_s
  abort '[env] 用法: env source init <key> --purpose <用途>' unless key =~ KEY_RE
  flags = parse_flags(ARGV[5..-1] || [], %w[purpose])
  tpl = source_template_file(key)
  if tpl && !File.exist?(source_path(key))
    FileUtils.mkdir_p(File.dirname(source_path(key)))
    FileUtils.cp(tpl, source_path(key))
    puts "已从内置来源模板创建 #{source_path(key)}"
    puts '下一步：按来源的 verify 核实本机环境，必要时把值改成实际值并更新 verified（日期）和 verify；然后运行 env check'
  else
    abort '[env] 要提供 --purpose <用途>' if flags['purpose'].to_s.strip.empty?
    write_from_skeleton(source_path(key), key, 'key' => key, 'purpose' => scalar(flags['purpose'].strip))
  end
when %w[flow init]
  key = ARGV[4].to_s
  abort '[env] 用法: env flow init <key> --purpose <用途>' unless key =~ KEY_RE
  flags = parse_flags(ARGV[5..-1] || [], %w[purpose])
  abort '[env] 要提供 --purpose <用途>' if flags['purpose'].to_s.strip.empty?
  write_from_skeleton(flow_path(key), key, 'key' => key, 'purpose' => scalar(flags['purpose'].strip))
when %w[flow plan]
  cmd_plan
when %w[capability list]
  cmd_capability_list
when %w[capability show]
  cmd_capability_show
when %w[capability install]
  cmd_capability_install
else
  abort "[env] 未知用法 #{KIND} #{mode}（check、source list|show|init|exec、flow list|init|plan、capability list|show|install）"
end
