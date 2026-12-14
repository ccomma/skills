#!/usr/bin/env python3
"""检查一份待确认清单是否符合结构要求，并统计还没有答复的条数。

用法：
    python3 check_pending.py <项目-待确认清单.md>

检查五类问题：
    1. 表格的列是否齐全、顺序是否正确
    2. 编号是否是从 1 开始的连续整数（分成几段表格时，不要求按顺序出现，但不能重复、不能缺号）
    3. 类别和状态的取值
    4. 每一类必须写清的内容有没有填：开工前定和按默认做法要有默认做法，
       开工前定还要有影响的任务、需要谁答复和最晚答复日期
    5. 状态是「已答复」的，答复里要有日期
    6. 分成三段且顺序固定：「待答复」（类型不是接口未提供）、「等外部接口」（类型是接口未提供）、「已结束」
    7. 还在「待答复」的条目里，有没有 PRD 其实已经写明、或者本组并不涉及的事

没有问题时输出一行统计。统计里「未答复 N 条」这几个字用于填写项目索引的备注，请保持原样。
退出码：0 表示没有发现问题；1 表示有格式问题或缺项。
"""
import re
import sys

TYPES = ['接口未提供', '需求规则', '责任归属', '本期取舍']
COLUMNS = ['编号', '类型', '类别', '来源', '问题', '影响的任务', '需要谁答复', '最晚答复日期', '默认做法', '状态', '答复']
CLASSES = ['方案评审时定', '开工前定', '按默认做法', '开发中登记']
STATUSES = ['待答复', '已答复', '按默认做法', '已失效']
DATE_RE = re.compile(r'\d{4}-\d{2}-\d{2}')


def cells_of(line):
    """把一行表格拆成各列的内容。"""
    return [c.strip() for c in line.strip().strip('|').split('|')]


def is_rule(cells):
    return all(set(c) <= set('-: ') for c in cells)


def parse(path):
    """返回 (待确认点列表, 问题列表, 表头是否合规)。每个待确认点是 {列名: 内容}。"""
    rows, problems, header = [], [], None
    lines = open(path, encoding='utf-8').read().split('\n')
    i = 0
    while i < len(lines):
        text = lines[i].strip()
        if not text.startswith('|'):
            i += 1
            continue
        cells = cells_of(text)
        if header is None:
            if '编号' in cells and '类别' in cells and '状态' in cells:
                header = cells
            i += 1
            continue
        if is_rule(cells) or ('编号' in cells and '状态' in cells):  # 分隔线，或后面几段重复的表头
            i += 1
            continue
        if len(cells) < len(header):
            problems.append(f'第 {i + 1} 行：列数不够，表头有 {len(header)} 列，这一行只有 {len(cells)} 列')
        else:
            rows.append(dict(zip(header, cells)))
        i += 1
    if header is None:
        problems.append('没有找到待确认点的表格：需要一张表头同时包含「编号」「类别」「状态」的表格')
    else:
        missing = [c for c in COLUMNS if c not in header]
        if missing:
            problems.append('待确认点的表格缺少这些列：' + '、'.join(missing))
        elif header != COLUMNS:
            problems.append('待确认点的表格列顺序应为：' + ' | '.join(COLUMNS))
    return rows, problems, header == COLUMNS


def stage_of(row):
    """条目所在的段：0 待答复，1 等外部接口（类型是接口未提供），2 已结束。"""
    if row['状态'] != '待答复':
        return 2
    return 1 if row.get('类型') == '接口未提供' else 0


def check(rows, problems):
    """逐条检查，把发现的问题加到 problems 里。"""
    stage_before, seen = -1, set()
    for n, row in enumerate(rows, 1):
        tag = f'第 {n} 条（编号 {row.get("编号") or "未填"}）'
        if row['编号'] in seen:
            problems.append(f'{tag}：编号重复')
        seen.add(row['编号'])
        stage = stage_of(row)
        if stage < stage_before:
            problems.append(f'{tag}：清单要按「待答复」「等外部接口」「已结束」的顺序分段，这一条排错了段')
        stage_before = max(stage_before, stage)
        kind, status = row['类别'], row['状态']
        if kind not in CLASSES:
            problems.append(f'{tag}：类别只能是「{"」「".join(CLASSES)}」，现在是「{kind}」')
        if row.get('类型') not in TYPES:
            problems.append(f'{tag}：类型只能是「{"」「".join(TYPES)}」，现在是「{row.get("类型")}」')
        if status not in STATUSES:
            problems.append(f'{tag}：状态只能是「{"」「".join(STATUSES)}」，现在是「{status}」')
        if not row['来源']:
            problems.append(f'{tag}：没有填写来源')
        if not row['问题']:
            problems.append(f'{tag}：没有填写问题')
        if kind == '方案评审时定' and not row['需要谁答复']:
            problems.append(f'{tag}：方案评审时定的事项要写明需要谁答复')
        if kind in ('开工前定', '按默认做法', '开发中登记'):
            for col in ['影响的任务', '默认做法']:
                if not row[col]:
                    problems.append(f'{tag}：{kind}的事项要填写「{col}」')
            if kind in ('开工前定', '开发中登记'):
                for col in ['需要谁答复', '最晚答复日期']:
                    if not row[col]:
                        problems.append(f'{tag}：开工前定的事项要填写「{col}」')
                if row['最晚答复日期'] and not (DATE_RE.fullmatch(row['最晚答复日期']) or row['最晚答复日期'] == '排期后补充'):
                    problems.append(f'{tag}：最晚答复日期应写成 YYYY-MM-DD 或「排期后补充」，现在是「{row["最晚答复日期"]}」')
        if kind == '按默认做法' and status not in ('按默认做法', '已失效'):
            problems.append(f'{tag}：类别是「按默认做法」，状态应为「按默认做法」，现在是「{status}」')
        if status == '已答复' and not DATE_RE.search(row['答复']):
            problems.append(f'{tag}：状态是「已答复」，答复里要写明答复内容和答复日期')
        if status == '已失效' and not row['答复']:
            problems.append(f'{tag}：状态是「已失效」，要在「答复」一列写明原因')
        if status == '待答复':
            if re.search(r'不涉及', row['问题'] + row['默认做法']) and row.get('类型') != '接口未提供':
                problems.append(f'{tag}：本组不涉及的事不应登记为待确认点，在技术方案里写明由谁负责即可。已经登记的改为「已答复」并写明依据')
            prd_undecided = re.search(r'PRD[^。；|]{0,30}(待定|未定|没有写|没写|未写|没有说明|没说明|未说明|没有给出|未给出|待确认)', row['来源'] + row['问题'])
            if not prd_undecided and re.search(r'会上(?:只|没有|没|未)|会议(?:没有|没|未)|没有给出|没给出|未给出|没定|待定', row['问题']) and 'PRD' in row['来源']:
                problems.append(f'{tag}：问题写的是会议没有给出或待定，来源里又引用了 PRD。回读 PRD 原文：PRD 已经写明的改为「已答复」并写明章节号；会议没有提到不算和 PRD 冲突')
    missing = sorted(set(str(k) for k in range(1, len(rows) + 1)) - seen)
    if missing:
        problems.append(f'编号要从 1 连续编到 {len(rows)}，缺少：{"、".join(missing)}')


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    rows, problems, columns_ok = parse(sys.argv[1])
    if columns_ok:
        check(rows, problems)
    if problems:
        print(f'待确认清单有 {len(problems)} 处问题：')
        for p in problems:
            print('  - ' + p)
        sys.exit(1)
    by = {s: sum(1 for r in rows if r['状态'] == s) for s in STATUSES}
    open_by = {c: sum(1 for r in rows if r['状态'] == '待答复' and r['类别'] == c) for c in CLASSES}
    waiting = sum(1 for r in rows if stage_of(r) == 1)
    print(f'共 {len(rows)} 条，未答复 {by["待答复"]} 条（其中等外部接口 {waiting} 条；方案评审时定 {open_by["方案评审时定"]}、开工前定 {open_by["开工前定"]}、按默认做法 {open_by["按默认做法"]}），'
          f'已答复 {by["已答复"]} 条，按默认做法 {by["按默认做法"]} 条，已失效 {by["已失效"]} 条')


if __name__ == '__main__':
    main()
