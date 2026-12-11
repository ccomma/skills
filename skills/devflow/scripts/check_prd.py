#!/usr/bin/env python3
"""核对文档和 PRD：引用的章节号是否存在，PRD 的章节有没有被漏掉。

用法：
    python3 check_prd.py <任务拆分或技术方案.md> <PRD全文.txt>

PRD 全文文件是纯文本：每个标题单独占一行，以章节号开头，例如「2.4 授权和下单」「3 场景、会员与付款工具」。
从云文档取下来后先转成这种格式再保存。任务拆分和技术方案都可以核对。核对的内容：
  1. 文档里引用的 PRD 章节号（「PRD 2.4」「PRD 2.1、2.2」「PRD 第 2 节」）在 PRD 全文里有没有对应的标题
  2. PRD 的二级章节里，哪些没有在文档里被引用
  3. 技术方案的小节里，哪些没有引用任何 PRD 章节（只核对技术方案）
  4. 有「PRD 出处」一栏的文档（任务拆分）里，哪些任务的这一栏没有写 PRD 章节

第 1、4 类有问题时退出码是 1。第 2、3 类只列出来，退出码不受影响：不属于本次范围的章节、只来自会议结论的小节，
本来就可以不引用，由写方案的人逐个确认。

这个脚本只比较章节号。规则写得和 PRD 原文是不是一个意思，要在写规则时对照原文，脚本查不出来。
"""
import os
import re
import sys

SECTION = re.compile(r'^### (\d+\.\d+[a-z]?) ')
# 「PRD 2.4」「PRD 第 2 节」「PRD 2.1、2.2、2.4」「PRD 11.2 第 3 种情况」；
# 前面带着名称的「营销 PRD 9.6」「产品域 PRD 18.3」指的是别的 PRD，只计数，不核对
REF = re.compile(r'([\u4e00-\u9fffA-Za-z]{1,8})? ?PRD\s*(?:第\s*)?(\d{1,2}(?:\.\d{1,2}){0,2}(?:\s*[、，,和及]\s*\d{1,2}(?:\.\d{1,2}){0,2})*)')
TITLE_LIMIT = 60  # 标题行的最长字数，超过的是正文


def read(path):
    if not path or not os.path.isfile(path):
        return None
    return open(path, encoding='utf-8').read().split('\n')


def sort_key(num):
    return [int(x) for x in num.split('.')]


def parse_prd(lines):
    """返回 {章节号: 标题}。「3.00 元」这类金额不当作章节号。"""
    headings = {}
    for line in lines:
        m = re.match(r'^(\d{1,2}(?:\.\d{1,2}){0,2})\s+(\S.*)$', line.strip())
        if not m or len(line.strip()) > TITLE_LIMIT:
            continue
        num, title = m.group(1), m.group(2).strip()
        if len(num.split('.')) > 1 and any(len(p) > 1 and p.startswith('0') for p in num.split('.')[1:]):
            continue
        headings.setdefault(num, title)
    return headings


def parse_design(lines):
    """返回 (引用, 小节, 其他 PRD 的引用数)。引用：[(小节号, 章节号)]；小节：[小节号]，按出现的顺序。代码块里的内容不算。"""
    refs, sections, cur, code, others = [], [], None, False, 0
    for line in lines:
        if line.lstrip().startswith('```'):
            code = not code
            continue
        if code:
            continue
        m = SECTION.match(line)
        if m:
            cur = m.group(1)
            sections.append(cur)
            continue
        for prefix, group in REF.findall(line):
            if prefix:
                others += 1
                continue
            for num in re.findall(r'\d{1,2}(?:\.\d{1,2}){0,2}', group):
                refs.append((cur, num))
    return refs, sections, others


def blank_sources(lines):
    """任务拆分里「PRD 出处」没有写 PRD 章节的任务编号。"""
    col, tasks = None, []
    for line in lines:
        c = [x.strip() for x in line.strip().strip('|').split('|')]
        if col is None:
            if 'PRD 出处' in c:
                col = c.index('PRD 出处')
            continue
        if c and re.fullmatch(r'\d+\.\d+[a-z]?', c[0]) and len(c) > col and 'PRD' not in c[col]:
            tasks.append(c[0])
    return tasks if col is not None else []


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)
    design_lines, prd_lines = read(sys.argv[1]), read(sys.argv[2])
    if design_lines is None:
        print(f'读不到技术方案：{sys.argv[1]}')
        sys.exit(1)
    if prd_lines is None:
        print(f'读不到 PRD 全文：{sys.argv[2]}')
        sys.exit(1)
    headings = parse_prd(prd_lines)
    refs, sections, others = parse_design(design_lines)
    if not headings:
        print('PRD 全文里没有读到章节标题。每个标题要单独占一行，以章节号开头，例如「2.4 授权和下单」')
        sys.exit(1)

    blanks = blank_sources(design_lines)
    problems = [f'任务 {t} 的「PRD 出处」没有写 PRD 章节' for t in blanks]
    # 1 引用的章节号是否存在
    seen = []
    for sec, num in refs:
        if num not in headings and (sec, num) not in seen:
            seen.append((sec, num))
            where = f'技术方案 {sec} ' if sec else '文档开头'
            problems.append(f'{where}引用了 PRD {num}，PRD 全文里没有这个章节的标题')

    # 2 PRD 的二级章节有没有被引用
    cited = {num for _, num in refs}
    uncovered = [n for n in headings if '.' in n and n.count('.') == 1 and n not in cited and not n.startswith(('15.', '16.', '17.', '18.'))]
    uncovered.sort(key=sort_key)

    # 3 没有引用 PRD 的小节
    with_ref = {sec for sec, _ in refs if sec}
    no_ref = [s for s in sections if s not in with_ref]

    if problems:
        print(f'PRD 核对发现 {len(problems)} 处问题：')
        for p in problems:
            print('  - ' + p)
    else:
        print(f'PRD 核对通过：文档引用了 PRD 的 {len(cited)} 个章节，章节号都存在')
    print(f'说明：PRD 全文共 {len(headings)} 个章节标题，其中二级章节 {sum(1 for n in headings if n.count(".") == 1)} 个')
    if uncovered:
        print(f'PRD 里有 {len(uncovered)} 个二级章节没有被这份文档引用，逐个确认是不属于本次范围还是漏了：')
        for n in uncovered:
            print(f'  - PRD {n} {headings[n]}')
    if no_ref:
        print(f'技术方案里有 {len(no_ref)} 个小节没有引用 PRD 章节，确认是只来自会议结论还是漏写出处：')
        for s in no_ref:
            print(f'  - {s}')
    if others:
        print(f'说明：另有 {others} 处写的是「营销 PRD 9.6」这类其他 PRD 的章节，没有核对')
    if blanks:
        print(f'任务拆分里有 {len(blanks)} 个任务的「PRD 出处」没有写 PRD 章节，见上面的问题')
    sys.exit(1 if problems else 0)


if __name__ == '__main__':
    main()
