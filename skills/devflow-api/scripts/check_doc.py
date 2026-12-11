#!/usr/bin/env python3
"""检查 Markdown 接口文档草稿是否完整。

用法：
    python3 check_doc.py <Markdown 文件或目录> ... [--scan scan.json | --endpoints 清单.txt]

Markdown 文件按文档顺序传入；传入目录时按文件名排序取其中的 .md。
检查项：
    1. 没有遗留 TODO
    2. 标题层级连续
    3. 每个接口标题（### 方法 路径）下都有状态、请求参数、返回数据、错误码、示例
    4. 表格每行的列数与表头一致
    5. 传入 --scan（代码扫描结果）或 --endpoints（接口清单，每行「方法 路径」）时，
       对比文档里的接口，列出遗漏和多出的
说明写得是否正确不在检查范围内，需要人工复核。
"""
import argparse
import glob
import json
import os
import re
import sys

METHODS = 'GET|POST|PUT|DELETE|PATCH'
HEADING_RE = re.compile(r'^(#{1,6})\s+(.*?)\s*$')
ENDPOINT_RE = re.compile(rf'^(?:{METHODS})\s+(/\S+)')
REQUIRED = ['状态：', '**请求参数**', '**返回数据', '**错误码**', '**示例**']


def blank_code_blocks(text):
    """把代码块内容置空但保留行数，避免示例里的内容被当成标题或表格。"""
    out, inside = [], False
    for line in text.split('\n'):
        if line.lstrip().startswith('```'):
            inside = not inside
            out.append('')
        else:
            out.append('' if inside else line)
    return '\n'.join(out)


def load(paths, problems):
    files = []
    for p in paths:
        if os.path.isdir(p):
            files += sorted(glob.glob(os.path.join(p, '*.md')))
        else:
            files.append(p)
    parts = []
    for f in files:
        t = open(f, encoding='utf-8').read()
        parts.append((f, t))
        for m in re.finditer(r'TODO', t):
            problems.append(f'{os.path.basename(f)}:{t.count(chr(10), 0, m.start()) + 1}: 还有 TODO 未填写')
    return parts


def check_tables(f, plain, problems):
    """表格每行的列数要与表头一致。"""
    rows, start = [], 0
    lines = plain.split('\n')
    for i, line in enumerate(lines + ['']):
        if line.lstrip().startswith('|'):
            if not rows:
                start = i
            rows.append(len(re.split(r'(?<!\\)\|', line.strip().strip('|'))))
        elif rows:
            if len(set(rows)) > 1:
                problems.append(f'{os.path.basename(f)}:{start + 1}: 表格列数不一致（应为 {rows[0]} 列）')
            rows = []


def check_headings(parts, problems):
    """返回 (level, 文本, 正文) 列表，并检查层级连续。"""
    sections, prev = [], None
    for f, t in parts:
        plain = blank_code_blocks(t)
        check_tables(f, plain, problems)
        lines = plain.split('\n')
        cur = None
        for line in lines:
            m = HEADING_RE.match(line)
            if m:
                level = len(m.group(1))
                if prev is not None and level > prev + 1:
                    problems.append(f'{os.path.basename(f)}: 标题层级跳跃：h{prev} 之后直接出现 h{level}（{m.group(2)}）')
                prev = level
                cur = [level, m.group(2), []]
                sections.append(cur)
            elif cur is not None:
                cur[2].append(line)
    return [(lv, txt, '\n'.join(body)) for lv, txt, body in sections]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('paths', nargs='+', help='Markdown 文件或目录，按文档顺序传入')
    ap.add_argument('--scan', help='scan_routes.py 输出的 JSON')
    ap.add_argument('--endpoints', help='接口清单文件，每行以「方法 路径」开头')
    a = ap.parse_args()
    problems = []
    parts = load(a.paths, problems)
    sections = check_headings(parts, problems)
    endpoints = []
    for level, title, body in sections:
        m = ENDPOINT_RE.match(title)
        if not m:
            continue
        ep = m.group(0)
        endpoints.append(ep)
        for r in REQUIRED:
            if r not in body:
                problems.append(f'{ep}: 缺少「{r.strip("*：")}」')
    if a.scan and a.endpoints:
        problems.append('--scan 和 --endpoints 只能传一个')
    elif a.scan or a.endpoints:
        if a.scan:
            d = json.load(open(a.scan, encoding='utf-8'))
            scanned = {f'{e["method"]} {e["path"]}': e['module'] for e in d['endpoints']}
            mods = {scanned[e] for e in endpoints if e in scanned}
            expected = {e for e, m in scanned.items() if m in mods}
        else:
            expected = set()
            for line in open(a.endpoints, encoding='utf-8'):
                m = re.match(rf'\s*(?:{METHODS})\s+(/\S+)', line)
                if m:
                    expected.add(m.group(0))
        for x in sorted(expected - set(endpoints)):
            problems.append(f'接口在清单里但文档没写：{x}')
        for x in sorted(set(endpoints) - expected):
            problems.append(f'文档里的接口不在清单里：{x}')
    full = '\n'.join(t for _, t in parts)
    print(f'检查了 {len(parts)} 个文件：{len(endpoints)} 个接口，{len(re.findall(r"^\|[-| ]+\|$", full, re.M))} 张表，'
          f'{full.count("```") // 2} 个代码块')
    if problems:
        print(f'发现 {len(problems)} 个问题：')
        for p in problems:
            print('  - ' + p)
        sys.exit(1)
    print('检查通过')


if __name__ == '__main__':
    main()
