#!/usr/bin/env python3
"""按单元格读写 Markdown 表格，给编辑文档的脚本用。

用法（在编辑脚本里）：
    from mdtable import Doc
    doc = Doc(path)                     # 读取时检查每张表各行的列数
    row = doc.find('7.3b')              # 第一列等于这个值的行；找不到或找到多行会报错
    row.set('备注', '……')               # 按表头改一格；表头里有重名时用列序号
    row.insert_after([…])               # 在这一行后面加一行，依次写每一格的文字
    doc.save()                          # 写回前再查一次列数，写完回读并打印改动的行

只有改过的行会被重写，其余的行原样保留。
改一格时用 set，不要用字符串替换去改整行表格：行里出现多次的文字会被替换错位置。
"""
import difflib


class Doc:
    def __init__(self, path):
        self.path = path
        self.lines = open(path, encoding='utf-8').read().split('\n')
        self.tables, i = [], 0
        while i < len(self.lines):
            if self.lines[i].startswith('|'):
                start = i
                while i < len(self.lines) and self.lines[i].startswith('|'):
                    i += 1
                self.tables.append(Table(self.lines[start:i], start))
            else:
                i += 1

    def find(self, key):
        """返回第一列等于 key 的行。"""
        found = [r for t in self.tables for r in t.rows if r.cells[0] == key]
        if len(found) != 1:
            raise ValueError(f'{self.path}：第一列为「{key}」的行有 {len(found)} 行，应当只有 1 行')
        return found[0]

    def save(self):
        rows = {r.no: r for t in self.tables for r in t.rows}
        out = []
        for no, text in enumerate(self.lines):
            row = rows.get(no)
            if row is None:
                out.append(text)
                continue
            if len(row.cells) != len(row.header):
                raise ValueError(f'{self.path} 第 {no + 1} 行有 {len(row.cells)} 列，表头有 {len(row.header)} 列')
            if row.changed:
                out.append('| ' + ' | '.join(row.cells) + ' |')
                for cells in row.new:
                    if len(cells) != len(row.header):
                        raise ValueError(f'第 {no + 1} 行后面新加的行有 {len(cells)} 列，表头有 {len(row.header)} 列')
                    out.append('| ' + ' | '.join(c.strip() for c in cells) + ' |')
            else:
                out.append(text)
        before = open(self.path, encoding='utf-8').read().split('\n')
        open(self.path, 'w', encoding='utf-8').write('\n'.join(out))
        after = open(self.path, encoding='utf-8').read().split('\n')
        for line in difflib.unified_diff(before, after, lineterm='', n=0):
            if line[:1] in '+-' and line[:3] not in ('+++', '---'):
                print(line[:400])


class Table:
    def __init__(self, lines, start):
        self.header = [c.strip() for c in lines[0].strip().strip('|').split('|')]
        self.rows = []
        for no, text in enumerate(lines[2:], start + 2):
            cells = [c.strip() for c in text.strip().strip('|').split('|')]
            if ''.join(cells) and set(''.join(cells)) <= set('-: '):
                continue  # 表头下面的分隔行
            if len(cells) != len(self.header):
                raise ValueError(f'第 {no + 1} 行有 {len(cells)} 列，表头有 {len(self.header)} 列：{text[:60]}')
            row = Row(no, cells)
            row.header, row.changed, row.new = self.header, False, []
            self.rows.append(row)


class Row:
    def __init__(self, no, cells):
        self.no, self.cells = no, cells

    def set(self, col, value):
        """col 是表头名称或列序号。"""
        if isinstance(col, str):
            if self.header.count(col) != 1:
                raise ValueError(f'表头里「{col}」出现 {self.header.count(col)} 次，应当只有 1 次')
            col = self.header.index(col)
        if self.cells[col] != value:
            self.cells[col] = value
            self.changed = True

    def insert_after(self, cells):
        """在这一行后面加一行；cells 是各格的文字。"""
        self.new.append([c.strip() for c in cells])
        self.changed = True
