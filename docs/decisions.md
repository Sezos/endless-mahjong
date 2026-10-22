# Decisions

Every call made on this project and why, newest last. The brief (`docs/AGENT-BRIEF.md`) is the contract;
where a decision here departs from it, the entry says so and Badral is told in the next report.

## 2026-10-18

### D1. Engine: Flutter, not Unity (departs from brief section 1)
Badral asked "Unity or Flutter?" and chose Flutter after this recommendation:
- The game is mostly UI that changes only on taps: board, menus, settings, daily, streak, shop, onboarding.
  Flutter is built for that; Unity's UI layer is its weakest part.
- Accessibility for older players is built in: Flutter follows the system text size and works with
  VoiceOver and TalkBack. In Unity both are manual work.
- Procedural tile faces drawn as vectors stay sharp at every big-tile scale and on a 13-inch iPad.
- Smaller download, faster cold start, and redraws only on change (better battery in long sessions).
- Headless tests run in seconds and all code is plain text, which suits unattended work.
Costs accepted: Grove Duel's Unity-specific export and in-engine screenshot code does not carry over (the
App Store Connect, Play, TestFlight and keystore tools do). Meta has no official Flutter SDK (see D5).
Stack line now reads: **Flutter (stable 3.47.7, Dart 3.13), both stores, phones and tablets, portrait and
landscape. AppLovin MAX mediation.** Everything else in the brief stands.

### D2. AppLovin MAX on Flutter verified before switching
Checked 18 Oct (sources: pub.dev `applovin_max`, AppLovin docs, the plugin's `ad_classes.dart`):
- `applovin_max` 4.6.4, wrapping AppLovin SDK 13.6.3 on both platforms; source in the AppLovin GitHub org
  (pub.dev shows the uploader as unverified, which is how AppLovin publishes it).
- Banners, interstitials, rewarded, MRECs; `onAdRevenuePaidCallback` on every listener.
- `MaxAd` exposes `revenue`, `revenuePrecision`, `networkName`, `networkPlacement`, `placement`,
  `adUnitId`, `adFormat`, `creativeId`, `dspName`; `MaxConfiguration` exposes `countryCode`,
  `consentFlowUserGeography`, `appTrackingStatus`. Enough to forward impression-level revenue to the MMP.
- Built-in Terms and Privacy Policy flow with Google UMP and the ATT prompt
  (`setTermsAndPrivacyPolicyFlowEnabled`, `setPrivacyPolicyUrl`, `showCmpForExistingUser`).
- Adapters are added as Gradle dependencies and CocoaPods by hand (no integration manager).
The country code is used only for analytics and revenue attribution, never by gameplay (honesty rule).

### D3. Bundle id `dev.badral.endlessmahjong` on both stores
As the brief proposes. Grove Duel uses `mn.badral.groveduel`; asked once in the first report, and it must be
settled before the store records are created (it cannot change after). **Confirmed by Badral on 18 Oct; final.**

### D4. No over-the-air code push at launch
Badral asked about OTA and QuicUI.
- QuicUI Code Push (pub.dev `quicui` 2.x, `quicui_code_push_client`): marked discontinued, Android only,
  needs a patched Flutter SDK. Ruled out.
- QuicUI server-driven UI (github.com/Ikolvi/QuicUI, MIT): JSON-described screens on stock Flutter, iOS
  and Android. Not needed at launch: it cannot touch the board (custom drawing and gestures need Dart), its
  pub.dev package name is now the discontinued one, a second UI system doubles the accessibility work, and
  remote-editable shop or offers would weaken the honesty rule.
- Live changes go through the remote-config JSON and static files (seasonal banner, event card, theme of the
  month as images and music, never code). Revisit after M3: Shorebird if hotfix speed hurts; a fork of
  QuicUI's SDUI if the home screen needs frequent reshuffling.

### D5. Meta app events through the MMP unless research says otherwise
No official Meta Flutter SDK. Pending `docs/research/monetization-stack.md`.

### D6. Prices: Remove Ads $5.99, Gold $5.99/month and $19.99/year, no weekly plan (departs from brief's $4.99)
The brief says to match the market. Vita Mahjong sells remove-ads at $5.99 and subscriptions at
$2.99/week, $5.99/month, $19.99/year; Mahjong Blast at $1.99/week, $4.99/month, $19.99/year
(`docs/research/competitors.md`). No weekly plan: weekly subscriptions are the purchase this audience most
often regrets, and the brief bans dark patterns. Re-check on launch day.

### D7. Changes taken from the competitor teardown
- Paywall copy says plainly what Remove Ads does: "Removes banners and between-board ads. One-time
  purchase. Optional videos for extra hints stay." (Vita's buyers complain they still watch ads for boosters
  and cannot tell whether $5.99 is one-time.)
- Auto-finish exists but is **off by default** (a top complaint for Vita and Blast when forced).
- Seasonal themes are opt-in; the default look stays the high-legibility one.
- Separate toggles for music, sound effects and haptics.
- A rewarded ad that fails to load or to finish through no fault of the player still grants the reward.
- No leagues, demotion, fans, ice blocks or other gimmick mechanics.
- "No ads" or "ad-free" never appears in store text, since the free game shows ads.

### D8. Title: "Endless Mahjong: Big Tiles" stays first choice; fallbacks revised
The teardown found no conflict on either store (title search, not a trademark search). "Big Tile Mahjong" is
taken on Google Play (Ogden Lab, Aug 2026), so it is struck from the fallbacks. Fallbacks now:
"Mahjong Calm: Big Tiles" (crowded word, check again), then a new candidate chosen at store-record time.
Re-checked on both stores immediately before Badral creates the records.

### D9. Play upload keystore created
`tools/android-keystore.sh` made a new PKCS12 upload key in `~/.config/endless-mahjong/` (mode 600). Gradle
signs with the debug key; `tools/release-android.sh` strips that and re-signs with jarsigner, as Grove Duel
does. Badral should back up both files.

### D10. Play service account
Reuse `groveduel-uploader` (`~/.config/groveduel/play-service-account.json`) once Badral grants it access to
the new app in Play Console. `tools/play.py` reads it from there (override `EM_PLAY_CREDENTIALS`).

### D11. Adversarial reviews of the design and M1 plan (product/policy and engineering), fixes taken
Two independent reviewers read the brief, spec and plan. Every finding was accepted except where noted.
The spec and plan were rewritten the same day. Main changes:
- **Free-tile rule:** a tile is blocked by an overlapping tile on *any* higher layer, not only layer+1;
  layouts must fully support every upper tile (no overhangs). One shared predicate in `core/geometry.dart`
  is used by the board, the generator and the solver.
- **Shuffle can be impossible** (e.g. the last two tiles stacked). Shuffle is offered only when a re-deal of
  the occupied slots exists; otherwise the stuck sheet offers Continue and a free "Start this board again".
- **Continue** is a core function: remove up to 6 tiles top-down (never leaving a floating tile), then
  honestly re-deal the rest. Guarantees at least one open pair or a cleared board. Not undoable.
- **Generator:** both tiles of a pair come from the free set computed before either is removed; integer
  weights; sorted iteration; a restart cap with a deterministic fallback; golden hashes of dealt boards
  committed, so daily boards cannot drift between app versions. Daily and weekly sizes live in code.
- **Pair counter:** counts disjoint matches available now, Σ⌊k/2⌋ per face, labelled "Open pairs: N".
  (Three identical free tiles show 1, not 3, so the number never seems to jump.)
- **Faces:** the classic set (our own vector drawings of dots, bamboo, characters, winds and dragons, with a
  large corner index) becomes the default and moves into M1; the shape set is the "Simple shapes" option.
  The reviewer showed the shape set reads as a children's matching game (Play Families risk) and these
  players chose mahjong. Patterns inside shape marks are always on, so no two faces differ by colour alone.
  Badral approves the look in the first report.
- **Big tiles:** no pinch or pan. Phone portrait shows at most 7 tile-columns (49 pt tiles on an iPhone SE,
  about 52 pt on current phones). The tile-size setting shrinks the board instead (6 columns at 1.2, 5 at
  1.4), which lowers the tile count for that player; this is a disclosed, setting-keyed choice, not a
  hidden one. Landscape moves the buttons to a side rail; left-handed swaps the rail side.
- **Consent later:** the first board is played with no SDK running and no dialogs. Consent, ATT and every
  SDK start after the first board is won (interstitials are barred for the first 180 s anyway). Native
  auto-init of analytics and MMP is switched off; early events are buffered.
- **Rewarded ads always ask first:** once a helper's free uses are spent, the button shows a video mark and
  a tap opens "Watch a short video for a hint?" with Watch / No thanks. A failed or missing ad grants the
  reward after 5 s.
- **Banner** sits in its own container with a fixed gap and divider below the button bar.
- **Gold** = no ads plus unlimited hints (a hint never changes the board). Shuffles, undos and Continue keep
  the same caps for everyone, without the video. Applied in the app layer; core stays entitlement-free.
- **Offers** appear only in the Shop and Settings, never as pop-ups.
- **Text scale** clamped to 1.0-1.4 app-wide so the 17 pt floor holds and layouts fit; tested with the real
  font.
- **Stuck** always has a free exit ("Start this board again", same deal).
- **Interstitial floor** also by level: none before level 4. A daily or weekly win returns Home with no ad.
- **Streak** tolerates forward clock jumps and travel (keeps a UTC instant as well as the local day).
- **Remote config:** `/config/v1.json` never gains keys; new keys go in `/v2.json`. Adds an `experiments`
  block bucketed by a random install id (random, never by user value).
- New M1/M2 tasks: analytics wiring, weekly card, streak-freeze flow, reminder (inexact alarms only),
  haptics, Semantics labels on free tiles, last-5-impressions log for "report an ad", terms page, cloud save,
  Accessibility Nutrition Labels, review notes, banned-phrase checks on store text, ARB strings from M1.
- **Not taken:** the brief's interstitial target (about 3 per 10 minutes) stays; the level floor only
  protects the first few boards.

### D12. Google Play's 14-day closed test does not apply
The product reviewer flagged the 12-tester, 14-day rule for personal accounts created after Nov 2023.
Badral confirmed on 28 Sep 2026 (Grove Duel `docs/launch/STATUS.md`) that his Play account predates Nov 2023.
Play can go from internal testing to production directly.

### D13. Apple guideline citation corrected
The brief cites "2.5.19" for hidden behaviour; the guideline that bans hidden, dormant or undocumented
features is **2.3.1(a)**. Reviewer-facing text cites 2.3.1(a). (Told to Badral in the first report.)

### D14. Dates
M1 is "verified on the iOS simulator, on TestFlight once Badral has created the App Store Connect record, and
on his iPhone and iPad by his hand". Play is submitted by Thu 30 Oct, not 1 Nov. Backgrounds and music for
all five themes are generated this week so the 810 Runway plan credits are used before 2 Nov.

### D15. Measurement stack: Singular, Firebase Analytics, Firebase Crashlytics; Meta events via Singular
From `docs/research/monetization-stack.md` (18 Oct, every claim sourced):
- **MMP: Singular Free** (15,000 paid conversions; cohort ROAS, cost aggregation for Meta, Apple Ads and
  AppLovin, SKAN/AdAttributionKit, Reporting API). AppsFlyer Zero does not measure attribution; Adjust Base
  lasts 12 months and cannot add ad revenue. **Condition:** Singular confirms in writing that MAX ad-revenue
  attribution is on Free and whether the 15,000 is monthly; if not, compare Singular Growth ($0.05/conversion)
  with AppsFlyer Growth + ROI360 before integrating. Flutter: `singular_flutter_sdk`;
  ad revenue `Singular.adRevenue(SingularAdData('AppLovin', 'USD', ad.revenue))` (the vendor doc's sample does
  not compile against `applovin_max` 4.6.4).
- **Analytics: Firebase Analytics**; D1/D3/D7 from the GA4 Data API cohort report in the daily routine.
- **Crashes: Firebase Crashlytics**; crash-free rate from the BigQuery sandbox export with sessions.
- **Meta:** no Facebook SDK at launch; Singular forwards installs and mapped events. Optimise on a level-reached
  event. Add `facebook_app_events` only if iOS events are AEM-ineligible through the MMP.
- **Payouts for the ledger:** AppLovin NET 15, $100 minimum, for AppLovin demand only; other networks pay
  directly. AdMob finalises on the 3rd and pays around the 21st, $100 threshold.
- **MAX reporting:** `GET https://r.applovin.com/maxReport` with the Report Key; 45-day window, so the daily
  routine stores every day it reads.
- **Meta Audience Network** is bidding-only via MAX and needs the live app plus app-ads.txt verification;
  expect 1-2.5 weeks after launch (brief already plans week 2).

### D16. UI polish pass after Badral's review of the Level 2 screen (18 Oct)
Badral: the screen "doesn't justify spending $1,000". Agreed; seven fixes taken:
1. Blocked tiles get a soft veil ("Shade tiles that can't be played yet", on by default; off in the tutorial).
2. Real tile material, drawn in code: ivory face with a lit bevel and faint grain over an ivory slab and a theme-coloured back, gaps
   between tiles, a thicker layer step (11% of tile width), soft shadows.
3. Tile art fills most of the face; the corner index is smaller.
4. Lighter, warmer background (12% darkening instead of 32%); the board sits on a felt mat tinted with the theme colour.
5. Trimming removes mirror pairs, so boards stay left-right symmetric; Bridge redrawn as a hump-backed bridge (its open arches read
   as a hole). Golden hashes re-pinned once for Bridge, Garden Rows, Spiral Steps and Island; nothing had shipped.
6. Header: level as the heading, "Open pairs" as a chip, round Home and Settings buttons; raised pill buttons with a readable
   disabled state; the banner slot appears only while a real banner shows.
7. Motion: selected tile lifts, matched pairs float away, hints pulse, shuffles fade in; all off with Reduce Motion.
Follow-up after the first after-shot: tiles had shrunk to about 51 pt on a phone, so phone portrait now uses 6 tile columns at
standard size (5 and 4 at the larger sizes), about 59 pt tiles; the mat fills the board area and the layer step is 8% of width.
Runway made the felt and grain textures. Meshy was not used: no API access on this machine and Blender is not installed, and
the tiles are seen flat; it stays an option for 3D ad and store shots.

### D17. Design system and accessibility pass across every screen (18 Oct)
Badral asked for the installed design, accessibility and critique skills to be run over every screen. Two
independent reviews (design critique with the impeccable and design-critique skills; accessibility audit with the
accessibility-review skill and Apple HIG references) found 37 issues; all were taken except where noted.
- One design system (`lib/app/theme/design.dart`, art direction rule 6): paper/card/ink, four type steps, three
  button tiers, one card, one sheet template, two warm shadows; accent only for actions and tile edges.
- Green felt mat replaced by a linen tray (it read as a card table and echoed Vita's board).
- Tiles: warm-white faces; blocked tiles dimmer with faded art, free tiles lifted (no dark veil); corner index at
  least 17 pt; hint drawn as white-plus-deep-blue outline (3:1 on tile and tray).
- Home rebuilt: brand lockup with a tile mark, the next board as the hero, today's board with a Monday-to-Sunday
  streak row, weekly board, themes; two columns on iPad.
- Settings, Themes and How it works on paper with grouped cards, a round Back button, large pill choices, adaptive
  switches; theme cards show "In use" and "Opens at level N".
- Sheets: one template; win shows score/time and "best" only when it is a new best, with a Home option; stuck sheet
  cannot be dismissed by accident; video confirmation says how long and what it gives.
- Tutorial: "How to play" with step dots; a real pair glows and step 1 ends with the first match; Skip always.
- Accessibility: warm scrim with a top contrast band; system text up to 200% (game chrome capped at 130%);
  Increase Contrast honoured; blocked-tile note lasts 5 s and is announced; matches announced; board tiles in
  reading order with "hint" in labels; 60 pt round buttons; disabled Undo says "Nothing yet".
- Not taken: the slashed zero. Atkinson Hyperlegible draws 0 with a slash on purpose (to tell 0 from O); kept.
- Not taken yet: renaming "Open pairs" (brief's wording; the tutorial explains it).

### D18. Themes, tile sets and icons as the things we sell; Remove Ads becomes Premium (18 Oct, Badral)
Badral's idea, agreed the same evening. Cosmetics are the most honest thing to sell: they never touch the
board, hints or odds. Replaces the Remove Ads product in D6 at the same price.

| Tier | Gets |
|---|---|
| Free | Garden (default) and Beach themes; Classic tiles; every accessibility set (Simple shapes, high contrast, colour-blind patterns); Winter is free for everyone through December |
| Earned | Mountain lake after 7 daily boards (any days); the first new tile set after 10 weekly boards |
| **Premium**, one-time $5.99 (`endlessmahjong.premium`, non-consumable) | No banners or between-board ads; every theme and tile set in the Premium collection, including ones added later; alternate app icons (iOS only) |
| **Gold**, $5.99/month or $19.99/year (D6) | Everything in Premium, unlimited hints, and each new monthly theme on its release day |

Rules:
- **Legibility is never sold.** Classic, Simple shapes, high contrast and colour-blind patterns stay free.
  Every paid tile set passes the same tests as Classic (glyph contrast ≥ 3:1, corner index ≥ 17 pt).
- **Earned goals count total play, never consecutive days.** A missed day never locks anyone out.
  Earned items are not for sale, so they mean something; they unlock for everyone who plays, payers included.
- **New monthly themes are Gold-only for 90 days, then join the Premium collection.** One-time buyers keep
  getting value; Gold has a reason to exist that satisfies Apple 3.1.2 (ongoing value).
- **Offers stay in the Shop and Settings** (D7). A locked theme shows its real preview with a small lock and
  two choices: "Try it for one board" (optional video, asks first, grants after 5 s if the ad fails) or "See
  Premium". No pop-ups.
- **The honesty rule holds:** what is locked, the price and when the Shop is suggested depend on level only,
  never on ad value, country, spend or ad-watch history.
- **App icons on iOS only** (`setAlternateIconName`). Android's activity-alias switch can break home-screen
  shortcuts, so Android keeps one icon.
- **Copy:** "Premium: no banners or between-board ads, every theme and tile set, extra app icons. One-time
  purchase. Optional videos for extra hints stay." Restore Purchases sits beside it.
- Ads still carry most revenue (brief); this lifts purchase rates and gives long-term goals. Built in M2
  with the rest of the in-app purchase work.

### D19. AdMob mediation replaces AppLovin MAX (18 Oct, Badral)
AppLovin answered the publisher sign-up the same evening: "currently not accepting new publisher accounts", no
date. Nothing had been built on MAX yet (the app runs `FakeAdsService`), so the switch costs only the spec text.
- **Mediation:** Google AdMob through `google_mobile_ads` (9.1.0, Google-maintained), with Google's own Flutter
  bidding adapters (all updated Oct 2026): `gma_mediation_unity`, `gma_mediation_liftoffmonetize` at launch;
  `gma_mediation_meta` once Meta business verification passes; `gma_mediation_mintegral` and
  `gma_mediation_pangle` later; `gma_mediation_applovin` if AppLovin reopens.
- **Consent:** Google UMP (in the same plugin): GDPR message, US state regulations message and the IDFA explainer
  before ATT. Still only after the first board is won (D7).
- **Revenue per impression:** `onPaidEvent` on every ad (micros, currency, precision) feeds Singular and the
  ledger; daily totals from the AdMob API.
- **Rejected:** Unity LevelPlay (also open, official Flutter plugin 9.3.0) would add a fourth ad account and still
  need AdMob as a network inside it. Reconsider if AdMob's fill or prices disappoint after launch.
- Unchanged: every placement rule, cap and floor in D7 and `core/ad_policy.dart`; rewarded still grants after 5 s.
- D2 (MAX verification) stays as history.
- **Test ads by default (added 18 Oct):** every build requests Google's sample units unless made with
  `--dart-define=EM_ADS=live`, so TestFlight testers never click real ads. Only the App Store and Play
  production builds pass it. The 5 s "no ad, free reward" grace covers only the wait for the ad to appear.
- **Firebase project (added 18 Oct):** `endless-mahjong-68b29` ("endless-mahjong"), created by Badral under a
  second Google account (his main account hit its Cloud project quota) and shared with the main account as Owner.
  Apps registered: iOS `1:494682114906:ios:61881265d202381be24163` (App Store ID 6824193048), Android
  `1:494682114906:android:1da42587852c40bae24163`. SDK wiring (Analytics, Crashlytics, consent-gated) is M1 work.

### D20. Meta under Mind Collaboration LLC, already verified (18 Oct, Badral)
Badral chose his existing, Meta-verified business portfolio "Mind Collaboration LLC" (401211483030219) over a
new "Badral Games" portfolio, so no verification wait. Ad account "Endless Mahjong" (act_27751693987840458, USD,
Ulaanbaatar). Developer app "Endless Mahjong: Big Tiles" (1896165954697937) with the app-install ads and
Marketing API use cases, contact mahjong@badral.dev; client token in `~/.config/endless-mahjong/meta.env`.
Still to do: a card and the account spending limit (= the monthly cap Badral sets), the iOS and Android
platforms on the app once the store pages are live, and Meta Audience Network as a bidder inside AdMob.

### D21. November UA: hard cap $250, staged behind go/no-go gates (18 Oct, Badral)
Badral's contribution for November 2026 is **$250, which is also the hard cap across all channels**. Nothing is
spent beyond it; later months follow the brief's rule (last month's ad and IAP revenue + any new contribution).
The Meta account spending limit is set to $250 when the card is added.

| Stage | Spend | Only if |
|---|---|---|
| Test | $150: 3 creatives × $50, Meta, Android, US 55+ | — |
| Follow-up | $100 on the best creative | CPI ≤ $0.60 and day-1 retention ≥ 35% |
| Scale | from game revenue only | day-7 revenue per install ≥ 40% of CPI |

If the test fails a gate, spending stops and the fix goes into the creatives or the first minutes of play.
Before any spend: free installs (store search, a few people in the target age group) to catch crashes and
confusion. Creatives come from Runway credits that expire 2 Nov, so they add no cost.

### D22. App icon (approved by Badral, 18 Oct)
Two thick warm-white tiles with sage sides on deep blue, front tile a big red 中 (Runway task dae79c4b, chosen from five concepts at 60 px; source `art/source/icon/icon-1024.png`).

### D23. Release 1.0 now; Premium and Gold in 1.1 (18-19 Oct, Badral)
Badral: "why wait weeks to release?" Agreed. 1.0 ships the full game with ads (AdMob, real units only in store
builds), Firebase crash reports and analytics after consent, haptics, one sound per tap, and the screen kept awake
while a board is open. No in-app purchases in 1.0: they wait for Apple's Paid Applications Agreement and follow in
1.1 (D18). No ad spend at launch: the first days are free installs; the $150 test (D21) follows once analytics
shows real data. App Store: build 1.0.0 (3) attached, release type manual (Badral presses release after approval).
Android: `Builds/Android-Release/EndlessMahjong-1.0.0-1.aab`, first upload by hand (docs/store/play/first-upload.md).
- **Submitted (19 Oct, 02:04 UB):** Badral published App Privacy and submitted 1.0.0 (build 3) himself; state
  WAITING_FOR_REVIEW, release type MANUAL (Badral presses release after approval).
- **Google Play (19 Oct, 02:29 UB):** Badral uploaded the first bundle (1.0.0, code 1) and sent the production
  release ("Initial Release", all countries) for review. Without managed publishing it goes live by itself when
  approved; later Android builds go up with `tools/release-android.sh`.

### D24. What 1.1 contains, and what moved (19 Oct)
Badral asked for every "increase our chances" item in 1.1. Built and tested (186 Flutter tests):
- Rating prompt after the third win (≤ twice a year, never within 120 days, never right before an ad).
- Opt-in daily reminder: offered once after a win on a later day, at the time the player already plays; Settings
  switch and time; skips a day once the daily board is done; mentions the streak.
- Premium (`endlessmahjong.premium`, $5.99, READY_TO_SUBMIT in App Store Connect with its review screenshot) and
  the D18 theme rules; "Try it for one board" for a short video.
- Android home-screen widget (today's board and streak).
- Three 15 s ad videos (docs/ua/creatives), keywords and What's New for 1.1, a feature nomination draft,
  an Apple Search Ads keyword plan, a public TestFlight link (https://testflight.apple.com/join/YQfygu87) with
  build 1.1.0 (4, test ads) in beta review.
Moved:
- **Gold → 1.2.** A subscription needs reliable renewal checks (StoreKit 2 entitlements or a receipt server);
  getting it wrong charges people without unlocking or unlocks for free, and subscription screens draw the
  strictest review.
- **iOS widget → done the same night (build 1.1.0 (5)).** Was: when the portal steps are done. The App Store Connect key cannot create provisioning profiles,
  so Xcode could not sign the widget extension or the App Group. Code is ready in ios/TodayBoardWidget;
  `tools/add-ios-widget.rb` lists Badral's three steps and re-adds the target.
- The 1.1 App Store version can be created only once 1.0 leaves review.

### D25. Operating plan for the first six months: cash before scale (19 Oct, Badral)
Badral asked how to make the game pay as much as possible, given that his own money costs about **2.5% a month**
(over 30% a year). This plan is agreed. It keeps every rule in D21 (the $250 November cap) and tightens the brief's
§8 "reinvest 100%" rule for this owner. Personal figures stay out of the repo; only the hurdle rate and the targets
are recorded.

**Targets** (about 3,500 MNT per dollar; ARPDAU $0.07 from the brief):

| Target | USD a month | Daily users needed |
|---|---|---|
| Worth having (closes a monthly gap) | 85–140 | 40–70 |
| Covers Badral's fixed monthly obligation | about 430 | about 200 |
| Replaces income | about 1,290 | about 600 |

**Hurdle rate.** A dollar spent on ads must come back **as cash within 90 days at 110% or better**, otherwise not
borrowing it was the better use. The brief's "scale at predicted D90 ROAS ≥ 120%" is therefore the floor, not a
margin. Cash timing: AdMob pays around the 21st of the following month with a $100 minimum, so the first ad cash
arrives late December at best and realistically January; Apple and Play pay in-app purchases sooner, which is why
Badral's task 10 (Paid Applications Agreement, Play payments profile) matters for Premium in 1.1.

**Rules added to D21:**
- No spend beyond the $250 until November's installs show **day-30 revenue per install ≥ 40% of CPI, read from
  AdMob and the store reports**, not predicted. The December budget is decided on 1 December from those numbers.
- Free installs come before paid ones every week: ratings and reviews are the ASO engine at this scale, and a 4.8
  with 100 ratings beats a 4.3 with 1,000. No bought or exchanged reviews, ever.

**Order of work:**
1. Launch week, zero spend: press Release on iOS when approved, confirm Play is live, submit the App Store
   featuring nomination the same day (`docs/store/app-store/featuring-nomination.md`; accessibility is the story).
2. Free installs: honest developer posts in Facebook groups for mahjong solitaire and senior gaming, and on
   r/iosgaming and r/AndroidGaming within each community's self-promotion rules, using the three videos in
   `docs/ua/creatives` and the TestFlight link; a "more games" link in Grove Duel; real players in the age group
   asked to install and rate.
3. Ship 1.1 as soon as 1.0 clears review: the rating prompt, the reminder, Premium and the widget are the retention
   levers, and interstitials (about 70% of revenue, as for Vita) scale with sessions a day and boards a session.
4. Store listings in German, French, Spanish and Brazilian Portuguese **before** the app is localised: a day's work,
   free installs from countries with a third of US CPI and half the eCPM. The app follows only for countries the
   listings prove.
5. Remote-config experiments inside the honesty rule, judged on **7-day revenue per install and day-1 retention**,
   never per session: `ads.no_interstitial_before_level` 4 vs 2, `ads.min_gap_seconds` 90 vs 120. A 60 s arm would
   need the 90 s floor in `core/ad_policy.dart` (D7) lowered in code, which is a separate decision. Banner start is
   not a config param today (the banner shows from the first non-tutorial board); adding one is a 1.2 item.
6. Meta Audience Network as a bidder in AdMob (`gma_mediation_meta`) the week the app is live: US 55+ is Meta's
   strongest demographic. Needs a Monetization Manager property under Mind Collaboration LLC (Badral).
7. Run the $150 Meta test exactly as D21 says; the $100 follow-up only through its gates.
8. Gold (1.2) only if Premium converts above 1% of installs; below that it is review risk and support load.
9. A second honest game for the same audience on the same Flutter engine (classic solitaire or a word search with
   the same big-type accessibility set, themes and Premium). The pipeline, ads, IAP, analytics and store tooling are
   the expensive part and are done; the second game costs a fraction and cross-promotes for free. Decision after
   the first cohort's day-30 numbers (about 10 December).

**Not doing:** Vita's one-ad-per-level cadence, tournaments or leagues, any backend, UA increases on predicted
numbers, in-app localisation before the listings prove a country, Gold before Premium proves out.

**Expected, honestly:** November earns $20–80 and pays out nothing. December sits on Q4 eCPM peaks and, if the
gates pass, earns $150–400 on 100–200 daily users. Months three to six land at $200–600 a month with good
execution, which meets the first target. The second target inside nine months needs featuring, a cheap country
where the payback holds, or the second game. ClickUp: UA tasks for items 2, 4, 5, 6 and the spend rule; Badral
tasks for the release click, the nomination, the group posts, the Meta property, the 1 December budget decision
and the second-game decision.

### D26. Resubmit 1.0 with the 1.1 work, and what Premium holds (19 Oct, Badral)
At 04:41 Badral approved pulling 1.0 from App Review and resubmitting at 09:00 with everything built overnight,
after testing build 1.1.0 (5) on his phone ("it works great and widget works too"). Version stays 1.0.0.
- **Premium** (one-time, $5.99): no banners or between-board ads, every theme, **one extra free hint per board**
  (app layer; a hint only points at a real pair), and **three alternate app icons** on iPhone and iPad (sage, red,
  night). Gold stays in 1.2 (D24, D25 item 8).
- Added overnight: Report an ad (Apple 2.5.18), remote tuning from the site, "Your progress", reminder and widget
  taps open today's board, a free **Big numbers** tile style (legibility, never sold), milestone lines on the win
  sheet, home-screen name "Big Mahjong", store screenshot 5 shows Big numbers.
- An independent code review found nine bugs; all fixed with tests (purchase start on Android, one-board theme
  trial, reminder after a closed win sheet, rolled-over streak, Winter after December, price retry, no rating on day
  one, widget calendar, reminder errors).
- Store text: Gold removed from every description (it is not sold yet); the D25 translations kept with that fix.
  App Privacy and Play Data safety gain **Purchase history** (Badral publishes App Privacy before submission).
- Play Premium can be created only after a bundle with the billing permission is uploaded (done at 09:00).

## 2026-10-22 (phase-2 brief, `docs/PHASE-2-BRIEF.md`)

### D27. 1.0.1 ad safety and copy: what rule 2.9 changed, and the name search (22 Oct)
- **Show my times (Settings, on by default).** The app shows a board's time after it is won, the best times and
  "your time yesterday"; nothing ever counts down. The store said "no clock anywhere in the game", which was not
  true. A switch now hides every time display, and the screenshot and ad-capture harness always runs with it off
  (`EM_TIMES=on` keeps it for internal shots), so no screenshot or clip shows a clock (rule 2.9). Default stays
  on: the daily "beat yesterday" time is a core loop of the brief.
- **Copy, all five languages:**
  - "No timer" became "no countdown" (de "kein Zeitlimit", fr "sans compte à rebours", es "sin cuenta atrás", pt-BR "sem pressa" where 30 characters did not fit).
  - "Big tiles you can actually see" became "big, clear tiles".
  - "Ads between boards, never while you play" became an honest line about the banner under the board.
  - Subtitle: "No countdown. Always solvable."
- **Keywords.** "seniors", "senioren", "mayores" and "idosos" were dropped: they describe the viewer, not the game. "mahjongg" took their place where the byte limit allowed (de, fr). `tools/test_store_text.py` now fails on any rule-2.9 phrase.
- **Still to change before 1.0.1 is submitted:**
  - The five store screenshots: 02 shows "Your time yesterday" and 03 shows the win time. They must be recaptured, because the harness now hides times.
  - The three ad videos: their captions say "No timer" and "Big tiles you can actually see".
  - The site's index page: fixed in the repo, published only on Badral's yes.
- **Banner** (brief 3D):
  - The ad itself sits 48 pt below Undo, Hint and Shuffle in portrait and 24 pt below the board in landscape.
  - It steps aside for the win celebration until the next board, for the stuck sheet, and for any page opened over the board.
  - Tests measure both distances on six screen sizes.
- **Ad requests:** G-rated and tagged not child-directed and not under the age of consent. 9.1.0 deprecates the tags, but its replacement cannot express "not child-directed".
- **Name search** (22 Oct; sources in `docs/research/name-search-2026-10-22.md`):
  - "Endless Mahjong" is a 2021 Steam game by ZenTile Games (app 1717120, Windows).
  - "Mahjong: Endless Tile Match 3D" (id 6590628458) is now titled "Mahjong Tile Match Solitaire".
  - "Mahjong BIG - Deluxe game" (id 1458483367) is by PLAYTOUCH.
  - USPTO shows no record for ENDLESS MAHJONG(G) or BIG TILE(S). Live nearby marks: ENDLESS (Amplitude Studios, classes 9 and 41) and TILE CALM (allowed, class 9).
  - **No rename now.** Fallbacks if a claim or rejection arrives:
    - "Mahjong Calm: Big Tiles" is free on both stores.
    - "Big Tile Mahjong" is **taken on Google Play** (Ogden Lab, com.bigtilemahjong.app) and drops out.

### D28. Singular: the two task-12 answers, and when attribution runs (22 Oct)
- **Answers from Singular's public pages** (`docs/research/attribution-and-reporting.md`):
  - (a) Ad-revenue attribution on Free is contradictory: the Free card lists it, the comparison table does not.
  - (b) The 15,000 attributed conversions are lifetime, not monthly. Organic installs are free.
- **Both answers lean bad, so per brief 3C this is a decision.** The facts:
  - At the D21/D25 budget ($250 a month, about 400 paid installs at $0.60), 15,000 lifetime conversions last about three years.
  - Growth at $0.05 a conversion would cost about $20 a month at that volume.
  - AppsFlyer Zero is "not suitable for apps with paid activities". AppsFlyer Growth is $0.07 after 12K free in year one.
  - Without ad-revenue attribution, Singular cannot show the D7 ROAS the scaling rules need. Firebase `ad_impression` events per cohort could stand in, with lower precision.
- **Decision:**
  - The SDK is integrated now, because it is the same code on every plan.
  - Badral asks Singular both questions in writing from the account (task 12).
  - If ad revenue needs Growth, Growth wins over AppsFlyer on price. Its fee counts as spend under the $250 cap and needs Badral's yes.
  - Quotes are requested only by Badral (a message on Badral's behalf).
- **When it runs:**
  - Outside GDPR it starts at launch, after a silent UMP check that shows nothing. Under GDPR it waits for Google's form and runs only with TCF purpose 1.
  - On iOS it waits up to 300 s for the tracking prompt, which comes after the first won board (D7), so the first session often goes without IDFA. SKAN and AdAttributionKit still count it.
  - A US opt-out (GPP usnat/usfl) limits data sharing. Withdrawn GDPR consent stops it; renewed consent resumes it.
- **To verify on TestFlight with the key in place:** whether UMP reports "consent required" on iOS before the tracking prompt for US players too. If it does, attribution starts only after the first win everywhere on iOS. The device log line `measurement: gate=...` shows it.
