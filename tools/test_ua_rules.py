"""Tests for tools/ua_rules.py: the phase-2 brief's money rules (2.3, 2.4, 2.6, 3F safety rails).
Run: tools/python.sh -m unittest tools/test_ua_rules.py"""
import datetime, json, os, sys, tempfile, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ua_rules as R

CONFIG = {
    "monthly_cap_usd": {"2026-11": 250},
    "max_share_per_campaign": 0.4,
    "max_share_per_channel": 0.7,
    "platform_overdelivery": 1.25,
    "dry_run_days_per_channel": 7,
    "m_multiplier": 2.5,
    "target_cpi_usd": {"android": 0.60, "ios": 1.00},
    "channels": {"meta": {"live_since": "2026-11-05"}, "apple_ads": {"live_since": None}},
    "plans": [{"name": "test-150", "channel": "meta", "start": "2026-11-05", "end": "2026-11-11", "daily_usd": 30, "total_usd": 150}],
}


def campaign(**kw):
    base = dict(id="c1", channel="meta", platform="android", budget=10.0, spend_total=80.0, days_live=8,
                hours_since_first_spend=8 * 24, cpi_7d=0.50, d7_roas=0.55, cohort_age_days=8, in_learning=False,
                hours_since_last_change=96, low_checks=0)
    base.update(kw)
    return R.Campaign(**base)


class Allowance(unittest.TestCase):
    def test_spending_follows_only_an_approved_plan(self):
        self.assertEqual(R.allowed_today(CONFIG, datetime.date(2026, 11, 4), spent_month=0.0), 0.0, "before the plan")
        self.assertEqual(R.allowed_today(CONFIG, datetime.date(2026, 11, 5), spent_month=0.0), 30.0)
        self.assertEqual(R.allowed_today(CONFIG, datetime.date(2026, 11, 12), spent_month=140.0), 0.0, "after the plan")

    def test_the_plan_total_and_the_month_cap_both_bind(self):
        self.assertEqual(R.allowed_today(CONFIG, datetime.date(2026, 11, 9), spent_month=140.0, plan_spent=140.0), 10.0)
        self.assertEqual(R.allowed_today(CONFIG, datetime.date(2026, 11, 9), spent_month=245.0, plan_spent=100.0), 5.0)
        self.assertEqual(R.allowed_today(CONFIG, datetime.date(2026, 11, 9), spent_month=260.0, plan_spent=100.0), 0.0)

    def test_a_plan_without_a_start_date_is_not_approved(self):
        draft = dict(CONFIG, plans=[dict(CONFIG["plans"][0], start=None)])
        self.assertEqual(R.allowed_today(draft, datetime.date(2026, 11, 6), spent_month=0.0), 0.0)
        self.assertEqual(R.allowed_today(CONFIG, datetime.date(2026, 12, 2), spent_month=0.0), 0.0,
                         "December has no cap until Badral decides it (D25)")

    def test_platform_budget_leaves_room_for_overdelivery(self):
        self.assertAlmostEqual(R.platform_budget(CONFIG, 12.5), 10.0)


class Rules(unittest.TestCase):
    def test_android_early_kill_after_60_dollars_and_3_days(self):
        d = R.decide(CONFIG, campaign(cpi_7d=1.90, spend_total=61, days_live=3, cohort_age_days=3))
        self.assertEqual((d.action, d.rule), ("pause", "2.6 early kill: CPI > 3x target"))
        d = R.decide(CONFIG, campaign(cpi_7d=1.90, spend_total=59, days_live=4, cohort_age_days=4))
        self.assertNotEqual(d.action, "pause", "not before $60")
        d = R.decide(CONFIG, campaign(cpi_7d=1.90, spend_total=80, days_live=2, cohort_age_days=2))
        self.assertNotEqual(d.action, "pause", "not before 3 days")

    def test_ios_early_kill_only_on_spend_72_hours_old(self):
        young = campaign(platform="ios", cpi_7d=3.5, spend_total=70, days_live=3, hours_since_first_spend=60, cohort_age_days=3)
        self.assertNotEqual(R.decide(CONFIG, young).action, "pause")
        old = campaign(platform="ios", cpi_7d=3.5, spend_total=70, days_live=4, hours_since_first_spend=80, cohort_age_days=4)
        self.assertEqual(R.decide(CONFIG, old).action, "pause")

    def test_young_cohorts_only_kill_rules(self):
        d = R.decide(CONFIG, campaign(cohort_age_days=6, d7_roas=0.9))
        self.assertEqual((d.action, d.rule), ("hold", "2.4 cohort too young; kill rules only"))
        d = R.decide(CONFIG, campaign(platform="ios", cohort_age_days=9, d7_roas=0.9, cpi_7d=0.8))
        self.assertEqual(d.action, "hold", "iOS needs 10 days (SKAN postback 2)")

    def test_scale_20_percent_at_120_percent_predicted_roas(self):
        d = R.decide(CONFIG, campaign(d7_roas=0.50))  # 0.50 x 2.5 = 125%
        self.assertEqual(d.action, "scale")
        self.assertAlmostEqual(d.new_budget, 12.0)

    def test_no_scale_in_learning_too_soon_or_cpi_over_target(self):
        for kw in (dict(in_learning=True), dict(hours_since_last_change=48), dict(cpi_7d=0.70)):
            self.assertEqual(R.decide(CONFIG, campaign(d7_roas=0.50, **kw)).action, "hold", kw)

    def test_hold_between_80_and_120(self):
        self.assertEqual(R.decide(CONFIG, campaign(d7_roas=0.40)).action, "hold")  # 100%

    def test_reduce_below_80_pause_below_60_twice(self):
        d = R.decide(CONFIG, campaign(d7_roas=0.28))  # 70%
        self.assertEqual(d.action, "reduce")
        self.assertAlmostEqual(d.new_budget, 8.0)
        first = R.decide(CONFIG, campaign(d7_roas=0.20, low_checks=0))  # 50%
        self.assertEqual((first.action, first.low_checks), ("reduce", 1))
        second = R.decide(CONFIG, campaign(d7_roas=0.20, low_checks=1))
        self.assertEqual(second.action, "pause")

    def test_never_below_the_minimum_budget(self):
        d = R.decide(CONFIG, campaign(d7_roas=0.28, budget=6.5))
        self.assertAlmostEqual(d.new_budget, 6.0, msg="10 x the $0.60 target")


class Caps(unittest.TestCase):
    def test_campaign_and_channel_shares(self):
        plan = R.apply_caps(CONFIG, allowed=20.0, wanted={("meta", "a"): 15.0, ("meta", "b"): 15.0})
        self.assertLessEqual(plan[("meta", "a")], 8.0 + 1e-9)  # 40% of $20
        self.assertLessEqual(sum(plan.values()), 14.0 + 1e-9)  # 70% of $20 in one channel


class Writes(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.mkdtemp()
        self.log = os.path.join(self.dir, "ua-log.jsonl")
        self.sent = []

    def writer(self, campaign_id, budget):
        self.sent.append((campaign_id, budget))

    def test_dry_run_logs_and_never_writes(self):
        R.write_budget(CONFIG, "meta", "c1", before=10, after=12, rule="2.6 scale", data_age="1 d", dry_run=True,
                       writer=self.writer, log_path=self.log, spent_month=10, today=datetime.date(2026, 11, 20))
        self.assertEqual(self.sent, [])
        entry = json.loads(open(self.log).read().splitlines()[-1])
        self.assertEqual((entry["dry_run"], entry["before"], entry["after"], entry["rule"]), (True, 10, 12, "2.6 scale"))

    def test_first_7_days_of_a_channel_are_dry_run(self):
        self.assertTrue(R.channel_dry_run(CONFIG, "meta", datetime.date(2026, 11, 11)))
        self.assertFalse(R.channel_dry_run(CONFIG, "meta", datetime.date(2026, 11, 12)))
        self.assertTrue(R.channel_dry_run(CONFIG, "apple_ads", datetime.date(2026, 11, 20)), "not live yet")

    def test_refuses_a_write_beyond_the_cap(self):
        with self.assertRaises(R.CapExceeded):
            R.write_budget(CONFIG, "meta", "c1", before=10, after=20, rule="2.6 scale", data_age="1 d", dry_run=False,
                           writer=self.writer, log_path=self.log, spent_month=240, today=datetime.date(2026, 11, 29))
        self.assertEqual(self.sent, [])

    def test_live_write_goes_through_and_is_logged(self):
        # $100 spent, 11 days left: $10 a day with 25% over-delivery reaches $237.50, inside the $250 cap.
        R.write_budget(CONFIG, "meta", "c1", before=8, after=10, rule="2.6 scale", data_age="1 d", dry_run=False,
                       writer=self.writer, log_path=self.log, spent_month=100, today=datetime.date(2026, 11, 20))
        self.assertEqual(self.sent, [("c1", 10)])


class Safety(unittest.TestCase):
    def test_alarms_pause_scaling(self):
        self.assertEqual(R.alarms(spent_yesterday=8, planned_yesterday=10, events=[]), [])
        self.assertIn("spend 1.3x plan", R.alarms(spent_yesterday=14, planned_yesterday=10, events=[])[0])
        a = R.alarms(spent_yesterday=0, planned_yesterday=0, events=["payment_failed", "http_403:Play vitals"])
        self.assertEqual(len(a), 2)


if __name__ == "__main__":
    unittest.main()
