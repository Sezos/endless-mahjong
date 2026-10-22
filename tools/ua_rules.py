"""The money rules in code (phase-2 brief 2.3, 2.4, 2.6 and the 3F safety rails; D21, D25).

This is the only thing that writes budgets or statuses to an ad platform. It reads docs/ua-config.json (monthly
caps, shares, multiplier, placeholder CPI targets, channel go-live dates), computes the day's allowed total, sets
platform budgets at allowed / 1.25 (Meta and Apple may over-deliver a daily budget by 25%), refuses any write
beyond the month's cap, logs every write with before, after, the rule that fired and the age of the data, and
runs in dry-run mode (log, no writes) for the first seven days of every channel.

    tools/python.sh tools/ua_rules.py status            the day's allowance and each channel's mode
"""
import calendar, datetime, json, os, sys
from dataclasses import dataclass

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIG_PATH = os.path.join(ROOT, "docs", "ua-config.json")
LOG_PATH = os.path.join(ROOT, "docs", "ua-log.jsonl")


class CapExceeded(Exception):
    """A write would take the month past its cap; nothing was sent."""


def load_config(path=CONFIG_PATH):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def month_cap(config, day):
    """The month's hard cap in dollars; a month without a cap has 0 (D25: December is decided on 1 December)."""
    return float(config["monthly_cap_usd"].get(day.strftime("%Y-%m"), 0))


def active_plan(config, day):
    """The approved spending plan running on [day]: a plan is approved only once Badral's yes has given it a start
    date (D21: the $150 test; later plans per D25)."""
    for plan in config.get("plans", []):
        if plan.get("start") and plan.get("end"):
            if datetime.date.fromisoformat(plan["start"]) <= day <= datetime.date.fromisoformat(plan["end"]):
                return plan
    return None


def allowed_today(config, day, spent_month, plan_spent=0.0):
    """What may be spent today: the active plan's daily amount, never more than what is left of the plan's total
    or of the month's cap. No approved plan, no spend."""
    plan = active_plan(config, day)
    if plan is None:
        return 0.0
    left = min(month_cap(config, day) - spent_month, float(plan["total_usd"]) - plan_spent, float(plan["daily_usd"]))
    return max(0.0, left)


def platform_budget(config, allowed):
    """The daily budget to set on a platform so that its 25% over-delivery still lands inside [allowed]."""
    return allowed / config["platform_overdelivery"]


def channel_dry_run(config, channel, day):
    """A channel writes nothing until it has been live for the configured number of days (7)."""
    since = config["channels"].get(channel, {}).get("live_since")
    if not since:
        return True
    live = datetime.date.fromisoformat(since)
    return (day - live).days < config["dry_run_days_per_channel"]


@dataclass
class Campaign:
    """One campaign as the daily routine reads it (rule 2.6: an Advantage+ campaign, a manual Meta campaign, or
    an Apple Ads campaign). Money in dollars; ROAS as a fraction (0.5 = 50%)."""
    id: str
    channel: str
    platform: str  # "android" or "ios"
    budget: float
    spend_total: float
    days_live: int
    hours_since_first_spend: float
    cpi_7d: float
    d7_roas: float
    cohort_age_days: int
    in_learning: bool
    hours_since_last_change: float
    low_checks: int  # consecutive checks under 60% predicted D90 ROAS


@dataclass
class Decision:
    action: str  # "pause", "reduce", "hold", "scale"
    new_budget: float
    rule: str
    low_checks: int


def target_cpi(config, platform):
    """Placeholder targets until a 7-day cohort exists (rule 2.1); the weekly routine replaces them."""
    return float(config["target_cpi_usd"][platform])


def decide(config, c):
    """Rule 2.6 for one campaign, in order: early kill on CPI, cohort age (2.4), then predicted D90 ROAS
    (D7 ROAS x M, rule 2.3) against 120% / 80% / 60%."""
    target = target_cpi(config, c.platform)
    floor = 10 * target
    spend_old_enough = c.platform == "android" or c.hours_since_first_spend >= 72
    if spend_old_enough and c.cpi_7d > 3 * target and c.spend_total >= 60 and c.days_live >= 3:
        return Decision("pause", 0.0, "2.6 early kill: CPI > 3x target", c.low_checks)
    min_age = 7 if c.platform == "android" else 10
    if c.cohort_age_days < min_age:
        return Decision("hold", c.budget, "2.4 cohort too young; kill rules only", c.low_checks)
    predicted = c.d7_roas * config["m_multiplier"]
    can_step = c.hours_since_last_change >= 72
    if predicted < 0.6:
        if c.low_checks + 1 >= 2:
            return Decision("pause", 0.0, "2.6 predicted D90 ROAS < 60% on two checks", c.low_checks + 1)
        return Decision("reduce" if can_step else "hold", max(floor, c.budget * 0.8) if can_step else c.budget,
                        "2.6 predicted D90 ROAS < 60% (first check)", c.low_checks + 1)
    if predicted < 0.8:
        if can_step:
            return Decision("reduce", max(floor, c.budget * 0.8), "2.6 predicted D90 ROAS < 80%: -20%", 0)
        return Decision("hold", c.budget, "2.6 < 80% but changed within 72 h", 0)
    if predicted < 1.2:
        return Decision("hold", c.budget, "2.6 predicted D90 ROAS 80-120%: hold", 0)
    if c.in_learning or not can_step or c.cpi_7d > target:
        return Decision("hold", c.budget, "2.6 >= 120% but in learning, changed within 72 h or CPI over target", 0)
    return Decision("scale", max(floor, c.budget * 1.2), "2.6 predicted D90 ROAS >= 120%: +20%", 0)


def apply_caps(config, allowed, wanted):
    """Never more than 40% of the day's allowance in one campaign or 70% in one channel. [wanted] maps
    (channel, campaign id) to the budget the rules asked for."""
    per_campaign = allowed * config["max_share_per_campaign"]
    plan = {k: min(v, per_campaign) for k, v in wanted.items()}
    per_channel = allowed * config["max_share_per_channel"]
    for channel in {k[0] for k in plan}:
        keys = [k for k in plan if k[0] == channel]
        total = sum(plan[k] for k in keys)
        if total > per_channel:
            for k in keys:
                plan[k] = plan[k] * per_channel / total
    return plan


def write_budget(config, channel, campaign_id, before, after, rule, data_age, dry_run, writer, log_path=LOG_PATH,
                 spent_month=0.0, today=None):
    """The one door to an ad platform. Logs every attempt; refuses a budget whose month could pass the cap."""
    today = today or datetime.date.today()
    days_left = calendar.monthrange(today.year, today.month)[1] - today.day + 1
    exposure = spent_month + after * config["platform_overdelivery"] * days_left
    entry = {"at": datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds"), "channel": channel,
             "campaign": campaign_id, "before": before, "after": after, "rule": rule, "data_age": data_age,
             "dry_run": bool(dry_run)}
    if not dry_run and exposure > month_cap(config, today):
        entry["refused"] = "cap: month to date %.2f + %.2f x %.2f x %d days > %.2f" % (
            spent_month, after, config["platform_overdelivery"], days_left, month_cap(config, today))
        _log(log_path, entry)
        raise CapExceeded(entry["refused"])
    _log(log_path, entry)
    if not dry_run:
        writer(campaign_id, after)


def _log(path, entry):
    with open(path, "a", encoding="utf-8") as handle:
        handle.write(json.dumps(entry, sort_keys=True) + "\n")


def alarms(spent_yesterday, planned_yesterday, events):
    """3F safety rails: any of these pauses scaling (running campaigns keep running) and raises a Badral task."""
    out = []
    if planned_yesterday > 0 and spent_yesterday > 1.3 * planned_yesterday:
        out.append("spend 1.3x plan: $%.2f spent against $%.2f planned" % (spent_yesterday, planned_yesterday))
    labels = {"payment_failed": "payment failure", "disapproved": "ad or account disapproval",
              "verification": "verification request"}
    for e in events:
        if e.startswith("http_401") or e.startswith("http_403"):
            out.append("source refused access (%s)" % e.split(":", 1)[-1])
        elif e in labels:
            out.append(labels[e])
    return out


def main(argv):
    config = load_config()
    if len(argv) > 1 and argv[1] == "status":
        today = datetime.date.today()
        print("cap %s: $%.0f" % (today.strftime("%Y-%m"), month_cap(config, today)))
        for channel in config["channels"]:
            print("%s: %s" % (channel, "dry run" if channel_dry_run(config, channel, today) else "live"))
        return
    sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
