#!/usr/bin/env python3
"""把 scan_routes.py 的扫描结果转成 Markdown 接口文档的骨架，供填充说明。

只在代码已经存在时使用。用法：
    python3 draft_doc.py <scan.json> --out <输出目录> [--module 路径片段 ...]

每个模块生成一个 Markdown 文件，另生成 endpoints.txt 列出全部接口（每行以「方法 路径」开头，可直接传给 check_doc.py 的 --endpoints）。
骨架里需要人工补充的地方都标为 TODO：模块名、接口名、状态、说明列、错误码、示例。
返回值是 Map 的接口，返回数据表整表标 TODO，需要读源码补全。
写完后用 check_doc.py 检查。
"""
import argparse
import json
import os
import re

INDENT = ''


def cell(s):
    """转义单元格里的竖线。"""
    return str(s).replace('|', '\\|')


def name_of(path):
    return path.replace('[]', '').split('.')[-1]


def short_type(t):
    return t.split('.')[-1] if '.' in t and '<' not in t else t


def draft_endpoint(e, errors):
    s = f'### {e["method"]} {e["path"]}　【接口名】\n\n'
    s += f'状态：TODO　｜　权限：{e["permission"]}\n\n'
    s += f'说明：TODO\n\n'
    s += f'> 源码：`{e["source"]}` 的 `{e["handler"]}` 方法\n\n'
    s += '**请求参数**\n\n'
    s += '| 参数 | 位置 | 类型 | 必填 | 说明 |\n|---|---|---|---|---|\n'
    rows = []
    for v in e.get('path_vars', []):
        rows.append((f'`{v["name"]}`', '路径', short_type(v['json_type']), '是', 'TODO'))
    for p in e.get('params', []):
        rows.append((f'`{p["name"]}`', 'query', short_type(p['json_type']),
                     '是' if p.get('required', True) else '否', 'TODO'))
    for f in e.get('query_fields', []):
        note = ('注解：' + f['notes'] + '。' if f['notes'] else '') + 'TODO'
        rows.append((f'`{f["path"]}`', 'query', short_type(f['json_type']),
                     '是' if f.get('required') else '否', note))
    for f in e.get('body_fields', []):
        note = ('注解：' + f['notes'] + '。' if f['notes'] else '') + 'TODO'
        rows.append((f'`{f["path"]}`', 'body', short_type(f['json_type']),
                     '是' if f.get('required') else '否', note))
    s += ''.join('| ' + ' | '.join(cell(c) for c in r) + ' |\n' for r in rows) if rows else '无入参\n'
    s += '\n**返回数据 `data`**\n\n'
    s += '| 字段 | 类型 | 说明 |\n|---|---|---|\n'
    if not e.get('response'):
        s += '成功时 `data` 为 `null`\n'
    elif e['response'].startswith('Map') or e['response'] in ('ResponseEntity', 'Object'):
        s += '| TODO | object | 返回值是 Map，键名无法静态解析。读上面的源码方法及其调用的 Service，找出 Map.of / put 的键，逐行列出 |\n'
    else:
        s += ''.join(f'| `{cell(f["path"])}` | {cell(short_type(f["json_type"]))} | '
                     + ('格式：' + cell(f['notes']) + '。' if f['notes'] else '') + 'TODO |\n'
                     for f in e['response_fields'])
    s += '\n**错误码**\n\n'
    s += '| 错误码 | HTTP 状态 | 触发条件 |\n|---|---|---|\n'
    if errors:
        s += ''.join(f'| `{c["code"]}` | TODO | {cell(c["message"])} |\n' for c in errors)
    else:
        s += '| TODO | | |\n'
    s += '\n**示例**\n\n```json\nTODO\n```\n\n'
    return s


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('scan', help='scan_routes.py 输出的 JSON')
    ap.add_argument('--out', required=True, help='输出目录')
    ap.add_argument('--module', action='append', default=[], help='只处理这些模块（路径片段），可重复')
    a = ap.parse_args()
    d = json.load(open(a.scan, encoding='utf-8'))
    eps = [e for e in d['endpoints']
           if not a.module or any(m in e['module'] for m in a.module)]
    os.makedirs(a.out, exist_ok=True)
    by_mod = {}
    for e in eps:
        by_mod.setdefault(e['module'], []).append(e)
    index = ['# 接口清单', '']
    for mod, lst in by_mod.items():
        safe = re.sub(r'[\\/]+', '__', mod)
        errs = [c for c in d['error_codes'] if c['file'] in {e['source'] for e in lst}]
        body = f'## TODO：模块中文名（{mod}）\n\n' + ''.join(draft_endpoint(e, [c for c in errs if c['file'] == e['source']]) for e in lst)
        with open(os.path.join(a.out, safe + '.md'), 'w', encoding='utf-8') as fh:
            fh.write(body)
        index.append(f'## {mod}  →  {safe}.md（{len(lst)} 个）')
        for e in lst:
            index.append(f'{e["method"]} {e["path"]}  {e["handler"]}  权限 {e["permission"]}  '
                         f'返回 {e.get("response") or "无"}  （{e["source"]}#{e["handler"]}）')
        index.append('')
    keys = d.get('config_keys', [])
    if keys:
        index += ['## 代码读取的配置项', ''] + [f'- `{k}`' for k in keys]
    with open(os.path.join(a.out, 'endpoints.txt'), 'w', encoding='utf-8') as fh:
        fh.write('\n'.join(index))
    print(f'已生成 {len(by_mod)} 个模块文件、{len(eps)} 个接口的骨架，目录：{a.out}')


if __name__ == '__main__':
    main()
