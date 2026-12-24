"""Regression: a cross-day task keeps its canonical ID and exact daily capacity."""
import importlib.util
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCRIPT = ROOT / 'devflow-schedule/scripts/check_schedule.py'
spec = importlib.util.spec_from_file_location('check_schedule', SCRIPT)
schedule = importlib.util.module_from_spec(spec)
spec.loader.exec_module(schedule)


def row(day, task='5.2a', hours='16', dep='无'):
    return {'日期': day, '任务编号': task, '任务': '任务', '优先级': 'P0',
            '预计工时': hours + ' 小时', '依赖': dep, '验收条件': '通过验收',
            '状态': '未开始', '备注': ''}


class ScheduleTest(unittest.TestCase):
    def problems(self, *rows, **basis):
        config = {'每日可投入': '8 小时', '截止日期': '2026-12-31'}
        config.update(basis)
        problems = []
        schedule.check(config, rows, problems)
        return problems

    def test_cross_day_existing_suffix(self):
        self.assertEqual([], self.problems(row('2026-12-25 8 小时；2026-12-28 8 小时')))

    def test_legacy_single_date(self):
        self.assertEqual([], self.problems(row('2026-12-25 周五', hours='8')))

    def test_daily_capacity_across_rows(self):
        errors = self.problems(row('2026-12-25 8 小时；2026-12-28 8 小时'),
                               row('2026-12-28 周一', task='5.2b', hours='1'))
        self.assertTrue(any('2026-12-28' in e and '超过' in e for e in errors), errors)

    def test_allocation_sum_must_match(self):
        errors = self.problems(row('2026-12-25 7 小时；2026-12-28 8 小时'))
        self.assertTrue(any('合计' in e and '16' in e for e in errors), errors)

    def test_dependency_must_follow_last_day(self):
        errors = self.problems(row('2026-12-25 4 小时；2026-12-28 4 小时', hours='8'),
                               row('2026-12-25 周五', task='5.2b', hours='1', dep='5.2a'))
        self.assertTrue(any('5.2a' in e and '完成日期' in e for e in errors), errors)

    def test_dependency_on_last_day_is_allowed(self):
        self.assertEqual([], self.problems(row('2026-12-25 4 小时；2026-12-28 4 小时', hours='8'),
                                          row('2026-12-28 周一', task='5.2b', hours='1', dep='5.2a')))

    def test_deadline_last_day(self):
        errors = self.problems(row('2026-12-25 8 小时；2026-12-28 8 小时'), **{'截止日期': '2026-12-25'})
        self.assertTrue(any('晚于截止日期' in e for e in errors), errors)

    def test_off_day_checked(self):
        errors = self.problems(row('2026-12-25 8 小时；2026-12-28 8 小时'), **{'不工作的日期': '2026-12-28'})
        self.assertTrue(any('2026-12-28' in e and '不工作的日期' in e for e in errors), errors)

    def test_reversed_duplicate_and_malformed_dates(self):
        for dates in ('2026-12-28 8 小时；2026-12-25 8 小时',
                      '2026-12-25 8 小时；2026-12-25 8 小时',
                      '2026-12-25 8 小时；2026-12-28'):
            with self.subTest(dates=dates):
                self.assertTrue(self.problems(row(dates)))

    def test_align_is_valid_on_current_python(self):
        align = ROOT / 'devflow/scripts/check_align.py'
        compile(align.read_text(encoding='utf-8'), str(align), 'exec')


if __name__ == '__main__':
    unittest.main()
