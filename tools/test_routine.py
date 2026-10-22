"""Tests for tools/routine.py: idempotent reports and ledger, missed days, n/a everywhere a source fails.
Run: tools/python.sh -m unittest tools/test_routine.py"""
import datetime, os, sys, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import routine as R
import ua_rules

D = datetime.date


class Sections(unittest.TestCase):
    def test_a_second_run_replaces_its_own_section_only(self):
        first = R.replace_section("# Report\n\nHand-written first report.\n", "daily", "run 1")
        second = R.replace_section(first, "daily", "run 2")
        self.assertIn("Hand-written first report.", second)
        self.assertIn("run 2", second)
        self.assertNotIn("run 1", second)
        self.assertEqual(second.count("routine:daily:start"), 1)
        both = R.replace_section(second, "weekly", "week")
        self.assertIn("run 2", both)
        self.assertIn("week", both)


class Ledger(unittest.TestCase):
    def test_one_row_per_day_in_date_order(self):
        text = R.upsert_ledger_row("", D(2026, 10, 22), ["a"] * 9)
        text = R.upsert_ledger_row(text, D(2026, 10, 21), ["b"] * 9)
        text = R.upsert_ledger_row(text, D(2026, 10, 22), ["c"] * 9)
        self.assertEqual(R.ledger_days(text), [D(2026, 10, 21), D(2026, 10, 22)])
        self.assertIn("| 2026-10-22 | c |", text)
        self.assertNotIn("| 2026-10-22 | a |", text)
        self.assertTrue(text.startswith("# Ledger"))

    def test_missed_days_are_filled_up_to_seven(self):
        text = R.upsert_ledger_row("", D(2026, 10, 18), ["x"] * 9)
        self.assertEqual(R.missing_days(text, D(2026, 10, 21)), [D(2026, 10, 19), D(2026, 10, 20), D(2026, 10, 21)])
        self.assertEqual(len(R.missing_days(text, D(2026, 11, 30))), 7)
        self.assertEqual(R.missing_days("", D(2026, 10, 21)), [D(2026, 10, 21)])
        done = R.upsert_ledger_row(text, D(2026, 10, 21), ["x"] * 9)
        self.assertEqual(R.missing_days(done, D(2026, 10, 21)), [])

    def test_month_spend_reads_both_channels(self):
        text = R.upsert_ledger_row("", D(2026, 11, 5), ["n/a", "n/a", "n/a", "$10.00", "$2.50", "$0.00", "$0.00", "n/a", "s"])
        text = R.upsert_ledger_row(text, D(2026, 11, 6), ["n/a", "n/a", "n/a", "$7.00", "n/a", "$0.00", "$0.00", "n/a", "s"])
        text = R.upsert_ledger_row(text, D(2026, 10, 30), ["n/a", "n/a", "n/a", "$99.00", "n/a", "$0.00", "$0.00", "n/a", "s"])
        self.assertAlmostEqual(R._spent_month(text, D(2026, 11, 7)), 19.5)


class Report(unittest.TestCase):
    def test_every_unreadable_source_is_na_with_a_reason_and_a_needs_item(self):
        names = ("app_store", "itunes", "play_track", "play_reviews", "play_public", "play_vitals", "crashlytics", "ga4",
                 "admob", "meta", "site")
        readings = {n: R.Reading(n, note="%s unreachable" % n) for n in names}
        config = ua_rules.load_config()
        text = R.render_daily(D(2026, 10, 22), D(2026, 10, 21), readings, {}, 0.0, {"meta": "dry run"}, [], 0.0, config)
        lines = [l for l in text.splitlines() if l[:3].rstrip(".").isdigit() or l[:2].rstrip(".").isdigit()]
        self.assertEqual(len(lines), 10, "ten numbered lines")
        self.assertIn("n/a (admob unreachable)", text)
        self.assertIn("- ga4 unreachable", text)
        self.assertNotRegex(text, r"\$\d+\.\d\d \(AdMob", "no made-up revenue")


if __name__ == "__main__":
    unittest.main()
