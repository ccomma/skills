#!/usr/bin/env python3
"""Regression tests for the ledger's evidence boundary."""

import argparse
import tempfile
import unittest
from pathlib import Path

from check_usage_ledger import audit_directory, cmd_append, infer_verify_and_host


# 台账证据边界与前向追加不伪造状态回归测试
class EvidenceBoundaryTest(unittest.TestCase):
    # 场景：历史记录仅有普通备注 → 预期：验收状态标为未知，不推断已验证
    def test_legacy_note_is_unknown(self):
        self.assertEqual(("未知", "未知", False),
                         infer_verify_and_host("已执行，等待复测", "成功"))

    # 场景：历史记录明确说明未验证 → 预期：保留未验证负向证据
    def test_legacy_unverified_is_preserved(self):
        self.assertEqual(("未验证", "未知", False),
                         infer_verify_and_host("尚未核验", "成功"))

    # 场景：前向记录带明确验收与主机标签 → 预期：原样提取状态与主机名
    def test_explicit_status_is_preserved(self):
        for status in ("已验证", "部分验证", "未验证"):
            with self.subTest(status=status):
                self.assertEqual((status, "test-mac", True),
                                 infer_verify_and_host(f"[验收:{status} 主机:test-mac] 已执行", "成功"))

    # 场景：审计混合新旧台账行 → 预期：未知与明确未验证分别统计且不改写原文件
    def test_audit_keeps_unknown_separate(self):
        with tempfile.TemporaryDirectory() as folder:
            directory = Path(folder)
            record = directory / "2027-01-01.md"
            original = (
                "| 01-01 01:00 | skill | A | 成功 | 无 | 已执行，等待复测 |\n"
                "| 01-01 01:01 | skill | B | 成功 | 无 | 尚未核验 |\n"
                "| 01-01 01:02 | skill | C | 成功 | 无 | [验收:已验证 主机:test-mac] 测试通过 |\n"
                "| 01-01 01:03 | skill | D | 成功 | 无 | [验收:部分验证 主机:test-mac] 部分通过 |\n"
            )
            record.write_text(original, encoding="utf-8")
            totals = audit_directory(directory)["totals"]
            self.assertEqual(4, totals["exec_success_total"])
            self.assertEqual(1, totals["exec_success_unverified"])
            self.assertEqual(1, totals["exec_success_unknown"])
            self.assertEqual(original, record.read_text(encoding="utf-8"))

    # 场景：追加非三枚举结果值 → 预期：原样保留非枚举值供审计识别，不伪造为成功
    def test_append_keeps_non_enum(self):
        with tempfile.TemporaryDirectory() as folder:
            args = argparse.Namespace(
                dir=folder,
                date="2027-01-01",
                time="01-01 02:00",
                skill="dev-hub",
                summary="测试非枚举结果写入",
                result="部分完成",
                verify="未验证",
                host="test-mac",
                trigger="无",
                note="待续",
            )
            rc = cmd_append(args)
            self.assertEqual(0, rc)
            totals = audit_directory(Path(folder))["totals"]
            self.assertEqual(0, totals["exec_success_total"])
            self.assertEqual(1, totals["non_enum_results"])


if __name__ == "__main__":
    unittest.main()
