#!/usr/bin/env python3
"""检查一份排期矩阵是否符合结构要求，并统计未完成的行。

用法：
    python3 check_schedule.py <项目-排期矩阵.md>

检查六类问题：
    1. 状态的取值，以及「受阻」的行有没有写原因
    2. 日期的写法，以及是否排在不工作的日期、没有登记的周末
    3. 预计工时的写法、跨日分配合计，以及每天合计是否超过当天可投入的小时数
    4. 依赖的任务是否在矩阵里，并且排在它前面
    5. 任务编号是否重复
    6. 是否有任务排到截止日期之后

没有问题时输出一行统计：总行数、未完成行数、总工时、最后一个任务日期。统计里「未完成 N 行」
这几个字用于填写项目索引的备注，请保持原样。
退出码：0 表示没有发现问题；1 表示有格式问题或排期冲突。
"""
import datetime
import re
import sys

STATUSES = ['未开始', '进行中', '已完成', '受阻']
REQUIRED = ['日期', '任务编号', '任务', '优先级', '预计工时', '依赖', '验收条件', '状态', '备注']
DATE_RE = re.compile(r'\d{4}-\d{2}-\d{2}')


def split_row(line):
    """把一行表格拆成各列的内容。"""
    return [c.strip() for c in line.strip().strip('|').split('|')]


def is_separator(cells):
    return all(set(c) <= set('-: ') for c in cells)


def read_number(text):
    """从「6 小时」「4h」这样的文字里取出数字；取不到返回 None。"""
    m = re.search(r'\d+(?:\.\d+)?', text)
    return float(m.group()) if m else None


def parse(path):
    """返回 (依据, 表头, 任务行列表, 问题列表)。任务行是 {列名: 内容}。"""
    basis, header, rows, problems = {}, None, [], []
    lines = open(path, encoding='utf-8').read().split('\n')
    i = 0
    while i < len(lines):
        text = lines[i].strip()
        if text.startswith('- '):
            day = re.match(r'^- 当日可投入[：:]\s*(\d{4}-\d{2}-\d{2})\s+(\d+(?:\.\d+)?)\s*小时$', text)
            if day:
                basis.setdefault('当日可投入', {})[day.group(1)] = float(day.group(2))
            elif text.startswith('- 当日可投入'):
                problems.append(f'第 {i + 1} 行：「当日可投入」应写成「当日可投入：YYYY-MM-DD N 小时」')
            m = re.match(r'^- (截止日期|每日可投入|不工作的日期)[：:]\s*(.*)$', text)
            if m:
                basis[m.group(1)] = m.group(2).strip()
            i += 1
            continue
        if not text.startswith('|'):
            i += 1
            continue
        cells = split_row(text)
        if '任务编号' in cells and '状态' in cells:
            header = cells
            i += 2  # 跳过表头和分隔行
            while i < len(lines) and lines[i].strip().startswith('|'):
                row_cells = split_row(lines[i])
                if not is_separator(row_cells):
                    if len(row_cells) < len(header):
                        problems.append(f'第 {i + 1} 行：列数不够，表头有 {len(header)} 列，这一行只有 {len(row_cells)} 列')
                    else:
                        rows.append({'line': i + 1, **dict(zip(header, row_cells))})
                i += 1
            continue
        i += 1
    if header is None:
        problems.append('没有找到每日任务矩阵：需要一张表头同时包含「任务编号」和「状态」的表格')
    elif header != REQUIRED:
        missing = [h for h in REQUIRED if h not in header]
        if missing:
            problems.append('每日任务矩阵缺少这些列：' + '、'.join(missing))
        else:
            problems.append('每日任务矩阵的列顺序应为：' + ' | '.join(REQUIRED))
    if '截止日期' not in basis:
        problems.append('排期依据里没有写「截止日期」')
    if '每日可投入' not in basis:
        problems.append('排期依据里没有写「每日可投入」')
    return basis, header or REQUIRED, rows, problems


def allocations(date_text, hours):
    """单日沿用原日期写法；跨日逐日填工时，任务编号与总工时不变。"""
    if not re.search(r'[；;]|小时', date_text):
        m = DATE_RE.match(date_text)
        if not m:
            raise ValueError(f'日期应以 YYYY-MM-DD 开头，现在是「{date_text}」')
        result = [(m.group(), hours)]
    else:
        result = []
        for item in re.split(r'[；;]', date_text):
            m = re.fullmatch(r'(\d{4}-\d{2}-\d{2})\s+(\d+(?:\.\d+)?)\s*小时', item.strip())
            if not m or float(m.group(2)) <= 0:
                raise ValueError('跨日日期应逐日写成「YYYY-MM-DD N 小时」，用分号分隔，工时须大于 0')
            result.append((m.group(1), float(m.group(2))))
        days = [day for day, _ in result]
        if days != sorted(set(days)):
            raise ValueError('跨日日期必须按日期递增且不能重复')
        total = sum(amount for _, amount in result)
        if hours is not None and abs(total - hours) > 1e-9:
            raise ValueError(f'跨日分配合计 {total:g} 小时，与预计工时 {hours:g} 小时不一致')
    for day, _ in result:
        try:
            datetime.date.fromisoformat(day)
        except ValueError:
            raise ValueError(f'「{day}」不是有效的日期') from None
    return result


def check(basis, rows, problems):
    """逐行检查，把发现的问题加到 problems 里。"""
    off = set(DATE_RE.findall(basis.get('不工作的日期', '')))
    capacity = read_number(basis.get('每日可投入', ''))
    # 单独写了「当日可投入」的日期按工作日算，可投入的小时数以那一行为准。
    per_day_cap = basis.get('当日可投入', {})
    deadline = (DATE_RE.search(basis.get('截止日期', '')) or [None])[0]
    ids = {}
    per_day = {}
    last_start = last_date = ''
    spans = {}
    for n, row in enumerate(rows, 1):
        tag = f'第 {n} 行（{row.get("任务编号") or "没有编号"}）'
        if not row['任务编号']:
            problems.append(f'{tag}：没有填写任务编号')
        elif row['任务编号'] in ids:
            problems.append(f'{tag}：任务编号与第 {ids[row["任务编号"]]} 行重复')
        else:
            ids[row['任务编号']] = n
        if row['状态'] not in STATUSES:
            problems.append(f'{tag}：状态只能是「{"」「".join(STATUSES)}」，现在是「{row["状态"]}」')
        elif row['状态'] == '受阻' and not row['备注']:
            problems.append(f'{tag}：状态是「受阻」，备注里要写原因')
        if row['优先级'] not in ('P0', 'P1', 'P2'):
            problems.append(f'{tag}：优先级只能是 P0、P1、P2，现在是「{row["优先级"]}」')
        hours_text = re.fullmatch(r'(\d+(?:\.\d+)?)\s*小时', row['预计工时'])
        hours = float(hours_text.group(1)) if hours_text else None
        if hours is None:
            problems.append(f'{tag}：预计工时要写数字加「小时」，例如「4 小时」，现在是「{row["预计工时"]}」')
        try:
            distribution = allocations(row['日期'], hours)
        except ValueError as exc:
            problems.append(f'{tag}：{exc}')
            continue
        first, last = distribution[0][0], distribution[-1][0]
        if first < last_start:
            problems.append(f'{tag}：日期 {first} 早于上一行的 {last_start}，矩阵要按开始日期从小到大排列')
        last_start = max(last_start, first)
        last_date = max(last_date, last)
        spans[row['任务编号']] = (first, last)
        for day, amount in distribution:
            date = datetime.date.fromisoformat(day)
            if date.strftime('%w') in ('0', '6') and day not in per_day_cap:
                problems.append(f'{tag}：{day} 是周末，要在这天排任务，先在排期依据里写「当日可投入：{day} N 小时」')
            if day in off:
                problems.append(f'{tag}：{day} 是不工作的日期')
            if amount is not None:
                per_day[day] = per_day.get(day, 0) + amount
        if not row['验收条件']:
            problems.append(f'{tag}：没有填写验收条件')
    for dep_row in rows:
        for dep in re.split(r'[、，,\s]+', dep_row['依赖']):
            if dep in ('', '无') or dep.startswith('其他组'):
                continue
            if dep not in ids:
                problems.append(f'第 {ids.get(dep_row["任务编号"], "?")} 行（{dep_row["任务编号"]}）：依赖的任务 {dep} 不在矩阵里')
            elif ids[dep] > ids[dep_row['任务编号']]:
                problems.append(f'第 {ids[dep_row["任务编号"]]} 行（{dep_row["任务编号"]}）：依赖的 {dep} 排在它后面')
            elif dep in spans and dep_row['任务编号'] in spans and spans[dep][1] > spans[dep_row['任务编号']][0]:
                problems.append(f'第 {ids[dep_row["任务编号"]]} 行（{dep_row["任务编号"]}）：依赖的 {dep} 完成日期 {spans[dep][1]} 晚于本任务开始日期 {spans[dep_row["任务编号"]][0]}')
    if capacity is not None:
        for day in sorted(per_day):
            cap = per_day_cap.get(day, capacity)
            if cap is not None and per_day[day] > cap + 1e-9:
                problems.append(f'{day}：共安排 {per_day[day]:g} 小时，超过当天可投入的 {cap:g} 小时')
    if deadline and last_date and last_date > deadline:
        problems.append(f'有任务排到 {last_date}，晚于截止日期 {deadline}')


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    basis, _, rows, problems = parse(sys.argv[1])
    check(basis, rows, problems)
    if problems:
        print(f'排期矩阵有 {len(problems)} 处问题：')
        for p in problems:
            print('  - ' + p)
        sys.exit(1)
    unfinished = sum(1 for r in rows if r['状态'] != '已完成')
    total = sum(read_number(r['预计工时']) or 0 for r in rows)
    by = {s: sum(1 for r in rows if r['状态'] == s) for s in STATUSES}
    last = max((day for r in rows for day, _ in allocations(r['日期'], read_number(r['预计工时']))), default='无')
    print(f'共 {len(rows)} 行任务，未完成 {unfinished} 行（未开始 {by["未开始"]}、进行中 {by["进行中"]}、受阻 {by["受阻"]}），已完成 {by["已完成"]} 行')
    print(f'总工时 {total:g} 小时，最后一个任务的日期是 {last}')


if __name__ == '__main__':
    main()
