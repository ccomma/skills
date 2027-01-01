# 注册表脚本共用的小函数：registry.rb 与 catalog.rb 都 require 这个文件
require 'date'

Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8
ARGV.map! { |a| a.dup.force_encoding(Encoding::UTF_8) }

# 输出一个标量：能安全地写成裸值就写裸值（和手写的文件一致），否则按 YAML 规则加引号
def scalar(value)
  s = value.to_s
  plain = s =~ /\A[^!&*\[\]{}|>'"%@`#:,\s-][^#:]*\S\z/ && s !~ /\A(?:true|false|nil|null|yes|no|on|off|\d[\d.]*)\z/i
  plain ? s : s.to_yaml.sub(/\A---\s*/, '').chomp
end

# verified 可能是日期，也可能是「2026-12-21（备注）」这样的字符串；取开头的日期
def parse_date(value)
  return value if value.is_a?(Date)
  m = /\A(\d{4})-(\d{2})-(\d{2})/.match(value.to_s)
  m && Date.new(m[1].to_i, m[2].to_i, m[3].to_i)
rescue ArgumentError
  nil
end

# 找出所有值为「未核实」的路径
def unverified_paths(value, path, out)
  case value
  when Hash then value.each { |k, x| unverified_paths(x, "#{path}.#{k}", out) }
  when Array then value.each_with_index { |x, i| unverified_paths(x, "#{path}[#{i}]", out) }
  when String then out << path.sub(/\A\./, '') if value.include?('未核实')
  end
  out
end

def each_scalar(value, path, &block)
  case value
  when Hash
    value.each { |k, x| each_scalar(x, path.empty? ? k.to_s : "#{path}.#{k}", &block) }
  when Array
    value.each_with_index { |x, i| each_scalar(x, "#{path}[#{i}]", &block) }
  else
    block.call(path, value)
  end
end

# 疑似明文密钥：不含空白、长度不小于 8、同时含字母和数字的值（取用方式的说明里都有空格或中文，不会命中）
# 飞书 open_id（ou_ / on_ / oc_ 开头，后面是 32 位小写十六进制）是标识，不是凭证，不算
def secret_like?(value)
  return false unless value.is_a?(String)
  return false if value =~ /\A(?:ou|on|oc)_[0-9a-f]{32}\z/
  return true if value.include?('-----BEGIN')
  value !~ /\s/ && value.length >= 8 && value =~ /[A-Za-z]/ && value =~ /\d/
end

# verified 与 verify 的通用检查；返回错误列表
def check_verified(section, label)
  errs = []
  verified = section['verified']
  date = verified.nil? ? nil : parse_date(verified)
  if verified.nil?
    errs << "#{label} 缺少 verified（核实日期）"
  elsif !verified.to_s.start_with?('未核实') && date.nil?
    errs << "#{label} 的 verified 要以日期 YYYY-MM-DD 开头，现在是：#{verified}"
  end
  errs << "#{label} 缺少 verify（可执行的核实命令）" if section['verify'].to_s.strip.empty?
  errs
end

# 流程步骤的 confirm：写 yes / no，或不加引号的 yes / no（YAML 会读成 true / false）
def confirm?(value)
  value == true || value.to_s == 'yes'
end

# 两个路径指向同一个目录（/tmp 是 /private/tmp 的符号链接，所以要比真实路径）
def same_dir?(a, b)
  File.expand_path(a) == File.expand_path(b) ||
    (File.directory?(a) && File.directory?(b) && File.realpath(a) == File.realpath(b))
rescue StandardError
  false
end
