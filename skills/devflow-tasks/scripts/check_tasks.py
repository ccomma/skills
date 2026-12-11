#!/usr/bin/env python3
"""检查一份任务拆分文档是否符合格式要求，并汇总工作量。

用法：
    python3 check_tasks.py <项目-任务拆分.md>

检查六类问题：
    1. 任务表的列是否齐全、顺序是否正确
    2. 编号的格式，是否重复，是否和所在模块的编号一致
    3. 完成标准和 PRD 出处有没有填
    4. 优先级、归属和工作量的写法
    5. 依赖的任务是否在文档里
    6. 每个任务是否有一张四行齐全的任务卡

没有问题时输出一行汇总：模块数、任务数、合计人天，以及各优先级的人天。
退出码：0 表示没有发现问题；1 表示有格式问题或缺项。
"""
import re
import sys

COLUMNS = ['编号', '任务', '做什么', '完成标准', '优先级', '工作量', '依赖', '归属', 'PRD 出处']
OWNERS = ('本组内部', '本组提供')
CARD_ITEMS = ('接口', '表与字段', '状态变化', '异常与重复提交')
ID_RE = re.compile(r'^(\d+)\.(\d+)[a-z]?$')  # 排期时拆开的行带 a、b、c 后缀，见 devflow-schedule
HEADING_RE = re.compile(r'^#{2,4}\s+(\d+)[\s.、]')
CARD_RE = re.compile(r'^\*\*(\d+\.\d+[a-z]?)\s')


def cells_of(line):
    """把一行表格拆成各列的内容。"""
    return [c.strip() for c in line.strip().strip('|').split('|')]


def is_rule(cells):
    return all(set(c) <= set('-: ') for c in cells)


def days(text):
    """从「1.5 人天」里取出天数；写法不对返回 None。"""
    m = re.fullmatch(r'(\d+(?:\.\d+)?)\s*人天', text)
    return float(m.group(1)) if m else None


def parse(path):
    """返回 (任务列表, 任务卡, 模块编号集合, 表头是否合规, 问题列表)。

    每个任务是 {列名: 内容, 行号, 模块}，缺的列补成空字符串；任务卡是 {任务编号: {项目: 内容}}。
    """
    rows, cards, modules, problems = [], {}, set(), []
    header, columns, module, card = None, None, None, None
    for n, line in enumerate(open(path, encoding='utf-8').read().split('\n'), 1):
        text = line.strip()
        m = HEADING_RE.match(text)
        if m:
            module, card = m.group(1), None
            modules.add(module)
        m = CARD_RE.match(text)
        if m:
            card = cards.setdefault(m.group(1), {})
            continue
        if card is not None:
            item = re.match(r'^-\s*(\S+?)[：:]\s*(.*)$', text)
            if item:
                card[item.group(1)] = item.group(2).strip()
        if not text.startswith('|'):
            header = None  # 离开了当前表格，下一张表要重新认表头
            continue
        card = None  # 任务卡到表格为止
        cells = cells_of(text)
        if header is None:
            if '编号' in cells and '完成标准' in cells:
                header = cells
                columns = columns or cells
            continue
        if is_rule(cells):
            continue
        if len(cells) < len(header):
            problems.append(f'第 {n} 行：列数不够，表头有 {len(header)} 列，这一行只有 {len(cells)} 列')
            continue
        rows.append({'行号': n, '模块': module, **dict(zip(header, cells))})
    if columns is None:
        problems.append('没有找到任务表：需要一张表头同时包含「编号」和「完成标准」的表格')
    else:
        missing = [c for c in COLUMNS if c not in columns]
        if missing:
            problems.append('任务表缺少这些列：' + '、'.join(missing))
        elif columns != COLUMNS:
            problems.append('任务表的列顺序应为：' + ' | '.join(COLUMNS))
    for row in rows:
        for c in COLUMNS:
            row.setdefault(c, '')
    return rows, cards, modules, columns == COLUMNS, problems


def check(rows, cards, problems):
    """逐个任务检查，把发现的问题加到 problems 里。"""
    ids = set()
    for row in rows:
        tag = f'第 {row["行号"]} 行（编号 {row["编号"] or "未填"}）'
        m = ID_RE.match(row['编号'])
        if not m:
            problems.append(f'{tag}：编号应写成「模块编号.序号」，例如 6.4')
        else:
            if row['编号'] in ids:
                problems.append(f'{tag}：编号重复')
            ids.add(row['编号'])
            if row['模块'] is None:
                problems.append(f'{tag}：任务表要放在模块标题（例如「### 6 模块名称」）下面')
            elif m.group(1) != row['模块']:
                problems.append(f'{tag}：编号的开头 {m.group(1)} 和所在模块 {row["模块"]} 不一致')
        if not row['任务']:
            problems.append(f'{tag}：没有填写任务名称')
        if not row['做什么']:
            problems.append(f'{tag}：没有填写「做什么」')
        if not row['完成标准']:
            problems.append(f'{tag}：没有填写完成标准')
        if not row['PRD 出处']:
            problems.append(f'{tag}：没有填写 PRD 出处')
        if row['优先级'] not in ('P0', 'P1', 'P2'):
            problems.append(f'{tag}：优先级只能是 P0、P1、P2，现在是「{row["优先级"]}」')
        if row['归属'] not in OWNERS:
            problems.append(f'{tag}：归属只能是「本组内部」或「本组提供」，现在是「{row["归属"]}」')
        if days(row['工作量']) is None:
            problems.append(f'{tag}：工作量要写成数字加「人天」，例如「1.5 人天」，现在是「{row["工作量"]}」')
        for dep in re.split(r'[、，,\s]+', row['依赖']):
            if dep in ('', '无') or dep.startswith('其他组'):
                continue
            if dep not in ids and not any(r['编号'] == dep for r in rows):
                problems.append(f'{tag}：依赖的任务 {dep} 不在文档里')
        if m:
            card = cards.get(row['编号'])
            if card is None:
                problems.append(f'{tag}：任务表下面没有任务卡，需要以「**{row["编号"]} 任务名称**」开头的一段')
            else:
                for item in CARD_ITEMS:
                    if not card.get(item):
                        problems.append(f'任务 {row["编号"]} 的任务卡：缺少「{item}」这一行，不涉及的也要写「不涉及」')


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    rows, cards, modules, columns_ok, problems = parse(sys.argv[1])
    if columns_ok:
        check(rows, cards, problems)
    if problems:
        print(f'任务拆分有 {len(problems)} 处问题：')
        for p in problems:
            print('  - ' + p)
        sys.exit(1)
    total = sum(days(r['工作量']) for r in rows)
    by = {p: sum(days(r['工作量']) for r in rows if r['优先级'] == p) for p in ('P0', 'P1', 'P2')}
    print(f'共 {len(modules)} 个模块、{len(rows)} 个任务，合计 {total:g} 人天（P0 {by["P0"]:g}、P1 {by["P1"]:g}、P2 {by["P2"]:g}）')


if __name__ == '__main__':
    main()
