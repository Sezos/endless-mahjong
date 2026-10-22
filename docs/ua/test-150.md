# The $150 test (D21, phase-2 brief 3G): prepared, not started

Written 22 Oct 2026. Nothing here spends money. The test starts only after every gate below is met **and**
Badral says yes in chat (brief section 7). `docs/ua-config.json` holds the plan with no start date, so
`tools/ua_rules.py` allows $0 until then.

## What it is
| | |
|---|---|
| Channel | Meta only, Android, United States, English |
| Money | **$150 total**: 3 creatives × about $50, inside November's $250 hard cap (D21) |
| Length | at least 5 days. Planned for 7 (5-11 Nov), stopped at $150 by `tools/ua_rules.py` |
| Creatives | em01 "Big, clear tiles.", em02 "Mahjong at a calm pace.", em03 "A new board every morning." Records are in `docs/creatives/`; the drafts are in `docs/ua/creatives/drafts-2026-10-22/`. All three are recaptured from the shipped 1.0.1 build before launch (rule 2.10) |
| Ad text | `docs/ua/ad-copy.json`, checked against rule 2.9 by `tools/test_store_text.py` |
| Optimisation | App installs. The test is judged on CPI and D1, and $150 is too little for an app-event optimisation to leave learning. `level_5_won` is still sent (D15, D28) for later campaigns |

## Two structures side by side (rule 2.8)
| | A: Advantage+ app campaign | B: manual app-promotion campaign |
|---|---|---|
| Targeting | US, English. Advantage+ has no age or gender control | US, English, **age 50-65+ as a hard limit**. No Special Ad Category |
| Placements | Advantage+ placements | Advantage+ placements |
| Ads | the three creatives in the one ad set | three ad sets, one creative each, $4.00 a day each |
| Daily budget | $12.00 (campaign) | $12.00 (sum of ad sets) |

The budget arithmetic:
- The plan allows $30 a day.
- Each campaign's platform budget is $12, which is $15 worst case after Meta's 25% over-delivery. That is 40% of the plan's day ($12 of $30), exactly the rule-2.6 limit.
- The rule-2.6 minimum per campaign is 10 × $0.60 = $6.00, and both are above it.
- Nominal spend is $24 a day, which reaches $150 in about 6.3 days.

After $150 on a campaign: if fewer than half of its installs are 55+ in the age breakdown, change the creative, not the targeting (rule 2.8).

## Rules while it runs (tools/ua_rules.py)
- **Kill:** pause a campaign when its CPI is over 3 × $0.60 = $1.80 after $60 and 3 days, whichever comes later (rule 2.6, Android).
- **Never scale during the test:** cohorts under 7 days old get kill rules only (rule 2.4).
- **Creatives:** judged on Android. Retire one under half the best creative's install rate after 1,000 impressions and 30 installs.
- **Daily routine:** reads spend, installs and CPI per ad from Meta and Singular, and writes the ledger. It raises a Badral task on:
  - spend above 1.3× plan;
  - a payment failure;
  - a disapproval;
  - a verification request;
  - any 401/403 from a source.
- **Dry run:** a channel's first 7 days are dry run, so the routine logs what it would change and you make any change by hand. The whole test sits inside that window.

## Gates before the yes (each must be true)
1. **Measurement (3C):** the Singular account exists (ClickUp 12), the build carries its key, and the end-to-end test is logged:
   - an Android install attributed through the referrer;
   - Meta Test Events showing install and ad-revenue events;
   - impression-level revenue in Singular.
   Singular must show CPI per creative the same day.
2. **Ad safety (3D):** 1.0.1 is live on Google Play (submission needs Badral's yes); the category blocks are set (ClickUp 29).
3. **A D1 reading:** the Android cohort from the free installs (D25 item 2, ClickUp 17) shows day-1 retention in GA4 (needs ClickUp 26).
4. **Meta:** the card is added and the $250 account spending limit is set (ClickUp 22); the read-only token is in place (ClickUp 27).
5. **Creatives:** all three are recaptured from the shipped 1.0.1 build, with records updated (rule 2.10).
6. **A decision on rule 2.6's 70% channel cap.** It cannot hold during this test: D21 and 3G make Meta the only channel. Proposed: waive it for test-150 only, written in `docs/decisions.md`.

## Starting it (only after the yes)
1. Set `start` and `end` of `test-150` in `docs/ua-config.json` and commit.
2. Create campaigns A and B as above in Meta Ads Manager (ad account act_27751693987840458, app "Endless Mahjong: Big Tiles", Play store link), **paused**, with the creatives and text from `docs/ua/ad-copy.json`.
3. Badral checks them in Ads Manager and switches them on.

## Judging (after 7 days)
- **$100 follow-up on the best creative (D21):** only if CPI ≤ $0.60 **and** D1 ≥ 35%. Another yes in chat is still needed.
- **Anything beyond $250 (D25):** the November cohort must show day-30 revenue per install ≥ 40% of CPI, read from AdMob and the store reports. The December budget is decided on 1 December.
- **If a gate fails:** the money stays in Badral's pocket, and the fix goes into the creatives or the first minutes of play.
