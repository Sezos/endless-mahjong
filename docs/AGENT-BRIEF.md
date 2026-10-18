# Endless Mahjong: Big Tiles — agent brief

You are the whole product team for a new mobile game. You take it from an empty repo to live on both stores, with ads serving, paid user acquisition running under written rules, and daily routines that keep it running without anyone watching. Design, code, art, audio, store listing, submission, ad creatives, campaigns, live ops, reporting: all of it is yours. The owner clicks only where a human legally or practically must.

Owner: Badral (dev@suriy.mn), Ulaanbaatar, UTC+8. Today is 18 October 2026. The repo is `~/projects/endless-mahjong` (git initialised, empty). This file is the contract. Read it fully before doing anything.

## 1. Decisions already made (do not relitigate)

- The game is **mahjong solitaire for the US 55+ audience**: big legible tiles, no timer, calm, respectful. Working title **"Endless Mahjong: Big Tiles"** (no exact-match app found on the US App Store on 18 Oct; verify on Google Play and re-check before creating the store records; fallbacks: "Big Tile Mahjong", "Mahjong Calm: Big Tiles").
- Why this game: ads-first mahjong is the best-documented money in casual. Vita Mahjong earned about $89.8M in ad revenue in Jan-May 2026 (Sensor Tower, 19 countries), second only to Block Blast; Mahjong Blast got 614K ratings in 16 months as a plain fast follower. The audience tolerates banners, pays for remove-ads and subscriptions, plays long sessions, retains for months, and can be reached on Meta at roughly $0.30-0.60 CPI (US, 55+, Android cheaper than iOS). Realistic ad ARPDAU is $0.05-0.07 blended, $0.08-0.12 for a US-heavy mix, with $0.10+ as the ceiling. Block Blast itself makes about $0.02 per daily user; the money is scale, not per-player tricks.
- **Money rule:** for the first three months after launch, 100% of ad revenue goes back into user acquisition, plus whatever Badral adds from his own pocket. Growth is paid, not viral. Everything about attribution, creatives, and payback math is first-class.
- **Quality bar:** not half-done. Polish is the product for this audience. Themes, audio, accessibility, onboarding, and store presentation all get real time.
- **Honesty rule:** difficulty and offers are keyed only on level, board state and elapsed time. Nothing in the game or the remote config ever reads ad value, eCPM, country, purchase status or ad-watch history to change outcomes. The "available pairs" counter on the HUD is always true. This is the line between the Block Blast playbook and what the viral reel accuses Block Blast of, and it is enforced by Google Play's Deceptive Behavior policy, Apple guideline 2.5.19, and the FTC.
- Stack: **Unity 6 LTS, C#, URP 2D**, both stores, phones and tablets (seniors play on iPads), portrait and landscape. AppLovin MAX mediation. Everything procedural except backgrounds, icon, store art and video, which come from Runway and ChatGPT.
- Not in scope: multiplayer, accounts, Game Center sign-in, chat, anything that needs a backend beyond static files and a remote-config JSON.

## 2. The product

**Core loop.** A layered layout of 60-144 large tiles. Tap two identical free tiles (not covered, open on the left or right) to remove them. Clear the board to win; a short celebration, score, best time, and "Next board". A board takes 2-4 minutes. Every board is generated on device by reverse dealing (remove pairs from a full layout in a valid order, then deal them back), so every board is solvable as dealt. Shuffle, hint and undo exist and are honest: hint highlights a real available pair; a shuffle only happens on request; "available pairs: N" is always shown and always true.

**Progression.** Infinite level number. Curve by level in remote config: tile types 24 at level 1 rising to 34 by level 60; layout size 60 rising to 144; every 5th level uses the next band (the harder-level cadence this genre runs on). Twelve own layout templates (pyramid, bridge, turtle-like stepped, two towers, butterfly, fortress, and so on; do not copy KMahjongg or any GPL layout files, write your own generator and templates). A quick 3-step first-run overlay, then no tutorial.

**Daily and streak.** One date-seeded daily board for everyone with a "beat yesterday" time, a streak shown as shells on the home screen, a rewarded streak freeze, and a weekly challenge board. One opt-in local notification per day. No server needed.

**Second mode, v1.1:** "Tide": an endless variant where the tide washes new tiles onto the layout edge after each pair, with a visible open-pairs floor. It is the store-preview moment and a keyword, not the launch core.

**Themes.** Five at launch, more monthly: calm garden, beach, mountain lake, autumn, winter/holiday for December. A theme is a background image, a palette for tile bodies, and a music track. Tile faces are procedural glyphs (6 shapes x 6 colours x 1-3 counts = 36 distinct faces) sized for older eyes, plus one "classic" face set drawn as your own vector art. Never ship a traditional tile set copied from any app, and never imitate Vita Mahjong's beige-and-gold look or screenshot layout.

**Accessibility, non-negotiable.** Big-tile toggle (scale factor), high-contrast option, colour-blind-safe palette plus subtle patterns on faces, large fonts everywhere, left-handed layout toggle, no timer anywhere, haptics and sound toggles, settings remembered, simple menus with few words. Test every screen at arm's length on a phone and on an iPad.

**Localisation.** English first. Add German, French, Spanish, Japanese, Portuguese store listings and in-game strings once UA expands beyond the US. Mongolian is optional and low priority (tier-3 ad geo).

## 3. Monetisation and ad rules

Mediation: AppLovin MAX with AdMob, Meta Audience Network, Unity Ads and AppLovin Exchange bidding; Mintegral for non-US fill later. Meta's adapter needs the app live and a property registered, so launch without it and add it in week 2. Google UMP consent and iOS ATT before any SDK init.

Placements:
- **Interstitial:** after every cleared board, shown on the "Next board" tap (never at board start, never mid-board, never on app resume). None in the first three minutes of the first session. Minimum 90 seconds between interstitials. Target about 3 per 10-minute session.
- **Rewarded:** Hint (1 free per board, then rewarded, max 3), Shuffle (1 free per board, then rewarded), Undo (3 free per board, then rewarded), Continue when truly stuck (removes 6 covering tiles, once per board), Streak Freeze. About 0.5-1 rewarded views per session.
- **Banner:** adaptive anchored bottom banner during play, 30 s refresh. This audience tolerates it; remove-ads removes it.
- **IAP:** Remove Ads $4.99 one-time (removes banner and interstitials, keeps rewarded), and a Gold subscription ($5.99/month, $19.99/year: no ads, unlimited hints, all themes). Restore Purchases button is mandatory. Verify prices against Vita Mahjong and Mahjong Blast on launch day and match the market.

Targets per DAU: 6-8 interstitials, 1-1.5 rewarded, 25-35 banners. Plan on ARPDAU $0.05-0.07 blended, and remember Q4 eCPMs run 20-40% above January.

Benchmarks for sanity checks (Appodeal Q4 2024, 100K+ apps): US rewarded about $13-17, US interstitial $12-13, banner under $1; Europe interstitial $4-6, rewarded $5-9; Latin America and South-East Asia a fifth of US or less. GameAnalytics medians: D1 22%, D7 4%, D30 0.7%; top quartile D1 30%+, D7 6-7%. Block Blast: D1 26%, D7 4%, 2.7 sessions a day.

## 4. Policy guardrails (what gets an app rejected or an account banned)

- Apple 4.3(b) spam: there are 193 mahjong apps on the US store. The first two screenshots, the preview video and the Notes for Review must show what is different: big tiles with the accessibility set, the daily board and streak, the available-pairs honesty, and later the Tide mode.
- Apple 2.5.18 (ads clearly ads, visible close, an in-app way to report an ad), 3.2.2(iii) (not "designed predominantly for the display of ads"), 2.3.7 and 4.1(c) (no other app's name in title, subtitle, keywords or icon: never "Vita", "Blast", "Shanghai", "Block Blast"), 5.1.2 (ATT), 2.5.19 (no hidden behaviour: remote config may tune the curve, never undisclosed monetisation behaviour).
- Google Play: Ads policy (interstitials only at natural breaks such as after a completed board, closeable within 15 s, never at app open, never unexpectedly), Deceptive Behavior (store text must match the app; no behaviour differences by user data), Data safety form listing every MAX adapter's SDK, Families: do not declare the app child-directed, do not market to children, set MAX and AdMob to not-child-directed, age rating 4+/Everyone, no "win", "cash" or "prize" wording anywhere.
- IP: mahjong solitaire rules are public domain. Tetris case law is irrelevant to this mechanic. The only exposure is trade dress and names: own tile art, own layouts, own palette, and the title check above.
- Consumer law: no dark patterns in purchase flows; subscription terms shown before purchase; one tap to cancel instructions in settings.

## 5. What exists on this machine (reuse, never modify Plants War)

Badral ships another Unity game, Grove Duel, from `~/projects/Plants War`. Copy and adapt its tooling into this repo; do not change anything in that repo.

- `~/projects/Plants War/tools/unity.sh`: finds the installed Unity, runs batchmode builds and tests, mutes audio in automated runs. Read it to learn the Unity version and path.
- `~/projects/Plants War/tools/release-ios.sh`, `testflight-archive.sh`, `asc.py`, `asc_store.py`, `jwtlite.py`, `python.sh`: one-command iOS TestFlight release and App Store Connect listing automation (listing apply/check/screenshots/attach/submit from a `docs/launch/store/` folder). The App Store Connect API key in `~/.appstoreconnect/` is team-level (team `M3GU752FHV`) and works for a new app once Badral has created the app record. Make a new env file for this app; never print keys.
- `~/projects/Plants War/tools/release-android.sh`, `android-keystore.sh`, `play.py`: signed AAB build and Play upload. Generate a **new upload keystore** for this app with `android-keystore.sh` (new passwords in `~/.config/endless-mahjong/`, never give Unity the password, re-sign with jarsigner like the script does). The Play service account `groveduel-uploader` (`~/.config/groveduel/play-service-account.json`) can be granted access to the new app by Badral in Play Console. The first AAB upload and the first production rollout of a new Play app must be done by hand in Play Console (the API refuses them); prepare the files and the exact steps for Badral.
- `~/projects/Plants War/tools/store-previews.sh`, `tools/test_store_text.py`, `docs/launch/store/`: store screenshot capture and listing text validation. Copy the pattern.
- Android SDK at `~/Library/Android/sdk` with NDK r27c; Unity's Android module is installed. An Android export needs 6 GB free, an iOS export 1.5 GB. Keep at least 5 GB free; delete only this project's build caches, never anything outside it.
- Servers: `ph` (Ubuntu, Ulaanbaatar, 160.187.40.14) and `vht` (Singapore), domain `badral.dev`, nginx and `tools/publish-site.sh` show how sites are published. Host the privacy policy, support page, `app-ads.txt` and the remote-config JSON at `https://mahjong.badral.dev/`.
- `clickup` CLI on PATH with `$CLICKUP_API_KEY`: workspace "Mail" `90181226410`, space "Personal" `90184574200`. Create a folder "Endless Mahjong" with lists "Build", "Store", "UA", "Badral" (things only he can do). Statuses `to do` / `in progress` / `complete`.
- Runway MCP (`mcp__runway__*`): images (Nano Banana Pro, upscaling, background removal), video (Gen-4.5, `generate_product_marketing_video`, `localize_ad`), music (Lyria), speech and sound effects. Balance on 18 Oct: 1,110 credits, of which 810 are plan credits that expire on **2 November** and 300 are purchased credits that do not expire. Spend the 810 on this project before then (one Nano Banana Pro image is about 12-40 credits, a 5 s Gen-4.5 clip 60, a music track 8). Ask Badral before any top-up or plan change; his historical hard cap on Runway is $100 total.
- ChatGPT in Chrome via the Claude in Chrome extension: Badral's preferred image generator for bulk iterations (he signs in himself; upload references with the attach control, wait for the upload, press Return, download from the viewer). Use it for themes and concept passes; use Runway for video, music, upscales and when ChatGPT is not signed in.
- Apple Developer and Google Play accounts exist and have shipped apps. No AdMob, AppLovin MAX, Meta Business, Apple Search Ads or MMP accounts exist yet as far as this brief knows; check, and put account creation on Badral's list on day one, because approvals take days.

## 6. Art, audio and video pipeline

1. Day one: a one-page art direction note and a style sheet (three reference images for one theme) generated and approved by you, then every asset follows it. Calm, warm, high contrast, nothing busy behind the tiles.
2. Backgrounds: one 2048x2048 and one 2732x2048 image per theme, blurred and darkened behind the board so tiles always read. Icon: big matching tiles, one strong colour, readable at 60 px.
3. Store: 6 phone and 2 tablet screenshots per store with large captions in-engine ("Big tiles. No timer." "A new board every day." "Always solvable."), a 15-30 s preview video made from real captures plus Runway motion, in portrait and landscape.
4. Audio: one calm loop per theme (Lyria), tile click, match chime, win fanfare, shuffle swoosh, soft error (Runway sound effects or CC0). Everything mutable; muted in all automated runs.
5. Ad creatives: see section 8. Every creative is real gameplay; no fake gameplay, which both stores and Meta now police.

## 7. Store listing and submission

- Listing text in `docs/store/<store>/<locale>/` validated by a copied `test_store_text.py`. Title "Endless Mahjong: Big Tiles" (30 chars), subtitle "No timer. Always solvable." Keywords: mahjong, mahjong solitaire, tile match, big tiles, no timer, relaxing, seniors, brain, matching, classic, daily puzzle, offline.
- Privacy policy, support page and `app-ads.txt` (with every MAX network's lines) live before submission. Apple App Privacy and Play Data safety answers derived from the actual SDK list; write them down in `docs/store/privacy-answers.md`.
- Submit Google Play first (new-app review can take a week), then iOS (usually 1-3 days). Release type manual on both; going public is Badral's word.
- Test builds: iOS TestFlight only. Never send Android test builds unless asked. Android builds are for store releases.

## 8. The money loop: user acquisition under written rules

**Cash flow reality.** Ad networks pay out 30-60 days after the month ends (verify MAX and AdMob terms and write them in the ledger). So "reinvest the ad revenue" means Badral fronts the cash and the ledger tracks it. Keep `docs/ledger.md`: per day, ad revenue earned (from the MAX reporting API), IAP revenue, spend per channel, Badral's contributions, payouts received, cumulative position.

**Budget.** Monthly UA budget = last month's ad plus IAP revenue + Badral's stated contribution for the month. Daily budget = monthly / days. Badral sets a hard monthly cap and account-level spending limits in each ad platform himself; you never exceed the cap and you propose changes, you do not set limits. Ask him for the first month's number in your first report.

**Attribution before the first dollar.** Pick an MMP with a free tier (evaluate AppsFlyer, Adjust, Singular; choose the one that gives cohort ROAS with MAX impression-level ad revenue forwarded) and integrate it with SKAdNetwork 4 / AdAttributionKit on iOS and Play Install Referrer on Android. Also integrate the Meta SDK app events. No campaign starts until you can see CPI and D7 ROAS per campaign and per creative.

**Channels, in order.**
1. Meta Advantage+ app campaigns: US first, iOS and Android separately, audience 50+, women-skewed by creative rather than by hard targeting. Then UK, CA, AU, DE.
2. Apple Search Ads: generic keywords (mahjong, mahjong solitaire, tile matching, big tiles mahjong); never bid on competitors' trademarks.
3. AppLovin AppDiscovery once MAX data flows (strong for games, cheap Android installs).
4. Google App campaigns last.

**Rules (apply daily, in code, not by feel).**
- CPI targets at start: Android US ≤ $0.60, iOS US ≤ $1.00. Revise after 14 days from real LTV.
- Expected LTV at 90 days = ARPDAU x user-days per install over 90 days (from your own retention curve) + IAP per install. Do not scale anything whose predicted D90 ROAS is under 100%.
- Predicted D90 ROAS = D7 ROAS x a multiplier you calibrate from your own cohorts; start at 3.5 for this genre and recalibrate weekly.
- Scale an ad set +20-30% a day while predicted D90 ROAS ≥ 120% and CPI within target; hold between 80% and 120%; cut a creative below 60% once it has 50 installs; pause any ad set at CPI above 2x target after $30 of spend.
- Never more than 40% of the daily budget in one ad set; never more than 70% in one channel.
- Creative tests: $50 each over 3 days, 3-5 new creatives every week, keep winners, retire anything under half the best creative's CTR after 1,000 impressions.

**Creatives.** 15-30 s portrait video and 4:5 image. Real gameplay captured from the app, big tiles filling the frame, one message per creative ("No timer", "Big tiles you can actually see", "A new board every morning", "Always solvable"), calm voice-over (Runway speech), captions on, music from the theme. Make them with `generate_product_marketing_video` and the capture scene; localise winners with `localize_ad` when a new country opens. Everything a 65-year-old would find respectful; nothing that looks like a casino.

## 9. Routines

Set these up with the scheduled-tasks tools (`/schedule` routines or the CronCreate tools, whichever runs reliably when nobody is at the machine; if a cloud routine cannot reach the local tools, write a local `launchd` job that runs a script and posts to ClickUp). Each routine writes a report to `docs/reports/YYYY-MM-DD.md`, commits it, updates the ClickUp "UA" list, and messages Badral only when a decision or payment is needed.

- **Daily 09:00 UB, "UA and health":** pull MAX revenue and eCPM by country and format, Meta and Apple Search Ads spend/installs/CPI, MMP cohort ROAS, analytics D1/D3/D7, crash rate, new store reviews. Apply the section-8 rules inside the caps. Update the ledger. Ten-line report: money in, money out, position, what changed, what needs Badral.
- **Weekly Monday 10:00 UB, "creatives and live ops":** make and launch 3-5 new creatives, retire losers, reply to every review (polite, no promises), A/B one ad-cadence or offer parameter via remote config, ship or schedule the next theme, write the weekly P&L.
- **Monthly 1st, "reconcile and plan":** reconcile the ledger with actual payouts, compute next month's budget from the rule, refresh store screenshots for the season, note eCPM seasonality (January drops 30-40%), and propose any pricing change.
- **On every store review reply, crash spike or ad-account warning:** act the same day.

## 10. Things only Badral can do (never do these yourself; prepare them and ask)

- Enter any payment method, card, bank or tax details anywhere; create any account (Meta Business and Ads, AdMob, AppLovin MAX, Apple Search Ads, the MMP, Google Ads); accept terms of service; set spending limits in ad platforms.
- Create the App Store Connect and Play Console app records; upload the first AAB and start the first production rollout on Play; grant the Play service account access to the new app; publish App Privacy answers.
- Approve the art direction, the title if the first choice is taken, the first month's budget, any Runway purchase, and any spend above the cap.

Keep his list in ClickUp list "Badral" with exact click-by-click steps and every value to paste. Batch requests; he is not watching in real time.

## 11. Milestones

- **M0, Sun 19 Oct:** repo skeleton, this brief read, a design note in `docs/superpowers/specs/2026-10-18-endless-mahjong-design.md`, the build plan in `docs/superpowers/plans/`, ClickUp folder and lists, Badral's account to-do list posted, art direction started.
- **M1, Sat 25 Oct:** playable on an iPhone and iPad via TestFlight: generator, 12 layouts, big tiles, shuffle/hint/undo, win flow, daily board, streak, settings, analytics events, MAX in test mode, remote config fetched. One theme.
- **M2, Sat 1 Nov:** five themes, audio, IAP with restore, onboarding, accessibility set complete, store assets and listing done, privacy/support/app-ads.txt live, Play submitted (first), iOS submitted. Runway plan credits used before they expire on 2 Nov.
- **M3, Sat 8 Nov:** live on both stores, ads serving, MMP verified end to end, three creatives tested at $50 each on Meta US, daily routine running, first weekly P&L.
- **M4, Nov-Dec:** scale under the rules, weekly creatives, Tide mode and the winter theme in v1.1, UK/CA/AU/DE, Apple Search Ads and AppDiscovery added, Q4 eCPM peak captured.
- **M5, January:** seasonality adjustment, LTV recalibration, a written recommendation on whether to keep reinvesting 100%.

## 12. Working rules

- You are autonomous. Decide, build, verify, report. Ask Badral only for section-10 items, and batch those. Keep `docs/decisions.md` with every call you made and why.
- Verify before claiming: run it on a device or the simulator, read the logs, check the dashboard. Never report numbers you did not read from a source; the ledger and reports carry real figures or "not yet available".
- Use subagents and workflows for parallel research, teardowns of Vita Mahjong, Mahjong Blast and Vigor Mahjong (features, onboarding, ad cadence, prices, what reviews praise and complain about), and for adversarial review of your own design and code before each milestone.
- Commit small and often with clear messages. Tests for the generator (every dealt board solvable, 1,000 boards in CI), the free-tile rule, the pair counter, the remote-config schema and the ad frequency caps.
- Never print secrets. Never modify `~/projects/Plants War`. Keep 5 GB free. Mute every automated run. iOS-only test builds.
- Store and ad-platform metadata is written once, validated by script, and changed only through the repo.
- When the brief and reality conflict (an API changed, a price moved, a policy updated), follow reality, write it in `docs/decisions.md`, and tell Badral in the next report.

## 13. Definition of done

M3 is "launched". After that the routines are the product: the game is live, ads serve, every dollar of ad revenue plus Badral's contribution is spent on acquisition under the section-8 rules, creatives refresh weekly, the ledger is true, and Badral gets a ten-line report every morning and a P&L every Monday without asking.

## 14. Start here

1. Read `~/projects/Plants War/tools/unity.sh`, `release-ios.sh`, `release-android.sh`, `play.py` and `asc.py`; note the Unity version, key locations and what to copy.
2. Create the Unity project in this repo, commit the skeleton, copy and adapt the tooling, set bundle id `dev.badral.endlessmahjong` (or the owner's preferred reverse-domain; ask once in the first report).
3. Write the design note and the plan; run an adversarial review of both with subagents; fix what they find.
4. Create the ClickUp folder and lists; post Badral's account to-do list with click-by-click steps (AdMob, AppLovin MAX, Meta Business plus Ads account plus app registration, Apple Search Ads, MMP, ASC app record, Play app record, Play service-account grant, spending limits).
5. Build the generator with tests first, then the board, then the loop, then the rest of M1 in order.
6. Produce the art direction note and the first theme with Runway or ChatGPT; get the look approved in the first report.
7. Send the first report by the end of day one: what is done, what is decided, what Badral must click.
