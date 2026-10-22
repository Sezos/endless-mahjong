"""Endless Mahjong routines (phase-2 brief 3F): daily "UA and health", weekly, monthly.

    tools/python.sh tools/routine.py daily   [--date YYYY-MM-DD] [--no-commit] [--publish]
    tools/python.sh tools/routine.py weekly  [--date YYYY-MM-DD] [--no-commit] [--publish]
    tools/python.sh tools/routine.py monthly [--date YYYY-MM-DD] [--no-commit] [--publish]

Every figure carries its source and its age; anything not readable is written "n/a (...)" with the reason, and a
source that refuses access (HTTP 401/403) becomes a "needs Badral" item. Runs are idempotent per day: the report
section and the ledger row for a day are replaced, never duplicated, and a missed day is filled by the next run.

Budget and status writes to ad platforms go only through tools/ua_rules.py, which is in dry run for the first
seven days of every channel. --publish (push to GitHub, update ClickUp) is off until Badral says yes in chat.
Secrets are read from ~/.config/endless-mahjong and ~/.appstoreconnect and never printed or written here.
"""
import argparse, calendar, datetime, json, os, re, subprocess, sys, time, urllib.error, urllib.parse, urllib.request

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOLS)
sys.path.insert(0, TOOLS)
import ua_rules  # noqa: E402

CONFIG_DIR = os.path.expanduser(os.environ.get("EM_CONFIG", "~/.config/endless-mahjong"))
REPORTS = os.path.join(ROOT, "docs", "reports")
LEDGER = os.path.join(ROOT, "docs", "ledger.md")
STATE = os.path.join(ROOT, "docs", "ops", "routine-state.json")
PACKAGE = "dev.badral.endlessmahjong"
APP_STORE_ID = "6824193048"
SITE = "https://mahjong.badral.dev/"
SITE_PAGES = ("", "privacy.html", "terms.html", "support.html", "delete-data.html", "how-it-works.html", "app-ads.txt")
CLICKUP_UA_LIST = "1100450000006715"
CLICKUP_BADRAL_LIST = "1100450000006716"
LA = "America/Los_Angeles"


class Reading:
    """One source's answer. [value] is None when the source could not be read; [note] says why."""

    def __init__(self, name, value=None, source="", age="", note=None, refused=False):
        self.name, self.value, self.source, self.age, self.note, self.refused = name, value, source, age, note, refused

    def text(self, fmt):
        if self.value is None:
            return "n/a (%s)" % self.note
        return "%s (%s, %s)" % (fmt(self.value), self.source, self.age)


def now_utc():
    return datetime.datetime.now(datetime.timezone.utc)


def stamp():
    return now_utc().strftime("%d %b %H:%M UTC")


def http_json(url, headers=None, body=None, method=None, timeout=60):
    req = urllib.request.Request(url, data=json.dumps(body).encode() if body is not None else None,
                                 method=method or ("POST" if body is not None else "GET"))
    for k, v in (headers or {}).items():
        req.add_header(k, v)
    if body is not None:
        req.add_header("Content-Type", "application/json")
    with urllib.request.urlopen(req, timeout=timeout) as response:
        text = response.read().decode()
        return json.loads(text) if text else {}


def guarded(name, source, fn):
    """Runs a reader; turns every failure into an n/a Reading (401/403 marked as refused access)."""
    try:
        return fn()
    except urllib.error.HTTPError as error:
        detail = ""
        try:
            detail = json.loads(error.read().decode()).get("error", {}).get("message", "")
        except Exception:
            pass
        detail = re.sub(r"https?://\S+", "", detail).split(". ")[0][:120]
        return Reading(name, source=source, note="%s HTTP %s%s" % (source, error.code, ": " + detail if detail else ""),
                       refused=error.code in (401, 403))
    except SystemExit as exit_:
        return Reading(name, source=source, note="%s: %s" % (source, exit_))
    except Exception as error:
        return Reading(name, source=source, note="%s: %s" % (source, type(error).__name__))


# ---------- sources ----------

def google_token(scope):
    """Service-account token (the Play uploader account, granted per API by Badral)."""
    import play
    import jwtlite
    info = play.load_credentials()
    now = int(time.time())
    signed = jwtlite.encode({"iss": info["client_email"], "scope": scope, "aud": info["token_uri"], "iat": now,
                             "exp": now + 3600}, info["private_key"], "RS256", {"kid": info["private_key_id"]})
    body = urllib.parse.urlencode({"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer", "assertion": signed}).encode()
    with urllib.request.urlopen(urllib.request.Request(info["token_uri"], data=body), timeout=60) as response:
        return json.load(response)["access_token"]


def read_env(name):
    path = os.path.join(CONFIG_DIR, name)
    env = {}
    if os.path.exists(path):
        for line in open(path):
            if "=" in line and not line.startswith("#"):
                k, v = line.strip().split("=", 1)
                env[k] = v
    return env


def src_app_store():
    import asc
    api = asc.Api(asc.load_env())
    app = api.env["ASC_APP_ID"]
    versions = api.call("GET", "/apps/%s/appStoreVersions?limit=3" % app).get("data", [])
    latest = versions[0]["attributes"] if versions else {}
    reviews = api.call("GET", "/apps/%s/customerReviews?sort=-createdDate&limit=20" % app).get("data", [])
    return Reading("app_store", {
        "version": latest.get("versionString"), "state": latest.get("appStoreState"),
        "reviews": [{"id": r["id"], "rating": r["attributes"].get("rating"), "title": r["attributes"].get("title"),
                     "date": r["attributes"].get("createdDate", "")[:10]} for r in reviews],
    }, "App Store Connect API", stamp())


def src_itunes():
    data = http_json("https://itunes.apple.com/lookup?id=%s&country=us" % APP_STORE_ID)
    return Reading("itunes", {"released": data.get("resultCount", 0) > 0}, "iTunes lookup", stamp())


def src_play_track():
    import play
    api = play.Api(play.load_credentials())
    edit = api.call("POST", "/edits", {})["id"]
    try:
        tracks = api.call("GET", "/edits/%s/tracks" % edit).get("tracks", [])
    finally:
        api.call("DELETE", "/edits/%s" % edit)  # a read-only edit, discarded
    prod = [r for t in tracks if t["track"] == "production" for r in t.get("releases", [])]
    return Reading("play_track", {"release": prod[0].get("name") if prod else None,
                                  "status": prod[0].get("status") if prod else None}, "Android Publisher API", stamp())


def src_play_reviews():
    token = google_token("https://www.googleapis.com/auth/androidpublisher")
    data = http_json("https://androidpublisher.googleapis.com/androidpublisher/v3/applications/%s/reviews?maxResults=100" % PACKAGE,
                     {"Authorization": "Bearer " + token})
    out = []
    for r in data.get("reviews", []):
        c = (r.get("comments") or [{}])[0].get("userComment", {})
        out.append({"id": r.get("reviewId"), "rating": c.get("starRating"),
                    "date": datetime.datetime.fromtimestamp(int(c.get("lastModified", {}).get("seconds", 0)),
                                                            datetime.timezone.utc).strftime("%Y-%m-%d")})
    return Reading("play_reviews", out, "Android Publisher reviews (last 7 days)", stamp())


def src_play_public():
    req = urllib.request.Request("https://play.google.com/store/apps/details?id=%s&hl=en_US&gl=US" % PACKAGE,
                                 headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=60) as response:
        page = response.read().decode("utf-8", "replace")
    m = re.search(r">([0-9.,]+[KM]?\+)<", page)
    return Reading("play_public", {"downloads": m.group(1) if m else None}, "Play public page", stamp())


def src_play_vitals(day):
    token = google_token("https://www.googleapis.com/auth/playdeveloperreporting")
    nxt = day + datetime.timedelta(days=1)
    d = lambda x: {"year": x.year, "month": x.month, "day": x.day, "timeZone": {"id": LA}}
    data = http_json("https://playdeveloperreporting.googleapis.com/v1beta1/apps/%s/crashRateMetricSet:query" % PACKAGE,
                     {"Authorization": "Bearer " + token},
                     {"timelineSpec": {"aggregationPeriod": "DAILY", "startTime": d(day), "endTime": d(nxt)},
                      "metrics": ["crashRate", "userPerceivedCrashRate", "distinctUsers"]})
    rows = data.get("rows", [])
    if not rows:
        return Reading("play_vitals", note="Play vitals: no row for %s yet (Play lags about 2 days)" % day)
    metrics = {m["metric"]: m.get("decimalValue", {}).get("value") for m in rows[0].get("metrics", [])}
    return Reading("play_vitals", metrics, "Play Developer Reporting", "%s LA day" % day)


def src_crashlytics(day):
    env = read_env("firebase.env")
    project, app = env.get("FIREBASE_PROJECT", "endless-mahjong-68b29"), env.get("FIREBASE_ANDROID_APP_ID", "1:494682114906:android:1da42587852c40bae24163")
    token = google_token("https://www.googleapis.com/auth/cloud-platform")
    start, end = day.isoformat() + "T00:00:00Z", (day + datetime.timedelta(days=1)).isoformat() + "T00:00:00Z"
    url = ("https://firebasecrashlytics.googleapis.com/v1alpha/projects/%s/apps/%s/reports/topVersions?"
           "granularity=TIME_GRANULARITY_DAY&filter.interval.startTime=%s&filter.interval.endTime=%s") % (
        project, urllib.parse.quote(app), start, end)
    data = http_json(url, {"Authorization": "Bearer " + token})
    found = _find_key(data, "crashFreeUsersPercentage")
    if found is None:
        return Reading("crashlytics", note="Crashlytics API answered without a crash-free figure for %s" % day)
    return Reading("crashlytics", {"crash_free_users": found}, "Crashlytics API (Android)", "%s UTC day" % day)


def _find_key(node, key):
    if isinstance(node, dict):
        if key in node:
            return node[key]
        for v in node.values():
            r = _find_key(v, key)
            if r is not None:
                return r
    elif isinstance(node, list):
        for v in node:
            r = _find_key(v, key)
            if r is not None:
                return r
    return None


def src_ga4(day):
    prop = read_env("firebase.env").get("GA4_PROPERTY_ID")
    if not prop:
        return Reading("ga4", note="GA4 property id and Viewer access not set up yet; on the Badral list")
    token = google_token("https://www.googleapis.com/auth/analytics.readonly")
    cohorts = []
    for back in (1, 3, 7):
        c = day - datetime.timedelta(days=back)
        cohorts.append({"name": "d%d" % back, "dimension": "firstSessionDate",
                        "dateRange": {"startDate": c.isoformat(), "endDate": c.isoformat()}})
    data = http_json("https://analyticsdata.googleapis.com/v1beta/properties/%s:runReport" % prop,
                     {"Authorization": "Bearer " + token},
                     {"dimensions": [{"name": "cohort"}, {"name": "cohortNthDay"}],
                      "metrics": [{"name": "cohortActiveUsers"}, {"name": "cohortTotalUsers"}],
                      "cohortSpec": {"cohorts": cohorts, "cohortsRange": {"granularity": "DAILY", "startOffset": 0, "endOffset": 7}}})
    out = {}
    for row in data.get("rows", []):
        name, nth = row["dimensionValues"][0]["value"], int(row["dimensionValues"][1]["value"])
        active, total = (float(m["value"]) for m in row["metricValues"])
        if total and "d%d" % nth == name:
            out["D%d" % nth] = (active / total, int(total))
    return Reading("ga4", out, "GA4 Data API", "cohorts to %s (GA4 lags 24-48 h)" % day)


def src_admob(day):
    cred = read_env("admob-oauth.env")
    if not cred.get("ADMOB_REFRESH_TOKEN"):
        return Reading("admob", note="AdMob Reporting API waits for Badral's one-time OAuth consent")
    body = urllib.parse.urlencode({"client_id": cred["ADMOB_CLIENT_ID"], "client_secret": cred["ADMOB_CLIENT_SECRET"],
                                   "refresh_token": cred["ADMOB_REFRESH_TOKEN"], "grant_type": "refresh_token"}).encode()
    with urllib.request.urlopen(urllib.request.Request("https://oauth2.googleapis.com/token", data=body), timeout=60) as r:
        token = json.load(r)["access_token"]
    pub = read_env("admob.env")["ADMOB_PUBLISHER_ID"]
    d = {"year": day.year, "month": day.month, "day": day.day}
    rows = http_json("https://admob.googleapis.com/v1/accounts/%s/networkReport:generate" % pub,
                     {"Authorization": "Bearer " + token},
                     {"reportSpec": {"dateRange": {"startDate": d, "endDate": d}, "dimensions": ["FORMAT"],
                                     "metrics": ["ESTIMATED_EARNINGS", "IMPRESSIONS", "IMPRESSION_RPM"],
                                     "localizationSettings": {"currencyCode": "USD"}, "timeZone": LA}})
    out = {}
    for item in rows if isinstance(rows, list) else []:
        row = item.get("row")
        if not row:
            continue
        fmt = row["dimensionValues"]["FORMAT"]["value"]
        m = row["metricValues"]
        out[fmt] = {"usd": int(m["ESTIMATED_EARNINGS"]["microsValue"]) / 1e6, "impressions": int(m["IMPRESSIONS"]["integerValue"]),
                    "ecpm": m.get("IMPRESSION_RPM", {}).get("doubleValue")}
    return Reading("admob", out, "AdMob Reporting API", "%s LA day" % day)


def src_meta(day):
    env = read_env("meta.env")
    token = env.get("META_SYSTEM_USER_TOKEN")
    if not token:
        return Reading("meta", note="Meta Marketing API needs a system-user token with ads_read; on the Badral list")
    fields = "campaign_id,campaign_name,spend,actions,cost_per_action_type"
    data = http_json("https://graph.facebook.com/v26.0/%s/insights?level=campaign&time_range=%s&fields=%s" % (
        env["META_AD_ACCOUNT_ID"], urllib.parse.quote(json.dumps({"since": day.isoformat(), "until": day.isoformat()})), fields),
        {"Authorization": "Bearer " + token})
    spend = sum(float(r.get("spend", 0)) for r in data.get("data", []))
    installs = sum(int(a["value"]) for r in data.get("data", []) for a in r.get("actions", []) if a["action_type"] == "mobile_app_install")
    return Reading("meta", {"spend": spend, "installs": installs, "campaigns": len(data.get("data", []))},
                   "Meta Marketing API", "%s (account time zone)" % day)


def src_site():
    bad = []
    for page in SITE_PAGES:
        try:
            # The site's edge refuses Python's default user agent (HTTP 403); browsers and crawlers get 200.
            req = urllib.request.Request(SITE + page, headers={"User-Agent": "Mozilla/5.0 (endless-mahjong routine)"})
            with urllib.request.urlopen(req, timeout=30) as r:
                if r.status != 200:
                    bad.append(page or "/")
                if page == "app-ads.txt":
                    pub = read_env("admob.env").get("ADMOB_PUBLISHER_ID", "")
                    if pub and pub not in r.read().decode():
                        bad.append("app-ads.txt lacks the AdMob line")
        except Exception:
            bad.append(page or "/")
    return Reading("site", {"failing": bad}, "site check", stamp())


# ---------- files ----------

def replace_section(text, key, body):
    """Puts [body] between this routine's markers, replacing an earlier run of the same day."""
    start, end = "<!-- routine:%s:start -->" % key, "<!-- routine:%s:end -->" % key
    block = "%s\n%s\n%s" % (start, body.rstrip(), end)
    if start in text and end in text:
        return text[:text.index(start)] + block + text[text.index(end) + len(end):]
    return text.rstrip() + "\n\n" + block + "\n"


LEDGER_HEAD = """# Ledger (phase-2 brief rule 2.7)

One row per UTC day, written by `tools/routine.py daily`. Money in USD. Every figure carries its source and age in
the last column; "n/a" means the source could not be read that day (see the day's report for why).
Payouts: AdMob around the 21st of the next month ($100 minimum), Google Play on the 15th, Apple within 45 days
after its fiscal month (D15, D25).

| Day (UTC) | Ad revenue AdMob | Premium App Store | Premium Play | Spend Meta | Spend Apple Ads | Badral in | Payouts in | Position | Sources |
|---|---|---|---|---|---|---|---|---|---|
"""


def upsert_ledger_row(text, day, cells):
    """Adds or replaces the row for [day], keeping rows in date order."""
    if not text.strip():
        text = LEDGER_HEAD
    lines = text.rstrip("\n").split("\n")
    row = "| %s | %s |" % (day.isoformat(), " | ".join(cells))
    keep = [l for l in lines if not l.startswith("| %s |" % day.isoformat())]
    rows = [l for l in keep if re.match(r"\| \d{4}-\d{2}-\d{2} \|", l)]
    head = [l for l in keep if l not in rows]
    rows.append(row)
    rows.sort()
    return "\n".join(head + rows) + "\n"


def ledger_days(text):
    return sorted(datetime.date.fromisoformat(m) for m in re.findall(r"^\| (\d{4}-\d{2}-\d{2}) \|", text, re.M))


def missing_days(text, yesterday, limit=7):
    """Days without a ledger row, from the last row (or yesterday) up to yesterday; at most [limit]."""
    days = ledger_days(text)
    start = days[-1] + datetime.timedelta(days=1) if days else yesterday
    out = []
    d = max(start, yesterday - datetime.timedelta(days=limit - 1))
    while d <= yesterday:
        out.append(d)
        d += datetime.timedelta(days=1)
    return out


def money(v):
    return "$%.2f" % v


# ---------- daily ----------

def daily(today, args):
    yesterday = today - datetime.timedelta(days=1)
    state = load_json(STATE, {})
    readings = {
        "app_store": guarded("app_store", "App Store Connect API", src_app_store),
        "itunes": guarded("itunes", "iTunes lookup", src_itunes),
        "play_track": guarded("play_track", "Android Publisher API", src_play_track),
        "play_reviews": guarded("play_reviews", "Android Publisher reviews", src_play_reviews),
        "play_public": guarded("play_public", "Play public page", src_play_public),
        "play_vitals": guarded("play_vitals", "Play Developer Reporting", lambda: src_play_vitals(yesterday - datetime.timedelta(days=1))),
        "crashlytics": guarded("crashlytics", "Crashlytics API", lambda: src_crashlytics(yesterday)),
        "ga4": guarded("ga4", "GA4 Data API", lambda: src_ga4(yesterday)),
        "admob": guarded("admob", "AdMob Reporting API", lambda: src_admob(yesterday)),
        "meta": guarded("meta", "Meta Marketing API", lambda: src_meta(yesterday)),
        "site": guarded("site", "site check", src_site),
    }
    config = ua_rules.load_config()
    ledger_text = open(LEDGER).read() if os.path.exists(LEDGER) else ""
    spent_month = _spent_month(ledger_text, yesterday)
    allowed = ua_rules.allowed_today(config, today, spent_month)
    channels = {c: ("dry run" if ua_rules.channel_dry_run(config, c, today) else "live") for c in config["channels"]}
    events = ["http_%s:%s" % ("403", r.note.split(" HTTP")[0]) for r in readings.values() if r.refused]
    alarms = ua_rules.alarms(spent_yesterday=_meta_spend(readings), planned_yesterday=0, events=events)

    # Ledger rows: yesterday and any day a missed run left empty.
    for day in missing_days(ledger_text, yesterday) or [yesterday]:
        cells = ledger_cells(readings if day == yesterday else {}, day, config, ledger_text)
        ledger_text = upsert_ledger_row(ledger_text, day, cells)
    write(LEDGER, ledger_text)

    report = render_daily(today, yesterday, readings, state, allowed, channels, alarms, spent_month, config)
    path = os.path.join(REPORTS, "%s.md" % today.isoformat())
    existing = open(path).read() if os.path.exists(path) else "# Report — %s\n" % today.strftime("%A %d %B")
    write(path, replace_section(existing, "daily", report))
    state.update({"app_store_state": (readings["app_store"].value or {}).get("state", state.get("app_store_state")),
                  "play_status": (readings["play_track"].value or {}).get("status", state.get("play_status")),
                  "seen_reviews": sorted(set(state.get("seen_reviews", [])) | set(_review_ids(readings))),
                  "last_daily": today.isoformat()})
    write(STATE, json.dumps(state, indent=1, sort_keys=True) + "\n")
    print(report)
    finish(args, [path, LEDGER, STATE], "Daily routine (dry run): %s" % today.isoformat(), report, "daily")


def _spent_month(ledger_text, day):
    total = 0.0
    for line in ledger_text.splitlines():
        m = re.match(r"\| (\d{4})-(\d{2})-\d{2} \|", line)
        if m and (int(m.group(1)), int(m.group(2))) == (day.year, day.month):
            cells = [c.strip() for c in line.strip("|").split("|")]
            for c in cells[4:6]:
                if c.startswith("$"):
                    total += float(c[1:])
    return total


def _meta_spend(readings):
    v = readings["meta"].value
    return v["spend"] if v else 0.0


def _review_ids(readings):
    ids = [r["id"] for r in (readings["app_store"].value or {}).get("reviews", [])]
    ids += [r["id"] for r in (readings["play_reviews"].value or [])]
    return ids


def ledger_cells(readings, day, config, ledger_text):
    admob = readings.get("admob")
    meta = readings.get("meta")
    ad = money(sum(f["usd"] for f in admob.value.values())) if admob and admob.value is not None else "n/a"
    spend_meta = money(meta.value["spend"]) if meta and meta.value is not None else (
        "$0.00" if ua_rules.channel_dry_run(config, "meta", day) and not config["channels"]["meta"]["live_since"] else "n/a")
    spend_apple = "$0.00" if not config["channels"]["apple_ads"]["live_since"] else "n/a"
    sources = []
    sources.append("AdMob API %s" % day if ad != "n/a" else "AdMob n/a")
    sources.append("Meta API %s" % day if meta and meta.value is not None else "Meta: no campaign live (ua-config)")
    sources.append("Premium: n/a until sales-report access")
    position = "n/a"
    return [ad, "n/a", "n/a", spend_meta, spend_apple, "$0.00", "$0.00", position, "; ".join(sources)]


def render_daily(today, day, r, state, allowed, channels, alarms, spent_month, config):
    a, it, pt, pr, pp = r["app_store"], r["itunes"], r["play_track"], r["play_reviews"], r["play_public"]
    ios = "App Store n/a (%s)" % a.note if a.value is None else "App Store %s %s, %s (ASC, %s)" % (
        a.value["version"], a.value["state"], "released" if (it.value or {}).get("released") else "not in the iTunes lookup", a.age)
    play = pp.text(lambda v: "Play %s downloads" % v["downloads"])
    retention = r["ga4"].text(lambda v: ", ".join("%s %.0f%% of %d" % (k, x[0] * 100, x[1]) for k, x in sorted(v.items())) or "no cohort yet")
    ads = r["admob"].text(lambda v: ", ".join("%s $%.2f eCPM %s" % (k, x["usd"], x["ecpm"]) for k, x in v.items()) or "$0.00")
    spend = r["meta"].text(lambda v: "Meta $%.2f, %d installs" % (v["spend"], v["installs"]))
    if r["meta"].value is None and not config["channels"]["meta"]["live_since"]:
        spend = "Meta $0 (no campaign live; docs/ua-config.json), Apple Ads $0 (not live)"
    cap = ua_rules.month_cap(config, today)
    crash = r["crashlytics"].text(lambda v: "crash-free users %s%%" % v["crash_free_users"])
    vitals = r["play_vitals"].text(lambda v: "Play crash rate %s" % v.get("crashRate"))
    site = r["site"].text(lambda v: "site OK" if not v["failing"] else "site FAILING: " + ", ".join(v["failing"]))
    seen = set(state.get("seen_reviews", []))
    new_reviews = [x for x in _review_ids(r) if x not in seen]
    changed = []
    if a.value and state.get("app_store_state") and a.value["state"] != state["app_store_state"]:
        changed.append("App Store %s → %s" % (state["app_store_state"], a.value["state"]))
    if pt.value and state.get("play_status") and pt.value["status"] != state["play_status"]:
        changed.append("Play %s → %s" % (state["play_status"], pt.value["status"]))
    needs = [x.note for x in r.values() if x.value is None and x.note]
    lines = [
        "## Daily routine, %s (dry run; covers %s UTC; read %s)" % (today.isoformat(), day.isoformat(), stamp()),
        "",
        "1. **Installs:** %s; %s." % (play, ios),
        "2. **DAU, D1/D3/D7:** %s." % retention,
        "3. **Ad revenue, eCPM:** %s." % ads,
        "4. **Premium sales:** n/a (App Store sales reports need the vendor number; Play needs the reports bucket).",
        "5. **Spend:** %s. Cap %s: $%.0f, spent $%.2f (ledger), allowed today $%.2f." % (spend, today.strftime("%Y-%m"), cap, spent_month, allowed),
        "6. **Health:** %s; %s; %s." % (crash, vitals, site),
        "7. **Stores:** Play %s; %d new review(s)%s." % (pt.text(lambda v: "%s %s" % (v["release"], v["status"])),
                                                         len(new_reviews), " — reply drafts in the weekly run" if new_reviews else ""),
        "8. **Rules (tools/ua_rules.py):** channels %s; no live campaign, so no budget decision." % ", ".join("%s %s" % kv for kv in channels.items()),
        "9. **Changed:** %s." % ("; ".join(changed) if changed else "nothing since the last run"),
        "10. **Alarms:** %s." % ("; ".join(alarms) if alarms else "none"),
        "",
        "**Needs Badral (from this run):**",
    ] + ["- %s" % n for n in needs] + ([] if needs else ["- nothing new"])
    return "\n".join(lines)


# ---------- weekly and monthly ----------

def weekly(today, args):
    config = ua_rules.load_config()
    ledger_text = open(LEDGER).read() if os.path.exists(LEDGER) else ""
    week = [today - datetime.timedelta(days=d) for d in range(7, 0, -1)]
    rows = [l for l in ledger_text.splitlines() if any(l.startswith("| %s |" % d.isoformat()) for d in week)]
    base = os.path.join(ROOT, "docs", "ua", "creatives")
    creatives = sorted(f for d, _, fs in os.walk(base) if "retired" not in d for f in fs if f.endswith(".mp4"))
    records = os.path.join(ROOT, "docs", "creatives")
    recorded = sorted(f[:-3] for f in os.listdir(records) if f.endswith(".md")) if os.path.isdir(records) else []
    iso = today.isocalendar()
    lines = [
        "## Weekly routine, %d-W%02d (dry run; read %s)" % (iso[0], iso[1], stamp()),
        "",
        "1. **Target CPI:** placeholders Android $%.2f, iOS $%.2f (rule 2.1; no 7-day paid cohort yet)." % (
            config["target_cpi_usd"]["android"], config["target_cpi_usd"]["ios"]),
        "2. **M:** %.1f (rule 2.3; recalibrated from the first Monday with three cohorts of 200+ installs at D30)." % config["m_multiplier"],
        "3. **Creatives:** %d videos in docs/ua/creatives; %d with a capture record in docs/creatives (rule 2.10). "
        "No impressions yet, so nothing to retire (rule 2.6)." % (len(creatives), len(recorded)),
        "4. **Reviews:** drafts for new reviews go to Badral's list for a yes; none are posted by the routine.",
        "5. **Experiment proposal:** `ads.min_gap_seconds` 90 vs 120, judged on 7-day revenue per install and D1 "
        "(D25 item 5); not started without a decision in docs/decisions.md.",
        "6. **Weekly P&L:** %d ledger day(s) this week; money in and out as in the ledger (n/a where sources lag)." % len(rows),
    ]
    report = "\n".join(lines)
    path = os.path.join(REPORTS, "%s.md" % today.isoformat())
    existing = open(path).read() if os.path.exists(path) else "# Report — %s\n" % today.strftime("%A %d %B")
    write(path, replace_section(existing, "weekly", report))
    print(report)
    finish(args, [path], "Weekly routine (dry run): %d-W%02d" % (iso[0], iso[1]), report, "weekly")


def monthly(today, args):
    config = ua_rules.load_config()
    nxt = (today.replace(day=28) + datetime.timedelta(days=4)).replace(day=1)
    cap = config["monthly_cap_usd"].get(nxt.strftime("%Y-%m"))
    lines = [
        "## Monthly routine, %s (dry run; read %s)" % (today.strftime("%Y-%m"), stamp()),
        "",
        "1. **Reconcile:** payouts received this month vs the ledger: n/a until AdMob, Play and Apple payment reports are readable.",
        "2. **Next month's budget (%s):** %s." % (nxt.strftime("%B"), "cap $%s in docs/ua-config.json" % cap if cap is not None
                                                 else "not set; Badral decides from real numbers (D25: December on 1 December)"),
        "3. **Store screenshots:** refresh for the season if a theme changed (winter theme for December).",
        "4. **eCPM seasonality:** Q4 peaks; January runs 30-40% below December (rule 2.12).",
    ]
    report = "\n".join(lines)
    path = os.path.join(REPORTS, "%s.md" % today.isoformat())
    existing = open(path).read() if os.path.exists(path) else "# Report — %s\n" % today.strftime("%A %d %B")
    write(path, replace_section(existing, "monthly", report))
    print(report)
    finish(args, [path], "Monthly routine (dry run): %s" % today.strftime("%Y-%m"), report, "monthly")


# ---------- plumbing ----------

def load_json(path, default):
    try:
        with open(path) as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return default


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(text)


def git(*cmd):
    return subprocess.run(["git", "-C", ROOT] + list(cmd), capture_output=True, text=True)


def finish(args, paths, message, report, kind):
    if args.no_commit:
        return
    rel = [os.path.relpath(p, ROOT) for p in paths if os.path.exists(p)]
    git("add", "--", *rel)
    if git("diff", "--cached", "--quiet", "--", *rel).returncode != 0:
        git("commit", "-q", "-m", message, "--", *rel)
    if args.publish:
        push = git("push", "-q", "origin", "HEAD")
        if push.returncode != 0:
            print("push failed: %s" % push.stderr.strip()[:200])
        clickup_report(kind, report)


def clickup_report(kind, report):
    """One standing task per routine in the UA list, updated each run (never a second task)."""
    name = {"daily": "Daily UA and health (routine)", "weekly": "Weekly creatives and P&L (routine)",
            "monthly": "Monthly reconcile and plan (routine)"}[kind]
    tasks = json.loads(subprocess.run(["clickup", "/list/%s/task?include_closed=true" % CLICKUP_UA_LIST],
                                      capture_output=True, text=True).stdout or "{}").get("tasks", [])
    match = [t for t in tasks if t["name"] == name]
    body = json.dumps({"name": name, "markdown_description": report})
    if match:
        subprocess.run(["clickup", "/task/%s" % match[0]["id"], "-X", "PUT", "-d", body], capture_output=True)
    else:
        subprocess.run(["clickup", "/list/%s/task" % CLICKUP_UA_LIST, "-X", "POST", "-d", body], capture_output=True)


def main(argv):
    p = argparse.ArgumentParser(description="Endless Mahjong routines")
    p.add_argument("kind", choices=("daily", "weekly", "monthly"))
    p.add_argument("--date", help="run as if today were this UB date (YYYY-MM-DD)")
    p.add_argument("--no-commit", action="store_true")
    p.add_argument("--publish", action="store_true", help="push and update ClickUp (only once Badral has said yes)")
    args = p.parse_args(argv[1:])
    ub_today = (now_utc() + datetime.timedelta(hours=8)).date()
    today = datetime.date.fromisoformat(args.date) if args.date else ub_today
    pull = git("pull", "-q", "--ff-only")
    if pull.returncode != 0:
        print("git pull failed (continuing on the local copy): %s" % pull.stderr.strip()[:200])
    {"daily": daily, "weekly": weekly, "monthly": monthly}[args.kind](today, args)


if __name__ == "__main__":
    main(sys.argv)
