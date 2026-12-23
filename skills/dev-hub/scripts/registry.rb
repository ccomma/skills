#!/usr/bin/env ruby
# 环境注册表的生成与校验，由 scripts/env 调用；项目文件格式的唯一来源是技能目录下的 schema.yaml。
#   ruby registry.rb <注册表根目录> <schema.yaml> json <项目文件>
#       读取一个项目文件：不合规就报错退出，合规则把内容输出成 JSON；核实过期等提醒写到 stderr
#   ruby registry.rb <注册表根目录> <schema.yaml> check [<项目文件>...]
#       逐个校验并打印报告；不带文件时连同 index.yaml 一起校验。有不合规的退出码为 1
#   ruby registry.rb <注册表根目录> <schema.yaml> init <项目> <仓库路径> <用途> [段名,段名]
#       新建项目文件（或在已有文件里补段落骨架），并登记到 index.yaml；已有内容一律不改
require 'yaml'
require 'json'
require 'date'
require 'fileutils'
require_relative 'registry_lib' # 标量输出、日期解析、未核实值与疑似密钥的识别等共用函数

Encoding.default_external = Encoding::UTF_8

root, schema_path, mode = ARGV
unless root && schema_path && File.file?(schema_path) && mode
  abort '[env] 用法: ruby registry.rb <注册表根目录> <schema.yaml> json|check|init ...'
end

SCHEMA = YAML.load_file(schema_path)
ORDER = SCHEMA['top'].map { |h| h['key'] }
SPEC = SCHEMA['top'].map { |h| [h['key'], h] }.to_h
SKELETONS = SCHEMA['skeletons'] || {}
STALE_DAYS = SCHEMA['stale_days']
ROOT = root
NA = '不适用'
REPO_ENTRY = SCHEMA['repo_entry']
NAME_RE = /\A[a-z0-9][a-z0-9-]*\z/

def source_path(key)
  File.join(ROOT, 'sources', "#{key}.yaml")
end

def load_source(key)
  File.file?(source_path(key)) ? (YAML.load_file(source_path(key)) || {}) : {}
end

# 来源里能给 CLI 用的取值：访问方式（入口、凭证取用方式）和各条事实的取值
def source_values(key)
  src = load_source(key)
  acc = src['access'].is_a?(Hash) ? src['access'] : {}
  flat = { 'entry' => acc['entry'], 'credentials' => acc['credentials'] }
  (src['facts'] || {}).each { |name, fact| flat[name] = fact.is_a?(Hash) && fact.key?('value') ? fact['value'] : fact }
  flat
end

# 段里的 platform 写成来源 key 时，换成来源里的取值；来源文件 project_fields 列出的键由项目提供，从段内挪到 platform 下
def resolve_deploy!(section)
  ref = section['platform']
  return unless ref.is_a?(String) && !ref.include?('未核实')
  own = (load_source(ref)['project_fields'] || []).select { |f| section.key?(f) }.to_h { |f| [f, section.delete(f)] }
  section['platform'] = source_values(ref).merge(own)
end

# 顶层各段的 platform 和代码库清单里各个代码库自己的 deploy 都要解析
def resolve_platforms!(doc)
  doc.each_value do |section|
    resolve_deploy!(section) if section.is_a?(Hash) && section.key?('platform')
  end
  (doc['repos'] || []).each do |entry|
    resolve_deploy!(entry['deploy']) if entry.is_a?(Hash) && entry['deploy'].is_a?(Hash)
  end
end

# 段内必备字段 = 骨架里的键，去掉 verified / verify
def required_fields(name)
  YAML.load(SKELETONS.fetch(name)).values.first.keys - %w[verified verify]
end

# 校验一个项目文件，返回 [错误, 提醒, 说明]
def check_project(path, name = File.basename(path, '.yaml'))
  errs = []
  warns = []
  infos = []
  doc = begin
    YAML.load_file(path) || {}
  rescue StandardError => e
    errs << "不是合法 YAML：#{e.message.lines.first.to_s.strip}"
    return [errs, warns, infos]
  end
  unless doc.is_a?(Hash)
    errs << '整个文件必须是「键: 值」的形式'
    return [errs, warns, infos]
  end

  unknown = doc.keys - ORDER
  unless unknown.empty?
    errs << "顶层键不在规范里：#{unknown.map(&:to_s).join('、')}（只允许 #{ORDER.join(', ')}，见 schema.yaml）"
  end
  known = doc.keys.select { |k| ORDER.include?(k) }
  positions = known.map { |k| ORDER.index(k) }
  if positions != positions.sort
    errs << "顶层键顺序应为 #{known.sort_by { |k| ORDER.index(k) }.join(', ')}，现在是 #{known.join(', ')}"
  end
  errs << "key 应为 #{name}（与文件名一致）" unless doc['key'].to_s == name

  ORDER.each do |k|
    spec = SPEC[k]
    if spec['required'] && !doc.key?(k)
      errs << "缺少必备顶层键 #{k}"
      next
    end
    next unless doc.key?(k)
    next unless spec['fact']
    section = doc[k]
    next if section.is_a?(String) && section.strip == NA
    unless section.is_a?(Hash)
      errs << "#{k} 段必须写成「键: 值」；确定项目没有这种能力时整段写「#{NA} # 原因」"
      next
    end

    need = required_fields(k)
    need = [] if k == 'deploy' && section.key?('mode') # deploy 段用内置方式（file-sync / command）时不要求 platform
    need.each { |f| errs << "#{k} 段缺少必备字段 #{f}" unless section.key?(f) }
    ref = section['platform']
    if ref.is_a?(String) && !ref.include?('未核实') && !File.file?(source_path(ref))
      errs << "#{k} 段引用的来源 #{ref} 没有登记（#{source_path(ref)} 不存在）；用 'env source init #{ref} --purpose <用途>' 登记"
    end
    verified = section['verified']
    date = verified.nil? ? nil : parse_date(verified)
    if verified.nil?
      errs << "#{k} 段缺少 verified（核实日期）"
    elsif !verified.to_s.start_with?('未核实') && date.nil?
      errs << "#{k} 段的 verified 要以日期 YYYY-MM-DD 开头，现在是：#{verified}"
    elsif date && (Date.today - date).to_i > STALE_DAYS
      warns << "#{k} 段已 #{(Date.today - date).to_i} 天未核实（#{date}）；执行它的 verify 后把 verified 改成当天"
    end
    errs << "#{k} 段缺少 verify（可执行的核实命令）" if section['verify'].to_s.strip.empty?
    if k == 'credentials'
      each_scalar(section, k) do |p, v|
        next if p.start_with?('credentials.dev_test.') # dev 环境的测试账号允许写明文
        if secret_like?(v)
          errs << "credentials 段的 #{p} 疑似明文密钥；只写取用方式（密钥文件名、钥匙串条目名、用户名），dev 测试账号写在 dev_test 下"
        end
      end
    end
    pending = unverified_paths(section.reject { |k, _| %w[verified verify].include?(k) }, k, [])
    infos << "未核实的值（CLI 会拒绝使用）：#{pending.join('、')}" unless pending.empty?
    infos << "#{k} 段还没有核实日期（verified 仍是「未核实」）" if section['verified'].to_s.start_with?('未核实')
  end

  # ---- 代码库清单、来源绑定、成员：出现规范里没有的键就不通过 ----
  if doc.key?('repos')
    names = []
    undated = []
    (doc['repos'].is_a?(Array) ? doc['repos'] : []).each_with_index do |e, i|
      label = "repos 第 #{i + 1} 个代码库"
      unless e.is_a?(Hash)
        errs << "#{label} 必须是「键: 值」的形式"
        next
      end
      unknown = e.keys - REPO_ENTRY
      errs << "#{label} 有规范里没有的键：#{unknown.join('、')}（只能是 #{REPO_ENTRY.join(', ')}）" unless unknown.empty?
      present = e.keys & REPO_ENTRY
      errs << "#{label} 的键顺序应为 #{present.sort_by { |x| REPO_ENTRY.index(x) }.join(', ')}，现在是 #{present.join(', ')}" unless present == present.sort_by { |x| REPO_ENTRY.index(x) }
      %w[name path remote verified verify].each { |f| errs << "#{label} 缺少必备字段 #{f}" unless e.key?(f) }
      if e['name'].to_s =~ NAME_RE
        names << e['name']
      elsif e['name'].to_s !~ /未核实/
        errs << "#{label} 的 name 只能用小写字母、数字、连字符，现在是 #{e['name']}"
      end
      errs << "#{label} 的 verify（核实命令）不能为空" if e.key?('verify') && e['verify'].to_s.strip.empty?
      if e.key?('deploy') && !e['deploy'].is_a?(Hash)
        errs << "#{label} 的 deploy 必须是「键: 值」的形式，写法与顶层 deploy 段相同"
      end
      pending = unverified_paths(e.reject { |k, _| %w[verified verify].include?(k) }, "repos[#{e['name']}]", [])
      infos << "未核实的值（CLI 会拒绝使用）：#{pending.join('、')}" unless pending.empty?
      undated << e['name'].to_s if e['verified'].to_s.start_with?('未核实')
    end
    dups = names.group_by(&:itself).select { |_n, xs| xs.size > 1 }.keys
    errs << "repos 里有重名的代码库：#{dups.join('、')}" unless dups.empty?
    infos << "repos 里的 #{undated.join('、')} 还没有核实日期（verified 仍是「未核实」）" unless undated.empty?
  end
  if doc.key?('sources') && !doc['sources'].nil?
    unless doc['sources'].is_a?(Hash)
      errs << 'sources 段必须写成「来源 key: {取值}」的形式'
    else
      doc['sources'].each do |skey, binding|
        label = "sources 段的 #{skey}"
        unless File.file?(source_path(skey.to_s))
          errs << "#{label} 不是已登记的来源（#{source_path(skey)} 不存在）"
          next
        end
        fields = load_source(skey.to_s)['project_fields'] || []
        if binding.is_a?(Hash)
          unknown = binding.keys - fields - %w[verified verify]
          errs << "#{label} 有规范里没有的键：#{unknown.join('、')}（只能是 #{(fields + %w[verified verify]).join(', ')}）" unless unknown.empty?
          %w[verified verify].each { |f| errs << "#{label} 缺少必备字段 #{f}" unless binding.key?(f) }
          pending = unverified_paths(binding.reject { |k, _| %w[verified verify].include?(k) }, "sources.#{skey}", [])
          infos << "未核实的值（CLI 会拒绝使用）：#{pending.join('、')}" unless pending.empty?
        else
          errs << "#{label} 必须是「键: 值」的形式"
        end
      end
    end
  end
  if doc.key?('members')
    (doc['members'].is_a?(Array) ? doc['members'] : []).each_with_index do |m, i|
      next if m.is_a?(Hash) && m.keys == %w[part name zentao]
      errs << "members 第 #{i + 1} 条的键应依次为 part、name、zentao，现在是 #{m.is_a?(Hash) ? m.keys.join(', ') : '不是「键: 值」的形式'}"
    end
  end

  missing = ORDER.select { |k| SPEC[k]['fact'] && !doc.key?(k) }
  unless missing.empty?
    infos << "还没登记的能力（用到时用 env init #{name} --with <段名> 补上）：#{missing.join(', ')}"
  end
  warns << "repo 目录不存在：#{doc['repo']}" if doc['repo'] && !File.directory?(doc['repo'].to_s)
  [errs, warns, infos]
end

def print_report(path, result)
  errs, warns, infos = result
  if errs.empty?
    puts "[通过] #{File.basename(path)}"
  else
    puts "[不合规] #{File.basename(path)}"
    errs.each { |e| puts "  - #{e}" }
  end
  warns.each { |w| puts "  提醒：#{w}" }
  infos.each { |i| puts "  #{i}" }
end

case mode
when 'json'
  file = ARGV[3]
  abort '[env] 缺少项目文件路径' unless file
  errs, warns, = check_project(file)
  errs.each { |e| warn "[env] #{File.basename(file)} 不合规：#{e}" }
  abort "[env] #{file} 不符合规范，先运行 env check 修复再用" unless errs.empty?
  warns.each { |w| warn "[env] 提醒：#{w}" }
  doc = YAML.load_file(file) || {}
  begin
    resolve_platforms!(doc)
  rescue StandardError => e
    abort "[env] 引用的平台文件无法读取：#{e.message.lines.first.to_s.strip}"
  end
  puts JSON.generate(doc)

when 'check'
  files = ARGV[3..-1] || []
  errors = []
  if files.empty?
    index_path = File.join(root, 'index.yaml')
    projects = {}
    begin
      projects = (YAML.load_file(index_path) || {})['projects'] || {}
    rescue StandardError => e
      errors << "index.yaml 不是合法 YAML：#{e.message.lines.first.to_s.strip}"
    end
    files = Dir[File.join(root, 'projects', '*.yaml')].sort
    names = files.map { |f| File.basename(f, '.yaml') }
    registered = projects.keys.map(&:to_s)
    (names - registered).each { |n| errors << "projects/#{n}.yaml 没有登记到 index.yaml 的 projects 下" }
    (registered - names).each { |n| errors << "index.yaml 登记了 #{n}，但 projects/#{n}.yaml 不存在" }
    projects.each do |k, v|
      expected = "projects/#{k}.yaml"
      errors << "index.yaml 里 #{k} 的 file 应为 #{expected}" unless v.is_a?(Hash) && v['file'].to_s == expected
    end
  end
  files.each { |f| print_report(f, check_project(f)) }
  errors.each { |e| puts "[不合规] #{e}" }
  bad = files.count { |f| !check_project(f)[0].empty? } + errors.size
  puts bad.zero? ? "全部 #{files.size} 个项目文件符合规范" : "共 #{bad} 处不合规，改完重新运行 env check"
  exit 1 unless bad.zero?

when 'init'
  key, repo, purpose, with = ARGV[3], ARGV[4], ARGV[5], ARGV[6] || ''
  abort '[env] 缺少项目名：env init <项目> ...' unless key
  abort '[env] 项目 key 只能用小写字母、数字、连字符' unless key =~ /\A[a-z0-9][a-z0-9-]*\z/
  wanted = with.split(',').map(&:strip).reject(&:empty?)
  bad = wanted - SKELETONS.keys
  abort "[env] --with 只接受这些段：#{SKELETONS.keys.join(', ')}" unless bad.empty?

  path = File.join(root, 'projects', "#{key}.yaml")
  FileUtils.mkdir_p(File.dirname(path))
  created = !File.exist?(path)
  text = nil
  add = []
  if created
    if repo.to_s.empty? || purpose.to_s.strip.empty?
      abort '[env] 新建项目要提供仓库路径和用途：env init <项目> --repo <目录> --purpose <用途>'
    end
    abort "[env] 仓库目录不存在：#{repo}" unless File.directory?(repo)
    purpose = purpose.strip
    text = "key: #{scalar(key)}\npurpose: #{scalar(purpose)}\nrepo: #{scalar(File.realpath(repo))}\n"
    wanted.each { |s| text += "\n" + SKELETONS[s] }
  else
    if (!repo.to_s.empty? && !same_dir?(repo, Dir.pwd)) || !purpose.to_s.strip.empty?
      abort "[env] #{path} 已存在；已有的值不通过 env init 修改，请直接编辑文件"
    end
    errs, = check_project(path)
    abort "[env] #{path} 不符合规范，先运行 env check #{key} 修复，再补段落" unless errs.empty?
    existing = YAML.load_file(path).keys
    add = wanted.reject { |s| existing.include?(s) }
    unless add.empty?
      lines = File.read(path).lines
      # 从后往前插，前面段落的位置不受影响；每个段落插在规范顺序里排在它后面的第一个已有段落之前
      add.sort_by { |s| -ORDER.index(s) }.each do |s|
        top = {}
        lines.each_with_index do |line, i|
          m = /\A([A-Za-z_][A-Za-z0-9_]*):/.match(line)
          top[i] = m[1] if m
        end
        later = top.find { |_i, k| ORDER.index(k) > ORDER.index(s) }
        at = later ? later[0] : lines.size
        prefix = lines[at - 1] == "\n" ? [] : ["\n"]
        suffix = later ? ["\n"] : []
        lines.insert(at, *prefix, SKELETONS[s], *suffix)
      end
      text = lines.join
    end
  end
  if text
    tmp = "#{path}.init-tmp"
    File.write(tmp, text)
    errs, = check_project(tmp, key)
    File.delete(tmp)
    abort "[env] 生成结果不符合规范，未写入：#{errs.first}" unless errs.empty?
    File.write(path, text)
  end

  index_path = File.join(root, 'index.yaml')
  projects = (YAML.load_file(index_path) || {})['projects'] ||= {}
  if projects.key?(key)
    unless projects[key].is_a?(Hash) && projects[key]['file'].to_s == "projects/#{key}.yaml"
      abort "[env] index.yaml 里 #{key} 指向的不是 #{path}，请先处理"
    end
  else
    purpose = YAML.load_file(path)['purpose'] if purpose.to_s.strip.empty?
    entry = "  #{key}:\n    file: projects/#{key}.yaml\n    purpose: #{scalar(purpose)}\n"
    lines = File.read(index_path).lines
    at = lines.index { |l| l =~ /\Aprojects:\s*(#.*)?\z/ }
    abort "[env] #{index_path} 里找不到顶层键 projects" unless at
    at += 1
    at += 1 while at < lines.size && lines[at] =~ /\A\s*#/
    lines.insert(at, entry)
    File.write(index_path, lines.join)
    puts "已登记到 index.yaml：#{key}"
  end
  if created
    puts "已创建 #{path}"
  elsif add.any?
    puts "已在 #{path} 补上段落：#{add.join(', ')}"
  else
    puts "#{path} 已存在，未改动"
  end
  if text
    puts '下一步：打开文件，把「未核实」换成核实过的值，并填写该段的 verified（日期）和 verify（核实命令）；然后运行 env check '"#{key}"
  end

else
  abort "[env] 未知模式 #{mode}（json / check / init）"
end
