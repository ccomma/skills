#!/usr/bin/env python3
"""读取项目索引，判断项目处于哪个阶段，列出缺少的材料和可能过期的文档。

用法：
    python3 check_index.py <项目索引.md>

索引文件的格式见 SKILL.md。输出四部分：当前阶段、已有和缺少的材料、可能过期的文档、下一步。
退出码：0 表示判断完成（不论处于哪个阶段）；1 表示索引文件有格式问题。
"""
import os
import re
import sys

DOCS = ['任务拆分', '技术方案', '待确认清单', '排期矩阵', '接口文档']
# 每个文档依赖的上游文档。上游比它新，说明它可能过期。
UPSTREAM = {
    '技术方案': ['任务拆分'],
    '排期矩阵': ['任务拆分', '技术方案'],
    '接口文档': ['技术方案'],
}
# 阶段：编号、名称、负责的技能、还需要用户提供什么
STAGES = {
    0: ('0', '准备输入', None, 'PRD 的链接'),
    1: ('1', '任务拆分', 'devflow-tasks', '会议结论的链接（没有也可以；有的话请提供，PRD 与它有出入时以它为准）'),
    2: ('2', '技术方案', 'devflow-design', ''),
    3: ('3', '排期矩阵', 'devflow-schedule', '截止日期、每天可投入的小时数、不工作的日期'),
    4: ('4', '接口文档', 'devflow-api', ''),
    5: ('5', '编码', 'devflow-handoff', ''),
    6: ('6', '收尾', None, ''),
}
# 进入下一阶段要做的事，按负责的技能写；输出给用户看，不出现技能名
NEXT = {
    'devflow-tasks': '生成任务拆分',
    'devflow-design': '写技术方案和待确认清单',
    'devflow-schedule': '生成排期矩阵',
    'devflow-api': '写接口文档',
    'devflow-handoff': '开始编码（先确认哪些任务能做、先做哪一章，再为第一批任务准备任务卡、写代码）',
}
DATE_RE = re.compile(r'\d{4}-\d{2}-\d{2}')


def parse(path):
    """返回 (基本信息, 文档表, 问题列表)。基本信息如 PRD、代码仓库；文档表是 {名称: (位置, 日期, 备注)}。"""
    info, docs, problems = {}, {}, []
    for i, line in enumerate(open(path, encoding='utf-8').read().split('\n'), 1):
        text = line.strip()
        m = re.match(r'^- (代码仓库|PRD|会议结论|测试基线)[：:]\s*(.*)$', text)
        if m:
            info[m.group(1)] = m.group(2).strip()
            continue
        if not text.startswith('|'):
            continue
        cells = [c.strip() for c in text.strip('|').split('|')]
        if cells[0] == '文档' or set(cells[0]) <= set('-: '):
            continue
        if cells[0] not in DOCS:
            problems.append(f'第 {i} 行：表格第一列应是文档名称（{"、".join(DOCS)}），现在是「{cells[0]}」')
            continue
        if cells[0] in docs:
            problems.append(f'第 {i} 行：「{cells[0]}」出现了两次')
            continue
        if len(cells) < 3:
            problems.append(f'第 {i} 行：「{cells[0]}」缺少位置或更新日期')
            continue
        docs[cells[0]] = (cells[1], cells[2], cells[3] if len(cells) > 3 else '')
    for name, (pos, date, _) in docs.items():
        if not pos:
            problems.append(f'「{name}」没有填写位置')
        if not DATE_RE.fullmatch(date):
            problems.append(f'「{name}」的更新日期应写成 YYYY-MM-DD，现在是「{date}」')
    return info, docs, problems


def count_rows(path, column, values):
    """统计一份本地 Markdown 表格里某一列的值在 values 里的行数；文件不是本地文件或没有这一列时返回 None。"""
    if path.startswith(('http://', 'https://')) or not os.path.isfile(path):
        return None
    count, col = 0, None
    for line in open(path, encoding='utf-8'):
        text = line.strip()
        if not text.startswith('|'):
            continue
        cells = [c.strip() for c in text.strip('|').split('|')]
        if col is None:
            if '编号' in cells or '任务编号' in cells:
                if column not in cells:
                    return None
                col = cells.index(column)
            continue
        if all(set(c) <= set('-: ') for c in cells):
            continue
        if len(cells) > col and cells[col] in values:
            count += 1
    return count if col is not None else None


def decide(info, docs):
    """返回 (阶段编号, 缺少的材料列表)。"""
    missing = []
    if not info.get('PRD'):
        return 0, missing
    if '任务拆分' not in docs:
        return 1, missing
    if '技术方案' not in docs:
        if not info.get('代码仓库'):
            missing.append('代码仓库路径')
        return 2, missing
    if '待确认清单' not in docs:
        missing.append('待确认清单（应在技术方案阶段产出）')
    if '排期矩阵' not in docs:
        return 3, missing
    if '接口文档' not in docs:
        return 4, missing
    unfinished = count_rows(docs['排期矩阵'][0], '状态', ('未开始', '进行中', '受阻'))
    if unfinished is None:
        m = re.search(r'未完成\s*(\d+)\s*行', docs['排期矩阵'][2])
        unfinished = int(m.group(1)) if m else 0
    if unfinished and not info.get('测试基线'):
        missing.append('测试基线（第一个任务开工前先跑一遍测试，结果写进索引）')
    return (5 if unfinished else 6), missing


def stale(docs):
    out = []
    for name, ups in UPSTREAM.items():
        for up in ups:
            if name in docs and up in docs and docs[up][1] > docs[name][1]:
                out.append(f'{name}（{docs[name][1]}）早于上游的{up}（{docs[up][1]}）')
    return out


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    info, docs, problems = parse(sys.argv[1])
    if problems:
        print(f'索引文件有 {len(problems)} 处格式问题：')
        for p in problems:
            print('  - ' + p)
        sys.exit(1)
    num, missing = decide(info, docs)
    _, name, skill, need = STAGES[num]
    have = [d for d in DOCS if d in docs]
    lack = [x for x in [need, *missing] if x]
    old = stale(docs)
    print(f'当前阶段：{num} {name}')
    print('已有材料：' + ('、'.join(have) if have else '无'))
    print('缺少材料：' + ('、'.join(lack) if lack else '无'))
    print('可能过期：' + ('；'.join(old) if old else '无'))
    if skill:
        print(f'下一步：{NEXT[skill]}（内部由 {skill} 负责；它尚未安装时，如实告诉用户，并说明这一阶段要产出什么）')
    elif num == 0:
        print('下一步：请用户提供 PRD 的链接')
    else:
        print('下一步：汇总仍未答复的待确认点和各文档的回写情况，交给用户')


if __name__ == '__main__':
    main()
