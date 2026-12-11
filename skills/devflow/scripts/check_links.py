#!/usr/bin/env python3
"""跨文档核对：待确认点和任务在技术方案、待确认清单、任务拆分、排期矩阵之间是否对得上。

用法：
    python3 check_links.py <项目索引.md>

从项目索引里取这几份文档的位置，只核对本地 Markdown 文件。核对的内容：
  1. 技术方案里的待确认点和待确认清单的「来源」是否互相对得上，答复状态是否一致
  2. 清单里还没答复的每一条，它影响的任务在排期矩阵里有没有写到这条
  3. 排期矩阵里写的待确认点编号是否存在，是不是这一行相关的
  4. 排期矩阵和任务拆分里同一个任务的依赖、验收条件是否一致
  5. 「接口未提供」的条目有没有登记到排期矩阵的外部依赖时间线
  6. 技术方案每一节的改动项，在任务拆分里有没有对应的任务和完成标准
  7. 待确认清单的「问题」一栏是否超过 400 字（超过的按「一条只问一件事」拆条）

退出码：0 表示没有发现问题（没核对的部分会在输出里说明）；1 表示有问题。
这个脚本只比较编号和条数。技术方案里本来就没写的待确认点或改动项，查不出来。
"""
import os
import re
import sys

DOCS = ['技术方案', '待确认清单', '任务拆分', '排期矩阵']
TASK_ID = re.compile(r'\d+\.\d+[a-z]?$')
SEP = r'[、，,\s]+'
Q_LIMIT = 400  # 待确认点「问题」一栏的字数上限


def cells(line):
    return [c.strip() for c in line.strip().strip('|').split('|')]


def read(path):
    return open(path, encoding='utf-8').read().split('\n') if path and os.path.isfile(path) else None


def local(position):
    """位置是本地文件时返回路径；是链接或文件不存在时返回 None。"""
    if not position or position.startswith(('http://', 'https://')) or not os.path.isfile(position):
        return None
    return position


def parse_index(path):
    docs, problems = {}, []
    for i, text in enumerate((read(path) or []), 1):
        if not text.startswith('|'):
            continue
        c = cells(text)
        if c[0] in DOCS:
            docs[c[0]] = c[1]
    if '待确认清单' not in docs:
        problems.append('索引里没有登记待确认清单')
    return docs, problems


# ---------- 技术方案
def parse_design(lines):
    """返回 (锚点, 小节)。锚点：{编号: {'answered': 类别行是否写已答复, 'in_table': 汇总表是否写已答复, 'listed': 是否出现在汇总表}。
    小节：{编号: {'items': [改动项], 'text': 改动段的原文, 'summary': 本章一览表里的结论}}。"""
    anchors, sections, cur = {}, {}, None
    for i, line in enumerate(lines):
        m = re.match(r'### (\d+\.\d+) ', line)
        if m:
            cur = m.group(1)
            sections[cur] = {'items': [], 'text': '', 'summary': ''}
            continue
        if line.startswith('## '):
            cur = None
        m = re.search(r'<a id="q-[\d-]+"></a>\*\*(\d+\.\d+-\d+) ', line)
        if m:
            anchors[m.group(1)] = {'answered': False, 'in_table': False, 'listed': False}
            for follow in lines[i + 1:i + 4]:
                if follow.startswith('- 类别：'):
                    anchors[m.group(1)]['answered'] = follow.startswith('- 类别：已答复')
                    break
        c = cells(line)
        if len(c) == 4 and re.match(r'\d+\.\d+ ', c[0]):
            sections.setdefault(c[0].split()[0], {'items': [], 'text': '', 'summary': ''})['summary'] = c[2] + ' ' + c[3]
        m = re.match(r'\| \[[^\]]+\]\(#(q-[\d-]+)\) \|', line)
        if m and c:
            key = m.group(1)[2:].replace('-', '.', 1)
            # 链接目标是 q-7-7-1，对应的编号是 7.7-1
            parts = m.group(1)[2:].split('-')
            key = '.'.join(parts[:-1]) + '-' + parts[-1]
            if key in anchors:
                anchors[key]['listed'] = True
                anchors[key]['in_table'] = anchors[key]['in_table'] or c[-1].startswith('已答复')
    # 改动项
    cur, mode, buf = None, None, []
    for line in lines:
        m = re.match(r'### (\d+\.\d+) ', line)
        if m:
            cur, mode, buf = m.group(1), None, []
            continue
        if line.startswith('## ') or cur is None:
            cur, mode = None, None
            continue
        if line.startswith('**改动**'):
            rest = re.sub(r'^\*\*改动\*\*[:：]?', '', line).strip()
            sections[cur]['text'] += rest + '\n'
            if rest:
                mode = None
                if not rest.startswith('无'):
                    sections[cur]['items'].append(rest)
            else:
                mode = 'items'
            continue
        if mode == 'items':
            m = re.match(r'(\d+)\. (.+)', line)
            if m:
                sections[cur]['items'].append(m.group(2))
                sections[cur]['text'] += line + '\n'
            elif line.startswith('（') and sections[cur]['items']:
                # 改动项后面括号里的说明，例如「（12-09：第 1 项并入任务 13.3）」
                sections[cur]['text'] += line + '\n'
            elif line.strip():
                mode = None
    return anchors, sections


# ---------- 待确认清单
def parse_pending(lines):
    pending, order = {}, []
    for text in lines:
        c = cells(text)
        if len(c) >= 11 and re.fullmatch(r'\d+', c[0]):
            no = int(c[0])
            src_ids = re.findall(r'(?:改动大纲|技术方案)\s*([\d.]+-\d+)', c[3])
            pending[no] = {'type': c[1], 'src_ids': src_ids, 'tasks': split_tasks(c[5]), 'state': c[9],
                           'q_len': len(re.sub(r'<br\s*/?>', '', c[4]))}
            order.append(no)
    return pending, order


def split_tasks(text):
    return [x.strip() for x in re.split(SEP, text) if x.strip()]


# ---------- 排期矩阵
def parse_schedule(lines):
    rows, timeline, part = {}, {}, None
    for text in lines:
        if text.startswith('## '):
            part = text
        c = cells(text)
        if not c or c[0].startswith('-'):
            continue
        if part and '每日任务矩阵' in part and len(c) == 9 and re.match(r'\d{4}-\d{2}-\d{2}', c[0]) and TASK_ID.fullmatch(c[1]):
            rows[c[1]] = {'hours': c[4], 'dep': c[5], 'acc': c[6], 'state': c[7], 'note': c[8]}
        if part and '外部依赖时间线' in part and len(c) == 6 and re.fullmatch(r'[\d、]+', c[5]):
            for no in re.findall(r'\d+', c[5]):
                timeline[int(no)] = c
    return rows, timeline


def mentioned_numbers(row):
    """这一行的依赖和备注里，「待确认点」后面跟着的编号。"""
    found = []
    for m in re.finditer(r'待确认点\s*', row['dep'] + ' ' + row['note']):
        seg = re.sub(r'（[^（）]*）', '', (row['dep'] + ' ' + row['note'])[m.end():m.end() + 80])
        seg = re.split(r'[；;|]', seg)[0]
        nums = re.match(r'\s*(\d+(?:' + SEP + r'\d+)*)', seg)
        if nums:
            found += [int(x) for x in re.findall(r'\d+', nums.group(1))]
    return found


def mentioned_ids(row, anchors):
    blob = row['dep'] + ' ' + row['note']
    return [k for k in anchors if re.search(r'(?<![\d.])' + re.escape(k) + r'(?!\d)', blob)]


def mentions(row, no, src_ids, anchors):
    return no in mentioned_numbers(row) or any(k in mentioned_ids(row, anchors) for k in src_ids)


# ---------- 任务拆分
def parse_tasks(lines):
    tasks, cols = {}, None
    for text in lines:
        c = cells(text)
        if cols is None:
            if '完成标准' in c and '依赖' in c:
                cols = (c.index('完成标准'), c.index('依赖'))
            continue
        if not c or set(''.join(c)) <= set('-: '):
            continue
        if TASK_ID.fullmatch(c[0]) and len(c) > max(cols):
            tasks[c[0]] = {'acc': c[cols[0]], 'dep': c[cols[1]]}
    return tasks


def task_of(tasks, section):
    """小节对应的任务：编号相同，或编号后面带字母的拆分行。"""
    if section in tasks:
        return tasks[section]
    split = [v for k, v in tasks.items() if re.sub(r'[a-z]$', '', k) == section]
    return split[0] if split else None


# 改动段或本章一览表里出现这些说法，说明这一节不单独排任务
EXEMPT = ('并入', '不单独', '不做', '不用排', '前端', '没有单独的改动', '无单独改动', '各章里补')
POINTER = re.compile(r'^(任务|随) ?[\d、.]+')


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    base = os.path.dirname(os.path.abspath(sys.argv[1]))
    docs, problems = parse_index(sys.argv[1])
    paths, notes = {}, []
    for name, pos in docs.items():
        path = local(pos if os.path.isabs(pos) else os.path.join(base, pos))
        if path:
            paths[name] = path
        else:
            notes.append(f'「{name}」不是本地文件，没有核对')
    if problems:
        print('索引文件有问题：\n  - ' + '\n  - '.join(problems))
        sys.exit(1)

    pending_lines = read(paths.get('待确认清单'))
    pending, order = parse_pending(pending_lines or [])
    anchors, sections = ({}, {})
    if '技术方案' in paths:
        anchors, sections = parse_design(read(paths['技术方案']))
        if not anchors and not any(s['items'] for s in sections.values()):
            notes.append('技术方案里没有带编号的待确认点（<a id="q-…">）和「**改动**」段，第 1、6 项没有核对')
    else:
        notes.append('没有技术方案，第 1、6 项没有核对')
    rows, timeline = ({}, {})
    if '排期矩阵' in paths:
        rows, timeline = parse_schedule(read(paths['排期矩阵']))
        if not rows:
            notes.append('排期矩阵里没有读到任务行，第 2 到 5 项没有核对')
    else:
        notes.append('没有排期矩阵，第 2 到 5 项没有核对')
    tasks = parse_tasks(read(paths['任务拆分'])) if '任务拆分' in paths else {}
    if '任务拆分' not in paths:
        notes.append('没有任务拆分，第 4、6 项没有核对')

    out = []
    add = out.append
    src_of = {}
    for no in order:
        for k in pending[no]['src_ids']:
            src_of.setdefault(k, []).append(no)

    # 1 技术方案和清单
    if anchors:
        for k in sorted(anchors):
            if k not in src_of:
                add(f'技术方案的待确认点 {k} 在清单的「来源」里没有找到')
        for k, nos in src_of.items():
            if k not in anchors and any(pending[n]['state'] != '已失效' for n in nos):
                add(f'清单第 {"、".join(map(str, nos))} 条的来源写了 {k}，技术方案里没有这个待确认点')
        # 答复后另起了新条目的，同一个待确认点会对应多条清单条目，只要有一条已答复就算已答复
        for k, a in anchors.items():
            nos = src_of.get(k, [])
            done = [no for no in nos if pending[no]['state'] == '已答复']
            for no in nos:
                state = pending[no]['state']
                if a['answered'] and not done:
                    add(f'技术方案的 {k} 写了已答复，清单第 {no} 条是「{state}」')
                if state == '已答复' and not a['answered']:
                    add(f'清单第 {no} 条（{k}）已答复，技术方案里这一条的类别还没有改成已答复')
                if a['in_table'] and not done:
                    add(f'技术方案汇总表里 {k} 写了已答复，清单第 {no} 条是「{state}」')
                if not a['listed']:
                    add(f'技术方案的 {k} 没有出现在本章的待确认点汇总表里')

    # 2 清单里待答复的条目，影响的任务在矩阵里有没有写到它
    if rows:
        for no in order:
            p = pending[no]
            if p['state'] != '待答复':
                continue
            for t in p['tasks']:
                if t in rows and not mentions(rows[t], no, p['src_ids'], anchors):
                    add(f'清单第 {no} 条（{"、".join(p["src_ids"]) or p["type"]}）影响任务 {t}，排期矩阵里 {t} 的依赖和备注都没有写到这一条')

        # 3 矩阵里写的编号
        for t, r in sorted(rows.items()):
            for no in mentioned_numbers(r):
                if no not in pending:
                    add(f'排期矩阵里 {t} 写了待确认点 {no}，清单里没有这一条')
                elif r['state'] != '已完成' and t not in pending[no]['tasks'] and pending[no]['state'] == '待答复':
                    add(f'排期矩阵里 {t} 写了待确认点 {no}，但清单里这一条影响的任务是「{pending[no]["tasks"]}」')
            for k in [x for x in re.findall(r'\d+\.\d+-\d+', r['dep'] + r['note'])]:
                if anchors and k not in anchors:
                    add(f'排期矩阵里 {t} 引用了技术方案的 {k}，技术方案里没有这个待确认点')

        # 5 外部依赖时间线
        for no in order:
            if pending[no]['state'] == '待答复' and pending[no]['type'] == '接口未提供' and no not in timeline:
                add(f'清单第 {no} 条是「接口未提供」且还没有答复，排期矩阵的外部依赖时间线里没有登记')
        for no in timeline:
            if no not in pending:
                add(f'排期矩阵的外部依赖时间线里写了待确认点 {no}，清单里没有这一条')

    # 4 矩阵和任务拆分
    for t, r in rows.items():
        task = tasks.get(t)
        if not task:
            add(f'排期矩阵里有任务 {t}，任务拆分里没有')
            continue
        if r['dep'] != task['dep']:
            add(f'任务 {t} 的依赖不一致：排期矩阵「{r["dep"]}」 / 任务拆分「{task["dep"]}」')
        if r['acc'] != task['acc']:
            add(f'任务 {t} 的验收条件不一致：排期矩阵「{r["acc"][:40]}…」 / 任务拆分「{task["acc"][:40]}…」')

    # 6 技术方案的改动项和任务拆分
    if sections and tasks:
        for s, sec in sorted(sections.items(), key=lambda kv: [int(x) for x in kv[0].split('.')]):
            if not sec['items']:
                continue
            task = task_of(tasks, s)
            if not task:
                if not (any(w in sec['text'] + sec['summary'] for w in EXEMPT) or re.search(r'见 \d+\.\d+', sec['text'])):
                    add(f'技术方案 {s} 有 {len(sec["items"])} 项改动，任务拆分里没有对应的任务；不单独做任务的，在改动段或本章一览表里写明「并入 X.Y」')
                continue
            # 完成标准比改动项多是可以的（任务拆分配上了大纲里其他节的改动）
            done = len(re.findall(r'第 ?\d+ ?项完成', task['acc']))
            if done < len(sec['items']) and not re.search(r'其余同', task['acc']) and not all(POINTER.match(x) for x in sec['items']):
                add(f'技术方案 {s} 有 {len(sec["items"])} 项改动，任务 {s} 的完成标准只写了 {done} 项，也没有写「其余同技术方案」')

    # 7 待确认点一条只问一件事：「问题」一栏过长的，提醒拆条
    for no in order:
        if pending[no]['q_len'] > Q_LIMIT:
            add(f'清单第 {no} 条的「问题」有 {pending[no]["q_len"]} 字，超过 {Q_LIMIT} 字；'
                f'按「一条只问一件事」拆成几条，或者把背景移到表格下方的小节')

    if out:
        print(f'跨文档核对发现 {len(out)} 处问题：')
        for p in out:
            print('  - ' + p)
        sys.exit(1)
    print('跨文档核对通过：'
          + f'待确认点 {len(anchors)} 个、清单 {len(order)} 条、排期矩阵 {len(rows)} 行、任务拆分 {len(tasks)} 行')
    for n in notes:
        print('说明：' + n)


if __name__ == '__main__':
    main()
