#!/usr/bin/env python3
"""Skill usage ledger bounded-compatible reader & forward contract validator.

Modes:
  audit [--dir ~/.agents/skill-usage] [--json]
      Read-only audit of all YYYY-MM-DD.md ledger files without modifying history.
      Accounts for every single line: parsed_table_6col, parsed_table_nonstd,
      parsed_bullet, unparsed, or non_record; flags duplicate lines, non-enum
      execution results, separated verification status, and missing architect exit notes.
  validate-row '<markdown table row>'
      Validate a single forward 6-column row against the forward contract.
  append [--dir ~/.agents/skill-usage] [--date YYYY-MM-DD] --skill <name> --summary <text>
         --result <成功|失败|返工> --verify <已验证|未验证|部分验证> [--host <hostname>]
         [--trigger <无|误触发:x|漏触发:x>] [--note <evidence>]
      Safely append one forward-compliant row with post-write readback verification.
      Never silently drops data and never returns non-zero to block completed work on soft warnings.
"""
import argparse
import datetime as dt
import json
import os
import re
import socket
import sys
from pathlib import Path

VALID_RESULTS = {"成功", "失败", "返工"}
VALID_VERIFY = {"已验证", "未验证", "部分验证"}
DATE_FILE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}\.md$")
TABLE_SEP_RE = re.compile(r"^\|[\s\-:|]+\|$")
BULLET_COLON_RE = re.compile(
    r"^-\s+(?P<time>(?:\d{4}-)?\d{2}-\d{2}(?:\s+\d{2}:\d{2})?)\s+"
    r"(?P<skill>[^：:（(]+?)(?:（(?P<meta>[^）]*)）)?[：:]\s*(?P<body>.+)$"
)
BULLET_PIPE_RE = re.compile(
    r"^-\s+(?P<time>(?:\d{4}-)?\d{2}-\d{2}(?:\s+\d{2}:\d{2})?)\s*\|\s*"
    r"(?P<skill>[^|]+?)\s*\|\s*(?P<summary>[^|]+?)\s*\|\s*(?P<rest>.+)$"
)
FORWARD_TAG_RE = re.compile(r"^\[验收:(?P<verify>[^\]\s]+)(?:\s+主机:(?P<host>[^\]]+))?\]\s*")
UNVERIFIED_HINT_RE = re.compile(r"(未验证|未核对|未核验|未复核)")
ARCHITECT_SKIP_EXIT_RE = re.compile(r"(没有交给|未再另调|由本会话直接改了|未另调\s*skill-)")


def split_md_table_row(line: str, require_trailing_pipe: bool = True):
    """Split a markdown table row while respecting escaped \\| and inline backticks."""
    s = line.strip()
    if not s.startswith("|"):
        return None
    has_trailing = s.endswith("|")
    if require_trailing_pipe and not has_trailing:
        return None
    inner = s[1:-1] if has_trailing else s[1:]
    cells = []
    cur = []
    in_tick = False
    i = 0
    while i < len(inner):
        ch = inner[i]
        if ch == "\\" and i + 1 < len(inner) and inner[i + 1] == "|":
            cur.append("|")
            i += 2
            continue
        if ch == "`":
            in_tick = not in_tick
            cur.append(ch)
        elif ch == "|" and not in_tick:
            cells.append("".join(cur).strip())
            cur = []
        else:
            cur.append(ch)
        i += 1
    cells.append("".join(cur).strip())
    return cells


def infer_verify_and_host(note: str, result: str):
    m = FORWARD_TAG_RE.match(note or "")
    if m:
        return m.group("verify"), (m.group("host") or "未知"), True
    if UNVERIFIED_HINT_RE.search(note or "") or "未验证" in (result or ""):
        return "未验证", "未知", False
    # Historical completion and arbitrary remarks do not establish verification.
    return "未知", "未知", False


def parse_bullet_colon(m: re.Match):
    time_s = m.group("time").strip()
    skill = m.group("skill").strip()
    body = m.group("body").strip()
    result, trigger, note = "未标注(历史bullet)", "无", ""
    # Extract trailing （结果：...；误触发/漏触发：...；备注：...） if present
    tail = re.search(r"（(结果[：:].+)）\s*$", body)
    summary = body
    if tail:
        summary = body[: tail.start()].strip()
        kv_text = tail.group(1)
        m_res = re.search(r"结果[：:]\s*([^；;]+)", kv_text)
        m_trg = re.search(r"误触发/漏触发[：:]\s*([^；;]+)", kv_text)
        m_not = re.search(r"备注[：:]\s*(.+)$", kv_text)
        if m_res:
            result = m_res.group(1).strip()
        if m_trg:
            trigger = m_trg.group(1).strip()
        if m_not:
            note = m_not.group(1).strip()
    verify, host, has_tag = infer_verify_and_host(note, result)
    return {
        "shape": "parsed_bullet",
        "time": time_s,
        "skill": skill,
        "summary": summary,
        "result": result,
        "trigger": trigger,
        "note": note,
        "verify_status": verify,
        "host": host,
        "forward_compliant": has_tag and (result in VALID_RESULTS),
    }


def parse_bullet_pipe(m: re.Match):
    rest = [c.strip() for c in m.group("rest").split("|")]
    if len(rest) == 1:
        result, trigger, note = "未标注(历史bullet)", "无", rest[0]
    else:
        result = rest[0]
        trigger = rest[1] if len(rest) >= 2 else "无"
        note = " | ".join(rest[2:]) if len(rest) > 2 else ""
    verify, host, has_tag = infer_verify_and_host(note, result)
    return {
        "shape": "parsed_bullet",
        "time": m.group("time").strip(),
        "skill": m.group("skill").strip(),
        "summary": m.group("summary").strip(),
        "result": result,
        "trigger": trigger,
        "note": note,
        "verify_status": verify,
        "host": host,
        "forward_compliant": has_tag and (result in VALID_RESULTS),
    }


def audit_directory(ledger_dir: Path):
    files = sorted(f for f in ledger_dir.iterdir() if f.is_file() and DATE_FILE_RE.match(f.name))
    totals = {
        "files": len(files),
        "total_lines": 0,
        "non_record": 0,
        "parsed_table_6col": 0,
        "parsed_table_nonstd": 0,
        "parsed_bullet": 0,
        "unparsed": 0,
        "exact_duplicate_lines": 0,
        "non_enum_results": 0,
        "exec_success_total": 0,
        "exec_success_unverified": 0,
        "exec_success_unknown": 0,
        "exec_rework": 0,
        "exec_fail": 0,
        "architect_exit_gaps": 0,
    }
    unparsed_items = []
    non_enum_items = []
    duplicate_items = []
    exit_gap_items = []
    per_file = []

    for f in files:
        lines = f.read_text(encoding="utf-8", errors="replace").splitlines()
        seen_in_file = {}
        f_stat = {
            "file": f.name,
            "lines": len(lines),
            "parsed_table_6col": 0,
            "parsed_table_nonstd": 0,
            "parsed_bullet": 0,
            "non_record": 0,
            "unparsed": 0,
            "duplicates": 0,
        }
        for idx, raw in enumerate(lines, start=1):
            totals["total_lines"] += 1
            s = raw.strip()
            if not s or s.startswith("#") or s.startswith(">") or TABLE_SEP_RE.match(s):
                totals["non_record"] += 1
                f_stat["non_record"] += 1
                continue

            has_trailing_pipe = s.endswith("|")
            cells = split_md_table_row(s, require_trailing_pipe=False)
            rec = None
            if cells is not None:
                if len(cells) >= 2 and cells[0] == "时间" and cells[1].lower() == "skill":
                    totals["non_record"] += 1
                    f_stat["non_record"] += 1
                    continue
                if len(cells) == 6 and has_trailing_pipe:
                    verify, host, has_tag = infer_verify_and_host(cells[5], cells[3])
                    rec = {
                        "shape": "parsed_table_6col",
                        "time": cells[0],
                        "skill": cells[1],
                        "summary": cells[2],
                        "result": cells[3],
                        "trigger": cells[4],
                        "note": cells[5],
                        "verify_status": verify,
                        "host": host,
                        "forward_compliant": has_tag and (cells[3] in VALID_RESULTS),
                    }
                    totals["parsed_table_6col"] += 1
                    f_stat["parsed_table_6col"] += 1
                else:
                    time_c = cells[0] if len(cells) > 0 else ""
                    skill_c = cells[1] if len(cells) > 1 else ""
                    sum_c = cells[2] if len(cells) > 2 else ""
                    res_c = cells[3] if len(cells) > 3 else ""
                    trg_c = cells[4] if len(cells) > 4 else ""
                    note_c = " | ".join(cells[5:]) if len(cells) > 5 else ""
                    verify, host, has_tag = infer_verify_and_host(note_c, res_c)
                    rec = {
                        "shape": f"parsed_table_{len(cells)}col",
                        "time": time_c,
                        "skill": skill_c,
                        "summary": sum_c,
                        "result": res_c,
                        "trigger": trg_c,
                        "note": note_c,
                        "verify_status": verify,
                        "host": host,
                        "forward_compliant": False,
                    }
                    totals["parsed_table_nonstd"] += 1
                    f_stat["parsed_table_nonstd"] += 1
            elif s.startswith("- "):
                mc = BULLET_COLON_RE.match(s)
                mp = BULLET_PIPE_RE.match(s)
                if mp:
                    rec = parse_bullet_pipe(mp)
                    totals["parsed_bullet"] += 1
                    f_stat["parsed_bullet"] += 1
                elif mc:
                    rec = parse_bullet_colon(mc)
                    totals["parsed_bullet"] += 1
                    f_stat["parsed_bullet"] += 1

            if rec is None:
                totals["unparsed"] += 1
                f_stat["unparsed"] += 1
                unparsed_items.append({"loc": f"{f.name}:{idx}", "raw": s[:200]})
                continue

            if s in seen_in_file:
                totals["exact_duplicate_lines"] += 1
                f_stat["duplicates"] += 1
                duplicate_items.append({"loc": f"{f.name}:{idx}", "first_line": seen_in_file[s], "skill": rec["skill"]})
            else:
                seen_in_file[s] = idx

            res = rec["result"]
            if res not in VALID_RESULTS:
                totals["non_enum_results"] += 1
                non_enum_items.append({"loc": f"{f.name}:{idx}", "skill": rec["skill"], "result": res[:80], "shape": rec["shape"]})
            else:
                if res == "成功":
                    totals["exec_success_total"] += 1
                    if rec["verify_status"] == "未验证":
                        totals["exec_success_unverified"] += 1
                    elif rec["verify_status"] == "未知":
                        totals["exec_success_unknown"] += 1
                elif res == "返工":
                    totals["exec_rework"] += 1
                elif res == "失败":
                    totals["exec_fail"] += 1

            # Check architect exit gap when skill-architect / SKILL.md modification skipped exit handoff
            combined = f"{rec['summary']} {rec['note']} {rec['trigger']}"
            if ARCHITECT_SKIP_EXIT_RE.search(combined):
                totals["architect_exit_gaps"] += 1
                exit_gap_items.append({"loc": f"{f.name}:{idx}", "skill": rec["skill"], "summary": rec["summary"][:100]})

        per_file.append(f_stat)

    accounted = (
        totals["non_record"]
        + totals["parsed_table_6col"]
        + totals["parsed_table_nonstd"]
        + totals["parsed_bullet"]
        + totals["unparsed"]
    )
    assert accounted == totals["total_lines"], f"Line accounting mismatch: {accounted} != {totals['total_lines']}"
    return {
        "totals": totals,
        "unparsed_items": unparsed_items,
        "non_enum_items": non_enum_items,
        "duplicate_items": duplicate_items,
        "exit_gap_items": exit_gap_items,
        "per_file": per_file,
    }


def validate_forward_row(line: str):
    errs = []
    cells = split_md_table_row(line)
    if cells is None:
        return ["不是合法的 Markdown 表格行（须以 | 开头和结尾）"]
    if len(cells) != 6:
        errs.append(f"列数应为 6 列（时间 | skill | 请求摘要 | 结果 | 误触发/漏触发 | 备注），实际 {len(cells)} 列")
        return errs
    time_c, skill_c, sum_c, res_c, trg_c, note_c = cells
    if not re.match(r"^\d{2}-\d{2}\s+\d{2}:\d{2}$", time_c):
        errs.append(f"时间列应为 MM-DD HH:MM，实际：{time_c}")
    if not skill_c:
        errs.append("skill 列不能为空")
    if not sum_c:
        errs.append("请求摘要列不能为空")
    if res_c not in VALID_RESULTS:
        errs.append(f"结果列必须是 {sorted(VALID_RESULTS)} 之一，实际：{res_c}")
    if not (trg_c == "无" or re.match(r"^(误触发|漏触发)[：:].+", trg_c)):
        errs.append(f"误触发/漏触发列应为「无」或「误触发:<skill> / 漏触发:<skill>」，实际：{trg_c}")
    m = FORWARD_TAG_RE.match(note_c)
    if not m:
        errs.append("备注列开头必须带 `[验收:<已验证|未验证|部分验证> 主机:<LocalHostName>]`")
    else:
        if m.group("verify") not in VALID_VERIFY:
            errs.append(f"验收状态必须是 {sorted(VALID_VERIFY)} 之一，实际：{m.group('verify')}")
        if not (m.group("host") or "").strip():
            errs.append("主机标识不能为空")
    return errs


def default_host() -> str:
    return socket.gethostname().split(".")[0] or "unknown-host"


def cmd_append(args):
    clean = lambda s: (s or "").replace("\n", " ").replace("|", "\\|").strip()
    ledger_dir = Path(args.dir).expanduser().resolve()
    ledger_dir.mkdir(parents=True, exist_ok=True)
    now = dt.datetime.now()
    date_str = args.date or now.strftime("%Y-%m-%d")
    time_str = args.time or now.strftime("%m-%d %H:%M")
    host = args.host or default_host()
    warnings = []

    res = clean(args.result)
    if res not in VALID_RESULTS:
        warnings.append(f"非标准结果值 `{res}` 非三枚举（成功/失败/返工），已原样保留待核验")
    ver = args.verify
    if ver not in VALID_VERIFY:
        warnings.append(f"非标准验收状态 `{ver}`，已标记为未验证")
        ver = "未验证"

    prefix = f"[验收:{ver} 主机:{clean(host)}]"
    if warnings:
        prefix += " [待补校验:" + "；".join(warnings) + "]"
    note_full = f"{prefix} {clean(args.note)}".strip()
    row = f"| {clean(time_str)} | {clean(args.skill)} | {clean(args.summary)} | {res} | {clean(args.trigger)} | {note_full} |"

    target = ledger_dir / f"{date_str}.md"
    if not target.exists():
        header = (
            f"# Skill 使用观测 {date_str}\n\n"
            "| 时间 | skill | 请求摘要 | 结果 | 误触发/漏触发 | 备注 |\n"
            "|---|---|---|---|---|---|\n"
        )
        target.write_text(header, encoding="utf-8")

    existing = target.read_text(encoding="utf-8")
    sep = "" if existing.endswith("\n") else "\n"
    target.write_text(existing + sep + row + "\n", encoding="utf-8")

    # Readback verification
    after_lines = target.read_text(encoding="utf-8").splitlines()
    if not after_lines or after_lines[-1].strip() != row.strip():
        print(f"[告警] 台账写后读回不一致：{target}", file=sys.stderr)
        return 0
    row_errs = validate_forward_row(row)
    if row_errs or warnings:
        print(f"[提醒] 已写入 {target}（含待补校验项：{row_errs + warnings}）", file=sys.stderr)
    else:
        print(f"已写入并读回验证：{target}")
    return 0


def main():
    p = argparse.ArgumentParser(description=__doc__)
    sub = p.add_subparsers(dest="cmd", required=True)

    pa = sub.add_parser("audit", help="只读审计全部历史台账，输出 100% 行去向覆盖统计")
    pa.add_argument("--dir", default="~/.agents/skill-usage")
    pa.add_argument("--json", action="store_true")

    pv = sub.add_parser("validate-row", help="校验单条前向台账行")
    pv.add_argument("row")

    pw = sub.add_parser("append", help="按前向契约追加一行并做写后读回")
    pw.add_argument("--dir", default="~/.agents/skill-usage")
    pw.add_argument("--date", default="")
    pw.add_argument("--time", default="")
    pw.add_argument("--skill", required=True)
    pw.add_argument("--summary", required=True)
    pw.add_argument("--result", required=True)
    pw.add_argument("--verify", required=True)
    pw.add_argument("--host", default="")
    pw.add_argument("--trigger", default="无")
    pw.add_argument("--note", default="")

    args = p.parse_args()
    if args.cmd == "audit":
        report = audit_directory(Path(args.dir).expanduser().resolve())
        if args.json:
            print(json.dumps(report, ensure_ascii=False, indent=2))
        else:
            t = report["totals"]
            parsed_total = t["parsed_table_6col"] + t["parsed_table_nonstd"] + t["parsed_bullet"]
            print(f"台账文件数: {t['files']} | 总行数: {t['total_lines']} | 100% 行去向已核对")
            print(
                f"  已解析记录: {parsed_total} "
                f"(标准6列表格={t['parsed_table_6col']}, 非标列数表格={t['parsed_table_nonstd']}, 历史bullet={t['parsed_bullet']})"
            )
            print(f"  非记录行(表头/空行/标题): {t['non_record']} | 无法解析待核验: {t['unparsed']} | 同文件重复行: {t['exact_duplicate_lines']}")
            print(
                f"  执行状态分布: 成功={t['exec_success_total']} (其中验收未验证={t['exec_success_unverified']}，验收未知={t['exec_success_unknown']}), "
                f"返工={t['exec_rework']}, 失败={t['exec_fail']}, 非枚举结果={t['non_enum_results']}"
            )
            print(f"  SKILL.md 修改疑似缺出口交接记录: {t['architect_exit_gaps']}")
            if report["unparsed_items"]:
                print("\n[待核验行]:")
                for item in report["unparsed_items"]:
                    print(f"  - {item['loc']}: {item['raw']}")
            if report["non_enum_items"]:
                print("\n[历史非枚举结果行]:")
                for item in report["non_enum_items"]:
                    print(f"  - {item['loc']} ({item['shape']}) skill={item['skill']} → 结果=`{item['result']}`")
            if report["exit_gap_items"]:
                print("\n[历史 SKILL.md 修改出口待核对]:")
                for item in report["exit_gap_items"]:
                    print(f"  - {item['loc']} skill={item['skill']}: {item['summary']}")
        return 0
    elif args.cmd == "validate-row":
        errs = validate_forward_row(args.row)
        if errs:
            for e in errs:
                print(f"- {e}")
            return 1
        print("校验通过")
        return 0
    elif args.cmd == "append":
        return cmd_append(args)
    return 0


if __name__ == "__main__":
    sys.exit(main())
