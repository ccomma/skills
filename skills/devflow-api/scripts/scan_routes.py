#!/usr/bin/env python3
"""扫描 Spring Controller，产出接口清单、出入参字段骨架、错误码与配置开关（JSON）。

用法：
    python3 scan_routes.py <源码根目录> [--out scan.json] [--package 子包路径 ...]

源码根目录指包含 Java 包的目录（如 src/main/java）。--package 用来限定范围，
值是路径片段，如 payment/cashier，可重复传入。

输出 JSON：
    endpoints[]  每个 HTTP 接口：method, path, handler, permission, params, body, query, response, module, source
    types{}       record / 模型类名 -> fields[]（name, type, json_type, required, notes）
    error_codes[] {code, message, file}
    config_keys[] 代码里读取的配置项

Map<String,Object> 这类返回值无法静态解析，response 为 "Map"，
需要读 handler 及其调用的 Service 里的 Map.of / put 取键名。
"""
import argparse
import json
import os
import re
import sys

MAPPING_RE = re.compile(r'@(Get|Post|Put|Delete|Patch|Request)Mapping\b')
CONTROLLER_RE = re.compile(r'@RequestMapping\s*\(\s*(?:value\s*=\s*)?\{?\s*"([^"]*)"')
PRIMITIVES = {'long', 'int', 'boolean', 'double'}


def balanced(text, start, open_ch, close_ch):
    """返回从 start（必须是 open_ch）起配对的闭合下标，找不到返回 -1。"""
    depth = 0
    for i in range(start, len(text)):
        c = text[i]
        if c == open_ch:
            depth += 1
        elif c == close_ch:
            depth -= 1
            if depth == 0:
                return i
    return -1


def strip_comments(src):
    """去掉 // 与 /* */ 注释，保留字符串字面量。"""
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if c == '"':
            j = i + 1
            while j < n and src[j] != '"':
                j += 2 if src[j] == '\\' else 1
            out.append(src[i:j + 1])
            i = j + 1
        elif src.startswith('//', i):
            j = src.find('\n', i)
            i = n if j < 0 else j
        elif src.startswith('/*', i):
            j = src.find('*/', i)
            i = n if j < 0 else j + 2
        else:
            out.append(c)
            i += 1
    return ''.join(out)


def split_top(text, sep=','):
    """按顶层分隔符切分，忽略括号、尖括号与字符串内的分隔符。"""
    parts, depth, cur, i = [], 0, [], 0
    while i < len(text):
        c = text[i]
        if c == '"':
            j = i + 1
            while j < len(text) and text[j] != '"':
                j += 2 if text[j] == '\\' else 1
            cur.append(text[i:j + 1])
            i = j + 1
            continue
        if c in '({[<':
            depth += 1
        elif c in ')}]>':
            depth -= 1
        if c == sep and depth == 0:
            parts.append(''.join(cur).strip())
            cur = []
        else:
            cur.append(c)
        i += 1
    if ''.join(cur).strip():
        parts.append(''.join(cur).strip())
    return parts


def read_annotations(text):
    """取参数/字段文本开头的注解列表，返回 (annotations, rest)。"""
    anns = []
    text = text.strip()
    while text.startswith('@'):
        m = re.match(r'@(\w+)', text)
        anns.append(m.group(1))
        rest = text[m.end():].lstrip()
        if rest.startswith('('):
            end = balanced(rest, 0, '(', ')')
            anns[-1] += rest[:end + 1]
            text = rest[end + 1:].lstrip()
        else:
            text = rest
    return anns, text


def ann_args(ann):
    i = ann.find('(')
    return ann[i + 1:-1] if i >= 0 else ''


def parse_component(text):
    """解析「注解 类型 名称」，返回 dict 或 None。"""
    anns, rest = read_annotations(text)
    m = re.match(r'^([\w.<>\[\],\s?]+?)\s+(\w+)$', rest.strip())
    if not m:
        return None
    return {'annotations': anns, 'type': m.group(1).strip(), 'name': m.group(2)}


def field_notes(comp):
    """由校验注解推导「必填」与说明片段。"""
    notes, required = [], False
    for a in comp['annotations']:
        name = re.match(r'(\w+)', a).group(1)
        args = ann_args(a)
        if name in ('NotNull', 'NotBlank', 'NotEmpty'):
            required = True
            if name == 'NotEmpty':
                notes.append('至少一个')
        elif name == 'Positive':
            notes.append('必须大于 0')
        elif name == 'Size':
            mx = re.search(r'max\s*=\s*(\d+)', args)
            mn = re.search(r'min\s*=\s*(\d+)', args)
            if mx:
                notes.append(f'最长 {mx.group(1)} 字')
            if mn:
                notes.append(f'最短 {mn.group(1)} 字')
        elif name == 'Pattern':
            rg = re.search(r'regexp\s*=\s*"([^"]*)"', args)
            if rg:
                notes.append('须匹配 ' + rg.group(1))
        elif name == 'JsonFormat':
            p = re.search(r'pattern\s*=\s*"([^"]*)"', args)
            if p:
                notes.append('格式 ' + p.group(1))
        elif name == 'DateTimeFormat':
            p = re.search(r'(pattern|iso)\s*=\s*([\w."]+)', args)
            if p:
                notes.append('日期格式 ' + p.group(2).strip('"'))
        elif name == 'JsonProperty':
            v = re.search(r'"([^"]*)"', args)
            if v:
                notes.append('序列化名 ' + v.group(1))
    return required, '；'.join(notes)


def json_type(java_type, generic_map=None):
    """把 Java 类型转成文档里的类型名；泛型变量按 generic_map 替换。"""
    t = java_type.strip()
    if generic_map:
        t = re.sub(r'\b(' + '|'.join(map(re.escape, generic_map)) + r')\b', lambda m: generic_map[m.group(1)], t)
    base = t.split('<')[0]
    if base.endswith('[]'):
        return 'array<' + json_type(base[:-2], generic_map) + '>'
    if base in PRIMITIVES:
        return 'long' if base == 'int' else base
    for pat, rep in [
            (r'Long|Integer|Short', 'long'), (r'String|CharSequence', 'string'),
            (r'Boolean', 'boolean'), (r'BigDecimal|Double|Float', 'decimal'),
            (r'LocalDate', 'date'), (r'LocalDateTime|Instant|OffsetDateTime', 'datetime'),
            (r'MultipartFile|Resource|byte', 'binary')]:
        if re.fullmatch(pat, base):
            return rep
    inner = re.fullmatch(r'(?:List|Set|Collection)<(.+)>', t)
    if inner:
        return 'array<' + json_type(inner.group(1), generic_map) + '>'
    if base == 'Map':
        return 'object'
    return t


def index_types(root):
    """索引全部 record 与带注解字段的模型类。"""
    types = {}
    for dirpath, _, files in os.walk(root):
        if any(seg in dirpath.split(os.sep) for seg in ('target', 'build', 'test')):
            continue
        for fn in files:
            if not fn.endswith('.java'):
                continue
            path = os.path.join(dirpath, fn)
            src = strip_comments(open(path, encoding='utf-8', errors='ignore').read())
            rel = os.path.relpath(path, root)
            for m in re.finditer(r'\brecord\s+(\w+)\s*(?:<([^>]*)>)?\s*\(', src):
                name, generics = m.group(1), m.group(2)
                end = balanced(src, m.end() - 1, '(', ')')
                if end < 0:
                    continue
                fields = []
                for part in split_top(src[m.end():end]):
                    comp = parse_component(part)
                    if comp:
                        required, notes = field_notes(comp)
                        fields.append({'name': comp['name'], 'type': comp['type'], 'json_type': json_type(comp['type']),
                                       'required': required, 'notes': notes})
                outer = re.findall(r'\bclass\s+(\w+)', src[:m.start()])  # 只认外部 class，避免把前一个 record 当成外部类
                key = (outer[-1] + '.' + name) if outer and outer[-1] != name else name
                types[key] = {'kind': 'record', 'generics': [g.strip().split()[-1] for g in split_top(generics or '')],
                               'fields': fields, 'source': rel}
            for m in re.finditer(r'\bclass\s+(\w+)\s*(?:<[^>]*>)?[^{]*\{', src):
                name = m.group(1)
                end = balanced(src, m.end() - 1, '{', '}')
                body = src[m.end():end]
                fields = []
                for fm in re.finditer(r'((?:@\w+(?:\([^)]*\))?\s*)*)private\s+(?:final\s+)?([\w.<>\[\], ]+?)\s+(\w+)\s*;', body):
                    comp = parse_component(fm.group(1) + ' ' + fm.group(2) + ' ' + fm.group(3))
                    if comp:
                        required, notes = field_notes(comp)
                        fields.append({'name': comp['name'], 'type': comp['type'], 'json_type': json_type(comp['type']),
                                       'required': required, 'notes': notes})
                if fields and name not in types:
                    types[name] = {'kind': 'class', 'generics': [], 'fields': fields, 'source': rel}
    return types


def module_dir(path, root):
    """Controller 所在模块目录：web/controller 子目录的上一级。"""
    d = os.path.relpath(os.path.dirname(path), root)
    parts = d.split(os.sep)
    if parts and parts[-1].lower() in ('web', 'controller', 'controllers', 'api', 'internal'):
        parts = parts[:-1]
    return os.path.join(root, *parts) if parts else root


def collect_errors_and_config(module):
    errors, keys = {}, set()
    if not os.path.isdir(module):
        return [], []
    for dirpath, _, files in os.walk(module):
        for fn in files:
            if not fn.endswith('.java'):
                continue
            src = strip_comments(open(os.path.join(dirpath, fn), encoding='utf-8', errors='ignore').read())
            for m in re.finditer(r'new\s+\w*Exception\(\s*"([A-Z][A-Z_]{2,})"\s*,\s*"([^"]*)"', src):
                errors[(m.group(1), m.group(2))] = os.path.relpath(os.path.join(dirpath, fn), module)
            for m in re.finditer(r'\w+Exception\.\w+\(\s*(?:[^;"]*?,\s*)?"([A-Z][A-Z_]{2,})"\s*,\s*"([^"]*)"', src):
                errors[(m.group(1), m.group(2))] = os.path.relpath(os.path.join(dirpath, fn), module)
            for m in re.finditer(r'Exception\.of\(\s*"([^"]*)"', src):
                errors.setdefault(('BIZ_ERROR', m.group(1)), os.path.relpath(os.path.join(dirpath, fn), module))
            for m in re.finditer(r'@Value\("\$\{([^}:]+)', src):
                keys.add(m.group(1))
    return [{'code': c, 'message': msg, 'file': f} for (c, msg), f in sorted(errors.items())], sorted(keys)


def scan_controller(path, root, types):
    src = strip_comments(open(path, encoding='utf-8', errors='ignore').read())
    cm = CONTROLLER_RE.search(src)
    base = cm.group(1) if cm else ''
    endpoints = []
    for m in MAPPING_RE.finditer(src):
        kind = m.group(1)
        after = src[m.end():]
        args = ''
        if after.lstrip().startswith('('):
            s = m.end() + (len(after) - len(after.lstrip()))
            args = src[s + 1:balanced(src, s, '(', ')')]
        paths = re.findall(r'"([^"]*)"', args.split('method')[0]) if args else []
        sub = paths[0] if paths else ''
        if kind == 'Request':
            mm = re.search(r'RequestMethod\.(\w+)', args)
            if not mm:
                continue
            method = mm.group(1)
        else:
            method = kind.upper()
        sig_start = m.end() + (len(args) + 2 if args else 0)
        brace = src.find('{', sig_start)
        paren = src.find('(', sig_start)
        if brace < 0 or paren < 0 or paren > brace:
            continue
        params_src = src[paren + 1:balanced(src, paren, '(', ')')]
        head = src[sig_start:paren].strip()
        hm = re.search(r'([\w.<>,\s?]+?)\s+(\w+)\s*$', head)
        if not hm:
            continue
        ret, handler = hm.group(1).strip(), hm.group(2)
        body = src[brace:balanced(src, brace, '{', '}') + 1]
        endpoint = {'method': method, 'path': (base.rstrip('/') + '/' + sub.lstrip('/')).rstrip('/') or '/',
                    'handler': handler, 'source': os.path.relpath(path, root),
                    'module': os.path.relpath(module_dir(path, root), root), 'permission': '',
                    'params': [], 'path_vars': [], 'query': [], 'response': None}
        pm = re.search(r'UserContext\.require\(\s*(?:Perm\.(\w+))?', body)
        if pm:
            endpoint['permission'] = 'Perm.' + pm.group(1) if pm.group(1) else '登录'
        pa = re.search(r'@PreAuthorize\("([^"]*)"\)', src[max(0, m.start() - 200):m.end()])
        if pa:
            endpoint['permission'] = pa.group(1)
        for part in split_top(params_src):
            comp = parse_component(part)
            if not comp:
                continue
            anns = comp['annotations']
            loc = None
            for a in anns:
                nm = re.match(r'(\w+)', a).group(1)
                if nm in ('RequestBody', 'PathVariable', 'RequestParam', 'ModelAttribute', 'RequestHeader'):
                    loc = nm
                    a_args = ann_args(a)
                    break
            entry = {'name': comp['name'], 'type': comp['type'], 'json_type': json_type(comp['type'])}
            if loc == 'RequestBody':
                endpoint['body'] = comp['type']
            elif loc == 'PathVariable':
                entry['name'] = (re.search(r'"([^"]*)"', a_args) or [None, entry['name']])[1]
                endpoint['path_vars'].append(entry)
            elif loc == 'RequestParam':
                v = re.search(r'(?:value|name)\s*=\s*"([^"]*)"', a_args) or re.fullmatch(r'"([^"]*)"', a_args.strip())
                if v:
                    entry['name'] = v.group(1)
                entry['required'] = not re.search(r'required\s*=\s*false', a_args)
                dv = re.search(r'defaultValue\s*=\s*"([^"]*)"', a_args)
                if dv:
                    entry['default'] = dv.group(1)
                endpoint['params'].append(entry)
            elif loc == 'ModelAttribute':
                endpoint['query'] = comp['type']
            elif loc == 'RequestHeader':
                continue
            else:
                endpoint['params'].append(entry)
        am = re.search(r'ApiResult<(.+)>\s*$', ret)
        endpoint['response'] = am.group(1).strip() if am else None
        if endpoint['response'] == 'Void':
            endpoint['response'] = None
        endpoints.append(endpoint)
    return endpoints


def find_type(name, types, src_file=None, outer=None):
    """按「带外部类的全名 > 同文件 > 原名 > 其他」的顺序查找类型，返回索引键。"""
    cands = [k for k in types if k == name or k.endswith('.' + name)]
    if not cands:
        return None
    if outer and (outer + '.' + name) in cands:
        return outer + '.' + name
    same = [k for k in cands if src_file and types[k]['source'] == src_file]
    if same:
        return same[0]
    if name in cands:
        return name
    same = [k for k in cands if src_file and types[k]['source'] == src_file]
    return same[0] if same else cands[0]


def resolve(tname, types, generic_map=None, depth=0, max_depth=3, src_file=None):
    """把类型展开成带层级的字段列表，路径如 items[].tenantName、basic.settleNo。"""
    t = tname.strip()
    if generic_map:
        t = re.sub(r'\b(' + '|'.join(map(re.escape, generic_map)) + r')\b', lambda m: generic_map[m.group(1)], t)
    if depth > max_depth:
        return [{'path': '…', 'json_type': json_type(t), 'notes': '层级过深，未展开', 'required': False}]
    inner = re.fullmatch(r'(?:List|Set|Collection)<(.+)>', t)
    if inner:
        return [dict(f, path='[]' + f['path']) for f in resolve(inner.group(1), types, generic_map, depth, max_depth)]
    base = t.split('<')[0]
    key = find_type(base.split('.')[-1], types, src_file, base.split('.')[0] if '.' in base else None)
    info = types.get(key) if key else None
    if not info:
        return [{'path': '', 'json_type': json_type(t), 'notes': ''}]
    args = re.fullmatch(re.escape(base) + r'<(.+)>', t)
    base = key
    gmap = {}
    if args and info['generics']:
        for g, a in zip(info['generics'], split_top(args.group(1))):
            gmap[g] = a
    if generic_map:
        gmap = {k: re.sub(r'\b(' + '|'.join(map(re.escape, generic_map)) + r')\b', lambda m: generic_map[m.group(1)], v)
                for k, v in gmap.items()}
    out = []
    for f in info['fields']:
        child_type = f['type']
        if gmap:
            child_type = re.sub(r'\b(' + '|'.join(map(re.escape, gmap)) + r')\b', lambda m: gmap[m.group(1)], child_type)
        base_child = child_type.split('<')[0]
        # List<内部类> 这类字段：展开元素类型，路径加 []
        elem = re.fullmatch(r'(?:List|Set|Collection)<([\w.]+)>', child_type)
        en = elem.group(1) if elem else ''
        ek = find_type(en.split('.')[-1], types, info['source'], en.split('.')[0] if '.' in en else None) if elem else None
        if ek and ek != base:
            for c in resolve(elem.group(1), types, gmap, depth + 1, max_depth, info['source']):
                out.append({'path': f['name'] + '[]' + c['path'], 'json_type': c['json_type'], 'notes': c['notes'],
                            'required': c['required']})
        elif find_type(base_child.split('.')[-1], types, info['source'], base_child.split('.')[0] if '.' in base_child else None) not in (None, base):
            for c in resolve(child_type, types, gmap, depth + 1, max_depth, info['source']):
                joiner = '' if c['path'].startswith('[') else '.'
                out.append({'path': f['name'] + joiner + c['path'], 'json_type': c['json_type'], 'notes': c['notes'],
                            'required': c['required']})
        else:
            jt = json_type(child_type, gmap)
            if '.' in jt.split('<')[0]:
                jt = jt.split('.')[-1] if '<' not in jt else 'array<' + jt.split('<')[1].split('.')[-1]
            out.append({'path': f['name'], 'json_type': jt, 'notes': f['notes'], 'required': f['required']})
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('root', help='Java 源码根目录，如 src/main/java')
    ap.add_argument('--out', help='输出 JSON 文件；不传则打印到标准输出')
    ap.add_argument('--package', action='append', default=[], help='限定子包路径，可重复')
    a = ap.parse_args()
    root = os.path.abspath(a.root)
    types = index_types(root)
    endpoints, errors, keys = [], {}, set()
    for dirpath, _, files in os.walk(root):
        rel = os.path.relpath(dirpath, root)
        # 子包按路径片段匹配，不要求从包根开始，如 payment/cashier
        if a.package and not any(('/' + rel + '/').find('/' + p.strip('/') + '/') >= 0 for p in a.package):
            continue
        for fn in sorted(files):
            if not fn.endswith('Controller.java'):
                continue
            path = os.path.join(dirpath, fn)
            eps = scan_controller(path, root, types)
            if not eps:
                continue
            endpoints += eps
            errs, ks = collect_errors_and_config(module_dir(path, root))
            for e in errs:
                errors[(e['code'], e['message'], e['file'])] = e
            keys |= set(ks)
    for e in endpoints:
        if e.get('response') and e['response'] not in ('Map', 'ResponseEntity'):
            e['response_fields'] = resolve(e['response'], types)
            e.pop('response_fields', None) if False else None
        else:
            e['response_fields'] = []
        if e.get('query'):
            e['query_fields'] = resolve(e['query'], types)
        if e.get('body'):
            e['body_fields'] = resolve(e['body'], types)
    for e in endpoints:
        if not e['permission']:
            e['permission'] = '未显式校验'  # 代码里没有 UserContext.require / @PreAuthorize，需确认是否由拦截器统一鉴权
    out = {'source_root': root, 'endpoints': endpoints, 'types': types,
           'error_codes': list(errors.values()), 'config_keys': sorted(keys)}
    text = json.dumps(out, ensure_ascii=False, indent=2)
    if a.out:
        open(a.out, 'w', encoding='utf-8').write(text)
        n = len(endpoints)
        print(f'已写入 {a.out}：{n} 个接口，{len(types)} 个类型，{len(errors)} 条错误码，{len(keys)} 个配置项', file=sys.stderr)
    else:
        print(text)


if __name__ == '__main__':
    main()
