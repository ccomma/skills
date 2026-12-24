#!/usr/bin/env python3
"""按节核对：技术方案（改动大纲）的每一节、任务拆分里的任务、排期矩阵里的行，三者是否对得上。

用法：
    python3 check_align.py <项目索引.md>

从项目索引里取这几份文档的位置，只核对本地 Markdown 文件。check_links.py 只比较编号和条数，
这里补上它查不到的五类问题：
  1. 小节与任务：任务出处里写的大纲小节、改动项是否存在；大纲里有改动项但没有任务的小节，
     有没有在改动段写明去处（不做、不单独排任务、并入任务 X、见 X.Y），去处是否真实存在
  2. 进度：排期矩阵里已完成的任务，大纲对应小节的「实现情况」里有没有写到这个任务；
     大纲「实现情况」标题里写了随哪个任务完成的，这个任务在矩阵里是不是已完成；
     任务拆分「本组提供给其他组的内容」里的现状和矩阵的状态是否一致
  3. 汇总数字：文档里用固定说法写的任务数、人天、行数，和逐行数出来的结果是否一致
  4. 工时换算：矩阵里的工时和任务拆分里的人天 × 8 是否一致（允许相差 0.05 小时）
  5. 表格格式：各行的列数是否和表头一致；依赖栏每一段是不是任务编号、「其他组：…」或「本组先做…」

退出码：0 表示没有发现问题；1 表示有问题。没核对的部分会在输出里说明。
大纲里没写的改动项、没有固定说法的汇总数字，这个脚本查不出来。
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from check_links import TASK_ID, cells, local, parse_design, parse_index, parse_pending, parse_schedule, read

HOURS, TOL = 8, 0.05
NUM = r'(\d+(?:\.\d+)?)'
NO_TASK = ('不做', '不单独', '没有单独的改动', '无单独改动', '并入任务', '见 ')
STATE_WORDS = ('未开始', '进行中', '已完成', '受阻')


def section_key(k):
    return [int(x) for x in re.sub(r'[a-z]$', '', k).split('.')]


def parse_task_tables(lines):
    """任务拆分里的任务表：{编号: {'days': 人天, 'src': 出处, 'dep': 依赖}}。"""
    tasks, cols, width = {}, None, 0
    for text in lines or []:
        c = cells(text)
        if 'PRD 出处' in c and '工作量' in c:
            cols, width = (c.index('工作量'), c.index('PRD 出处'), c.index('依赖')), len(c)
        elif cols and c and TASK_ID.fullmatch(c[0]) and len(c) == width:
            days = re.search(NUM, c[cols[0]])
            tasks[c[0]] = {'days': float(days.group(1)) if days else None, 'src': c[cols[1]], 'dep': c[cols[2]]}
    return tasks


def outline_refs(src):
    """出处里指向大纲的内容：[(小节, [第几项…])]。写法：「大纲 7.3 第 5 项」或「7.3 节」。"""
    refs = []
    for m in re.finditer(r'大纲\s*(\d+\.\d+)(?:\s*第\s*([\d、，和第]+)\s*项)?', src):
        refs.append((m.group(1), [int(x) for x in re.findall(r'\d+', m.group(2) or '')]))
    return refs + [(s, []) for s in re.findall(r'[）)]\s*(\d+\.\d+)\s*节', src)]


def status_blocks(lines):
    """大纲各节的「实现情况」：{小节: [[标题, 正文各行], …]}。一节里可以有好几段。"""
    blocks, cur, on = {}, None, False
    for line in lines or []:
        m = re.match(r'### (\d+\.\d+) ', line)
        if m or line.startswith('## '):
            cur, on = (m.group(1) if m else None), False
        if cur is None:
            continue
        if line.startswith('**实现情况'):
            blocks.setdefault(cur, []).append([line, []])
            on = True
        elif on and line.startswith(('**', '#')):
            on = False
        elif on:
            blocks[cur][-1][1].append(line)
    return blocks


def provided_rows(lines):
    """任务拆分「本组提供给其他组的内容」表里的行：[(任务编号列表, 现状)]。"""
    rows, cols, in_part = [], None, False
    for text in lines or []:
        if text.startswith('## '):
            in_part = '本组提供' in text
            cols = None
            continue
        if not in_part:
            continue
        c = cells(text)
        if '哪个任务做' in c and '现状' in c:
            cols = (c.index('哪个任务做'), c.index('现状'))
        elif cols and c and not set(''.join(c)) <= set('-: '):
            ids = re.findall(r'\d+\.\d+[a-z]?', c[cols[0]])
            if ids:
                rows.append((ids, c[cols[1]]))
    return rows


def check_tables(name, lines, out):
    """列数和表头不一致的行、依赖栏的写法。"""
    header, part = None, ''
    for no, text in enumerate(lines or [], 1):
        if text.startswith('## '):
            part = text
        if not text.startswith('|'):
            header = None
            continue
        c = cells(text)
        if header is None:
            header = c
            continue
        if set(''.join(c)) <= set('-: '):
            continue
        if len(c) != len(header):
            out.append(f'{name} 第 {no} 行有 {len(c)} 列，表头有 {len(header)} 列：{text[:50]}…')
            continue
        if not text.startswith('| '):
            out.append(f'{name} 第 {no} 行的行首不是「| 」：{text[:50]}…')
        if '依赖' in header and ('每日任务矩阵' in part or 'PRD 出处' in header):
            dep = c[header.index('依赖')]
            # 「其他组：A、B」里的 B 会被别的脚本当成任务编号，所以「其他组：」前面只能有任务编号，各家分开写
            for seg in [x.strip() for x in re.split(r'[；;]', dep) if x.strip()]:
                m = re.search(r'其他组[：:]', seg)
                if not m:
                    continue
                if not re.fullmatch(r'(?:\d+\.\d+[a-z]?[、，,]\s*)*', seg[:m.start()]):
                    out.append(f'{name} 第 {no} 行（{c[0]}）的依赖栏里，「其他组：」前面只能写任务编号：「{seg[:60]}」')
                body = re.sub(r'（[^（）]*）|\([^()]*\)', '', seg[m.end():])
                if re.search(r'[、，,]', body):
                    out.append(f'{name} 第 {no} 行（{c[0]}）的依赖栏里，「其他组：」后面有顿号或逗号，会被当成任务编号；'
                               f'不同组或不同事项用「；」分开：「{seg[:60]}」')


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    base = os.path.dirname(os.path.abspath(sys.argv[1]))
    docs, problems = parse_index(sys.argv[1])
    if problems:
        print('索引文件有问题：\n  - ' + '\n  - '.join(problems))
        sys.exit(1)
    paths = {}
    for name, pos in docs.items():
        path = local(pos if os.path.isabs(pos) else os.path.join(base, pos))
        if path:
            paths[name] = path
    out = []
    add = out.append

    design = read(paths.get('技术方案'))
    task_lines = read(paths.get('任务拆分'))
    sched_lines = read(paths.get('排期矩阵'))
    index_lines = read(sys.argv[1])
    sections = parse_design(design)[1] if design else {}
    tasks = parse_task_tables(task_lines)
    rows = parse_schedule(sched_lines or [])[0] if sched_lines else {}
    blocks = status_blocks(design)

    # 1 小节与任务
    if sections and tasks:
        pointed = {}
        for t, task in tasks.items():
            for s, items in outline_refs(task['src']):
                if s not in sections:
                    add(f'任务 {t} 的出处写了大纲 {s}，大纲里没有这一节')
                    continue
                pointed.setdefault(s, []).append(t)
                for n in items:
                    if n < 1 or n > len(sections[s]['items']):
                        add(f'任务 {t} 的出处写了大纲 {s} 第 {n} 项，这一节只有 {len(sections[s]["items"])} 项改动')
        for s in sorted(sections, key=section_key):
            sec = sections[s]
            if not sec['items']:
                continue
            has_task = any(re.sub(r'[a-z]$', '', k) == s for k in tasks) or s in pointed
            text = sec['text']
            if not has_task and not any(w in text for w in NO_TASK):
                add(f'大纲 {s} 有 {len(sec["items"])} 项改动，但没有任务指向它，改动段里也没有写去处；'
                    f'不单独做任务的，在改动段写明「不做」「不单独排任务」或「并入任务 X.Y」')
            for k in re.findall(r'并入任务\s*(\d+\.\d+[a-z]?)', text):
                if k not in tasks:
                    add(f'大纲 {s} 写了并入任务 {k}，任务拆分里没有这个任务')
            for k in re.findall(r'见\s*(\d+\.\d+)', text):
                if k not in tasks and k not in sections:
                    add(f'大纲 {s} 写了见 {k}，任务拆分和大纲里都没有这个编号')

    # 2 进度
    if rows and blocks:
        for t, r in sorted(rows.items(), key=lambda kv: section_key(kv[0])):
            s = re.sub(r'[a-z]$', '', t)
            # 一个任务的做法可能记在别的章节（例如 11.12 记在 11.8 预路由缓存一节），所以全文的「实现情况」里写到就算
            notes = [k for k, parts in blocks.items()
                     if any(re.search(r'任务 ' + re.escape(t) + r'(?![\d.a-z])', head + ''.join(body)) for head, body in parts)]
            if r['state'] == '已完成' and not notes:
                add(f'排期矩阵里 {t} 已完成，大纲里没有任何一节的「实现情况」写到任务 {t}')
            if s in blocks:
                for head in [part[0] for part in blocks[s]]:
                    if '暂定' in head or '受阻' in head:
                        continue
                    for k in re.findall(r'任务\s*(\d+\.\d+[a-z]?)', head):
                        if k in rows and rows[k]['state'] != '已完成':
                            add(f'大纲 {s} 的实现情况写了任务 {k}，排期矩阵里 {k} 是「{rows[k]["state"]}」')
        for ids, state in provided_rows(task_lines):
            words = [w for w in STATE_WORDS if w in state]
            if not words:
                continue
            for t in ids:
                if t in rows and rows[t]['state'] not in words:
                    add(f'任务拆分「本组提供给其他组的内容」里 {t} 的现状是「{words[0]}」，排期矩阵里是「{rows[t]["state"]}」')

    # 3 汇总数字
    index = {c[0]: c for c in map(cells, index_lines or []) if c and c[0] in docs}
    if tasks:
        m = re.search(r'^合计 ' + NUM + r' 个任务、' + NUM + r' 人天', '\n'.join(task_lines), re.M)
        total = round(sum(t['days'] or 0 for t in tasks.values()), 2)
        if m and (int(m.group(1)), float(m.group(2))) != (len(tasks), total):
            add(f'任务拆分开头写「合计 {m.group(1)} 个任务、{m.group(2)} 人天」，逐行数出来是 {len(tasks)} 个任务、{total:.2f} 人天')
        if '任务拆分' in index:
            m = re.search(r'(\d+) 个任务，按 AI 执行估算 ' + NUM + r' 人天', index['任务拆分'][3])
            if m and (int(m.group(1)), float(m.group(2))) != (len(tasks), total):
                add(f'流程索引里任务拆分一行写「{m.group(0)}」，逐行数出来是 {len(tasks)} 个任务、{total:.2f} 人天')
    if rows and tasks:
        hours = round(sum(float(re.search(NUM, r['hours']).group(1)) for r in rows.values() if re.search(NUM, r['hours'])), 2)
        done = sum(r['state'] == '已完成' for r in rows.values())
        blocked = sum(r['state'] == '受阻' for r in rows.values())
        text = '\n'.join(sched_lines)
        m = re.search(r'共 (\d+) 个任务、' + NUM + r' 人天', text)
        if m and (int(m.group(1)), float(m.group(2))) != (len(tasks), total):
            add(f'排期矩阵结论写「共 {m.group(1)} 个任务、{m.group(2)} 人天」，任务拆分是 {len(tasks)} 个任务、{total:.2f} 人天')
        m = re.search(r'其中 (\d+) 个排进了矩阵，约 ' + NUM + r' 小时', text)
        if m and (int(m.group(1)), float(m.group(2))) != (len(rows), hours):
            add(f'排期矩阵结论写「{m.group(0)}」，逐行数出来是 {len(rows)} 行、{hours:.2f} 小时')
        found = re.findall(r'已完成 (\d+) 行、受阻 (\d+) 行、未开始 (\d+) 行', text)
        if found and tuple(map(int, found[-1])) != (done, blocked, len(rows) - done - blocked):
            add(f'排期矩阵最后一条进度小结写「已完成 {found[-1][0]} 行、受阻 {found[-1][1]} 行、未开始 {found[-1][2]} 行」，'
                f'矩阵里实际是已完成 {done} 行、受阻 {blocked} 行、其余 {len(rows) - done - blocked} 行')
        if '排期矩阵' in index:
            note = index['排期矩阵'][3]
            for pat, want in ((r'共 (\d+) 个任务，排了 (\d+) 行', (len(tasks), len(rows))),
                              (r'未完成 (\d+) 行（未开始 (\d+)、受阻 (\d+)', (len(rows) - done, len(rows) - done - blocked, blocked)),
                              (r'已完成 (\d+) 行', (done,))):
                m = re.search(pat, note)
                if m and tuple(map(int, m.groups())) != want:
                    add(f'流程索引里排期矩阵一行写「{m.group(0)}」，矩阵里实际是 {want}')
        # 里程碑里写了项数的，和同一行列出的任务数比
        part = ''
        for line in sched_lines:
            if line.startswith('## '):
                part = line
            c = cells(line)
            if '里程碑' in part and len(c) == 4 and '当天的任务完成' in c[1]:
                m = re.search(r'（(\d+) 项）', c[1])
                task_count = len(re.findall(r'\d+\.\d+[a-z]?', c[2]))
                if m and int(m.group(1)) != task_count:
                    add(f'排期矩阵里程碑 {c[0]} 写「{m.group(0)}」，同一行「包含的任务」里列了 {task_count} 个')
    pending_lines = read(paths.get('待确认清单'))
    if pending_lines and '待确认清单' in index:
        pending, order = parse_pending(pending_lines)
        m = re.search(r'共 (\d+) 条：未答复 (\d+) 条，已答复 (\d+) 条', index['待确认清单'][3])
        if m:
            want = (len(order), sum(pending[n]['state'] == '待答复' for n in order), sum(pending[n]['state'] == '已答复' for n in order))
            if tuple(map(int, m.groups())) != want:
                add(f'流程索引里待确认清单一行写「{m.group(0)}」，清单里实际是共 {want[0]} 条、未答复 {want[1]} 条、已答复 {want[2]} 条')

    # 4 工时换算
    if rows and tasks:
        for t, r in sorted(rows.items(), key=lambda kv: section_key(kv[0])):
            h, d = re.search(NUM, r['hours']), tasks.get(t, {}).get('days')
            if h and d is not None and abs(float(h.group(1)) - d * HOURS) > TOL:
                add(f'任务 {t} 在任务拆分里是 {d:g} 人天，排期矩阵里是 {h.group(1)} 小时，按 1 人天 {HOURS} 小时应为 {d * HOURS:.2f} 小时')

    # 5 表格格式
    for name in ('技术方案', '待确认清单', '任务拆分', '排期矩阵'):
        check_tables(name, read(paths.get(name)), out)
    check_tables('流程索引', index_lines, out)

    if out:
        print(f'按节核对发现 {len(out)} 处问题：')
        for p in out:
            print('  - ' + p)
        sys.exit(1)
    print('按节核对通过：'
          f'大纲 {sum(1 for s in sections.values() if s["items"])} 节有改动项、任务拆分 {len(tasks)} 个任务、排期矩阵 {len(rows)} 行')
    for name in ('技术方案', '待确认清单', '任务拆分', '排期矩阵'):
        if name not in paths:
            print(f'说明：项目索引里没有登记本地的「{name}」，用到它的几项没有核对')


if __name__ == '__main__':
    main()
