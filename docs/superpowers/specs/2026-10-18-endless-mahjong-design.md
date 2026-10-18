# Endless Mahjong: Big Tiles — design

Status: revision 2, 18 Oct 2026, after two adversarial reviews (product/policy and engineering; outcomes in
`docs/decisions.md` D11-D14). Source of intent: `docs/AGENT-BRIEF.md` (the contract) and `docs/decisions.md`.
Research: `docs/research/competitors.md`, `docs/research/monetization-stack.md`. Look: `docs/art/art-direction.md`.

## 1. Intent

A calm mahjong solitaire that a 65-year-old can read at arm's length, never feels rushed by, and trusts.
It earns from ads at scale, and every dollar of ad revenue goes back into paid installs for three months.
Polish and honesty are the product: big tiles, no timer, every dealt board solvable, a pair counter that never
lies, and no hidden behaviour keyed on who the player is or what they are worth.

**Goals**
- A newcomer understands the game in under a minute, plays 3-5 boards, and comes back for the daily board.
- D1 ≥ 22% (genre median), D7 ≥ 4%; per DAU 6-8 interstitials, 1-1.5 rewarded views, 25-35 banner impressions.
- Accepted on both stores first time against 193 other mahjong apps (Apple 4.3(b)).

**Non-goals (v1):** multiplayer, accounts, Game Center, chat, leagues, any backend beyond static files and the
remote-config JSON, over-the-air code updates, Tide mode (v1.1).

**Anti-goals (failure even if it works)**
- Anything that reads ad value, eCPM, country, purchase status or ad history to change difficulty, deals,
  offers or outcomes. (Gold's unlimited hints are a disclosed entitlement; a hint never changes the board.)
- A look that imitates Vita Mahjong's beige-and-gold, or any copied tile art or GPL layout.
- Interstitials at board start, mid-board, on resume or app open, before level 4, or in the first 180 s of the
  first session. Any rewarded video that starts without the player saying yes.
- A stuck player with no free way forward. Small text, a timer anywhere, busy art behind tiles, casino energy.

## 2. Platform and architecture

Flutter 3.47.7 / Dart 3.13; iOS 15+ and Android (Flutter default minSdk); phones and tablets; portrait and
landscape. Bundle id `dev.badral.endlessmahjong` (to be confirmed by Badral before the store records exist).

```
lib/core/      pure Dart: imports only dart: and lib/core/. Every rule lives here, unit-tested.
  rng.dart          PCG32 + FNV-1a seeds (done)
  geometry.dart     Slot, the shared free/cover predicates, adjacency precomputation
  layouts.dart      12 template generators × 3 aspect classes, footprint and support invariants
  board.dart        Board state, open pairs, moves, undo, JSON
  generator.dart    reverse-deal, honest shuffle, Continue
  solver.dart       bounded solver and hint ranking (run off the UI isolate)
  faces.dart        face sets: classic (34) and simple shapes (36) (shape set done; classic ids added)
  progression.dart  level → LevelSpec (types, tiles, template, seed) from config and tile-size capacity
  daily.dart        daily/weekly seeds and fixed sizes, streak and freeze (done; travel fix pending)
  ad_policy.dart    interstitial floors and per-board allowances (done)
  remote_config.dart schema v1, validation, clamping, experiments
lib/app/       Flutter UI: screens, widgets, theme, l10n (ARB), state controllers, persistence
lib/services/  plugin adapters behind interfaces, each with a fake: ads, purchases, analytics, MMP,
               consent, notifications, audio, haptics, remote config fetch
```

State: `ChangeNotifier`. Persistence: one versioned JSON document (settings, progress, current board with its
history and allowances, streak, best times), written after every move and on `AppLifecycleState.hidden/paused`.
Elapsed board time uses a `Stopwatch` paused in the background. Progress survives reinstall via Android Auto
Backup and iCloud key-value storage on iOS (M2; no account).

Font: Atkinson Hyperlegible (OFL), bundled. Body 20 pt, buttons 22 pt; app-wide text scale clamped to
1.0-1.4 (`MediaQuery.withClampedTextScaling`) so the 17 pt floor holds and layouts never break. All strings in
ARB files from day one (English only at launch).

## 3. The game

### 3.1 Geometry and the free rule
- A slot is (col, row, layer) on a half-tile grid; a tile covers cols col..col+1 and rows row..row+1.
- Two slots **overlap** when |Δcol| < 2 and |Δrow| < 2.
- **Covered:** some remaining tile on any higher layer overlaps it.
- **Side-blocked:** a remaining tile on the same layer with col = c−2 and |Δrow| < 2 (left) *and* one with
  col = c+2 and |Δrow| < 2 (right). A neighbour at c±3 leaves a half-tile gap and does not block.
- **Free** = not covered and not side-blocked. This is the only predicate; board, generator, solver, Continue
  and hit-testing all call it.
- **Layout invariants:** no two slots on one layer overlap; every half-cell of an upper slot has a slot beneath
  it on the layer below (full support, no overhangs).

### 3.2 Open pairs
**Open pairs** = Σ over faces of ⌊k/2⌋, where k is the number of free tiles with that face: the number of
matches the player could make right now without any one tile used twice. Shown in the top bar as
"Open pairs: N", recomputed after every match, undo, shuffle and Continue, and updated when the matched tiles
start to fade (taps on fading tiles are ignored). Tests assert the label equals the core value after every move.

### 3.3 Generator: reverse dealing
1. Build the template's slots for the target count (even).
2. Repeat until no slots remain: compute the free set of the current slots (sorted by col, row, layer), choose
   two distinct slots from that same set by integer weights (`1 + 3·layer + covers`, where `covers` = number of
   slots this one covers), remove both, record the pair. If fewer than two are free, restart with the next RNG
   draw. Cap 200 restarts; then retry with seed `hash(seed, "fallback")`; then use the Pyramid template at the
   same count, which is proven in CI.
3. Assign faces: the level's face ids are spread over the recorded pairs as evenly as possible (each face
   1-3 pairs; the config parser enforces types ≤ pairs ≤ 3·types), then the pair-to-face mapping is shuffled.
4. The recorded order is a valid solution. Same seed and same code → same board. Golden hashes of dealt boards
   for fixed seeds are committed; a shipped template is never edited, only added.

### 3.4 Shuffle, hint, undo, Continue, stuck
- **Shuffle (on request only):** list the face pairs on the board (count/2 of each face), shuffle that list,
  re-deal the occupied slots by step 2 and assign the shuffled face pairs to the recorded slot pairs. Same faces,
  same slots, solvable by construction. If no re-deal of these slots exists within the cap, Shuffle is not
  offered (it shows as unavailable with the reason). Free once per board, then by video. Not undoable.
- **Hint:** highlights a real open pair. Ranking prefers pairs that keep a solution reachable, computed in a
  background isolate with a total node budget and a 300 ms cap; any real open pair is shown if the cap hits.
  Free once per board, then up to 3 by video; unlimited for Gold.
- **Undo:** reverts the last match. 3 free per board, then by video. Undo stops at a shuffle or Continue.
- **Stuck** (tiles remain and open pairs = 0): a calm sheet says "No pairs are open." and offers, in order:
  Shuffle (if possible), Continue (once per board), and **Start this board again** (always free, same deal).
- **Continue (once per board, by video):** remove up to 6 tiles top-down, each uncovered at the moment it is
  removed, preferring the tops of the tallest stacks; then re-deal the remaining slots as in Shuffle, with
  3 face pairs fewer. If the re-deal fails, choose the next set of 6 by the same order. Guarantees open pairs
  ≥ 1 or a cleared board; never leaves a tile over a gap. Not undoable.
- **Auto-finish** (setting, off by default): when every remaining tile is free, clear them with a short
  animation.
- **Blocked tap:** a gentle shake and a short line: "This tile is covered." or "Both sides are blocked."

### 3.5 Progression
| Level | Tile types | Tiles (before capacity) | Templates |
|---|---|---|---|
| 1-4 | 24 | 60-72 | gentle: Pyramid, Bridge, Garden Rows |
| ~20 | 28 | ~100 | all |
| 60+ | 34 | 120-144 | all |
Linear between control points; every 5th level uses the next band. **Capacity:** the tile count is lowered to
what the current footprint cap (orientation, device class, tile-size setting) can hold with at most 4 layers;
the player is told in Settings that bigger tiles mean smaller boards. **Template order:** a seeded permutation
of the 12 templates per block of 12 levels (closed form, no recursion), with a swap at block edges so a
template never repeats on consecutive levels. Level seed = `seedFromString("level:$level")`.

### 3.6 Layout templates
Pyramid, Bridge, Stepped Turtle, Two Towers, Butterfly, Fortress, Garden Rows, Crescent, Lantern, Arrow,
Spiral Steps, Island. Each is code that emits slots for (target count, aspect class) where the classes are
**portrait** (≤ 6 tile-columns on phones at standard size, about 59 pt tiles; D16), **landscape** (≤ 12 tile-columns, ≤ 5 tile-rows on phones) and
**square** (used by daily and weekly boards so everyone gets the same board in any orientation). Column caps
drop by one per tile-size step. Row caps come from the budgeted viewport: safe areas, top bar, button bar or
side rail, gap, and the banner (50 pt phone, 90 pt tablet) are reserved first. Original shapes only; no
existing layout files are read or reproduced.

### 3.7 Faces
- **Classic (default):** our own vector drawings: Dots 1-9, Bamboo 1-9 (drawn sticks), Characters 1-9
  (numeral glyph plus 萬, from a font subset), Winds (東 南 西 北) and Dragons (red 中, green 發, a framed white)
  = 34 types. Every tile also carries a **large corner index** (1-9, or E S W N, or R G W) so it reads without
  knowing the characters. The CJK glyphs come from a subset of an OFL font (only these 13 characters).
- **Simple shapes (option):** 36 faces = 6 shapes × 6 colours, 1-3 marks, each colour with its own inner
  pattern (solid, ring, stripes, dots, cross-hatch, centre dot) always on. No two faces differ by colour alone.
- **High contrast:** darker outlines, near-white tile body, dark backing panel. Colour-blind mode is not needed
  as a toggle for shapes (patterns are always on); for classic it switches suit colours to the Okabe-Ito set.
- Faces are painted at runtime and cached as one `ui.Picture` per (face, palette, size).

### 3.8 Daily and weekly
- Daily seed = `seedFromString("daily:YYYY-MM-DD")` of the local date; a square-class board of 100 tiles and
  28 types, both **fixed in code**, never in remote config. Copy says "A new board every day", not "the same
  board for everyone". The card shows the player's own previous daily time ("beat yesterday").
- Weekly: ISO-week seed, square class, 136 tiles, 34 types, Monday to Sunday.
- Streak = consecutive local days with a cleared daily board, shown as shells on Home. A missed day is counted
  only when the local-day gap is > 1 **and** more than 48 h have passed since the last win (UTC instant),
  so travel and clock changes never break it; a win dated after "last win + 1 day" by the device clock but
  less than 20 h after it in real time is not counted twice. One freeze (max 2 held) is earned with a video and
  spent automatically on one missed day.
- Daily reminder: opt-in, asked after the first daily win, one per day at a chosen time (default 9:00);
  inexact scheduling on Android, no exact-alarm permission.

### 3.9 Win flow
Tiles lift and fade with a soft chime (respects Reduce Motion). Sheet: score, board time, best time for this
band, Next board. **Score** = 10 per pair + 100 if no hint was used + 50 if no shuffle was used; no time bonus.
An interstitial, when the policy allows, shows on the Next board tap. Daily and weekly wins return Home with
no interstitial.

## 4. Screens

1. **First open:** straight into a hand-built 20-tile tutorial board with 6 faces and a three-step overlay
   ("Tap two matching tiles." / "A tile is free when nothing is on it and one side is open." / "Hint, Shuffle
   and Undo are here."). No dialogs before it. After the first win: the consent and tracking prompts (MAX
   flow), then Level 1.
2. **Home:** "Play — Level N", Daily card with streak shells, Weekly card, Themes, Shop, Settings.
3. **Game (portrait):** top bar (Home, "Level N", "Open pairs: N", Settings); board; button bar with Undo, Hint,
   Shuffle (labelled, with a free-count badge, or a video mark when the next use needs a video); a 12 pt gap and
   divider; then the banner in its own container. **Game (landscape):** a side rail holds the buttons (left or
   right per the left-handed setting); the banner stays at the bottom.
4. **Rewarded confirm sheet:** "Watch a short video for a hint?" [Watch video] [No thanks].
5. **Settings:** tile size (Standard / Large / Largest, with "bigger tiles mean smaller boards"), tile style
   (Classic / Simple shapes), high contrast, left-handed, music, sound effects, haptics, auto-finish, daily
   reminder, Remove Ads, Gold, Restore Purchases, manage subscription (opens the store page), privacy choices,
   report an ad, how this game works, support, privacy policy, terms.
6. **Themes:** five at launch. Garden, Beach and Mountain Lake free; Autumn unlocks at level 15, Winter at
   level 30 or in December; Gold unlocks all. Seasonal themes are offered, never forced.
7. **Shop:** Remove Ads ($5.99, "one time") and Gold ($5.99 "every month" / $19.99 "every year") with distinct
   layouts; price, period, auto-renew terms and Terms/Privacy links above the buy button. Offers appear only
   here and in Settings.
8. **How this game works:** plain-language page: every board solvable as dealt, what Open pairs counts, shuffle
   and Continue re-deal honestly, ads only between boards, nothing about you changes the game.

Checked at arm's length on an iPhone SE-class phone and a 13-inch iPad, both orientations, text scale 1.0 and
1.4. Free tiles carry `Semantics` labels ("Three of dots, free"); the board announces open pairs.

## 5. Themes, art and audio
Theme = background image (2048×2048 and 2732×2048, blurred and darkened behind the board), tile edge accent,
music loop. Launch: calm garden, beach, mountain lake, autumn, winter/holiday. All five backgrounds and loops
are generated this week (Runway plan credits expire 2 Nov). Audio: loop per theme, tile click, match chime, win
chime, shuffle swoosh, soft error; separate music, effects and haptics toggles; muted in every automated run.

## 6. Monetisation
**Start-up order (from the second board on):** Google UMP consent (`ConsentInformation.requestConsentInfoUpdate`,
then the form if required; the IDFA explainer leads into ATT on iOS) → `MobileAds.instance.initialize()` with
test devices in debug → read consent → start analytics
and the MMP with consent flags → load ads. Native auto-init of analytics and MMP is off in Info.plist and the
Android manifest; events before that are buffered and sent or dropped per consent.

**Interstitial:** `core/ad_policy.dart` (done): only on Next board after a level win; level ≥ 4; not in the
first 180 s of the first session; ≥ 90 s apart; never at start, mid-board, resume or app open. Remote config can
only tighten.

**Rewarded:** always behind the confirm sheet. Hint (1 free, then 3 by video), Shuffle (1 free, then video),
Undo (3 free, then video), Continue (once, at a true 0), Streak freeze. No ad after 5 s → reward granted.
Premium keeps the optional videos (said on the paywall). Gold: no ads, unlimited hints, all themes; other
helpers keep their caps without videos. Tiers and unlocks: D18.

**Banner:** anchored adaptive, bottom, 30 s refresh, own container below a gap; removed by Premium or Gold.

**Networks (D19):** AdMob mediation (`google_mobile_ads`) with Google's bidding adapters: Unity Ads and Liftoff
at launch; Meta Audience Network in week 2 (after business verification); Mintegral and Pangle later; AppLovin
as a bidder if it reopens to publishers. Not child-directed. AdMob max ad content rating **G**; block gambling,
simulated gambling, dating and get-rich categories; Ad review center checked weekly. Impression-level revenue
comes from `onPaidEvent` (value in micros, currency, precision). The last 5 impressions (network, creative id,
ad unit, time) are kept so "Report an ad" opens a prefilled support email.

**IAP:** Premium $5.99 one-time (D18), Gold $5.99/month or $19.99/year; Restore Purchases; terms page live before submission.

## 7. Honesty rule, enforced in code
- `lib/core/` imports only `dart:` and `lib/core/` (guard test covers import, export and part directives) and
  never names country, revenue, eCPM, purchase or entitlement identifiers.
- The remote-config parser rejects unknown keys and has no field for country, eCPM, ad value, purchase
  status or ad history. Experiments bucket by a random install id only.
- Open pairs is computed from the board after every change and checked by tests.
- Offers never pop up. Store text, review notes and the "How this game works" page say the same thing.
- Reviewer-facing text cites Apple 2.3.1(a) (no hidden features), 2.5.18 (ads), 3.1.2 (subscriptions).

## 8. Remote config
`https://mahjong.badral.dev/config/v1.json`, fetched at start with a 3 s timeout, cached, bundled defaults
otherwise; a value fetched mid-session applies from the next board. v1 keys are frozen (new keys → v2.json);
CI validates the live file against every shipped schema. Fields: curve control points, band cadence, ad-policy
values (clamped to floors), rewarded allowances (clamped so they never get stingier than §3.4), active seasonal
theme, event card (text, image URL), minimum app version, experiments `[{id, param, arms, split}]`.

## 9. Measurement
Events: `tutorial_done`, `consent_done`, `board_start` (level, tiles, template), `board_win` (time, hints,
shuffles, undos, continue), `board_restart`, `board_quit`, `stuck`, `hint`, `shuffle`, `undo`, `continue`,
`rewarded_offer/accept/decline/grant`, `daily_start/win`, `weekly_start/win`, `streak_update`, `ad_impression`
(format, network, revenue, precision, placement), `iap_view/purchase/restore`, `settings_change`. MMP receives
installs, MAX impression-level revenue and purchases; SKAdNetwork 4 / AdAttributionKit on iOS, Play Install
Referrer on Android. SDK choices follow `docs/research/monetization-stack.md`; until then an `AnalyticsService`
with a local log implementation stands in, and the SDK choice is an M1 exit criterion.

## 10. Store, site and operations
- Listing text in `docs/store/<store>/<locale>/`, validated by `tools/test_store_text.py`, which also bans
  "win", "cash", "prize", "ad-free", "no ads", "train your brain", "memory", "doctor" and competitor names.
- First two screenshots and the review notes: big tiles with the accessibility set, the daily board and streak,
  the honest Open pairs counter. App Store Accessibility Nutrition Labels: Larger Text, Sufficient Contrast,
  Differentiate Without Color, Reduced Motion, VoiceOver (each backed by a test).
- `https://mahjong.badral.dev/`: privacy, terms, support, how it works, `app-ads.txt`, `config/v1.json`;
  nginx on `ph` behind Cloudflare.
- Releases: `tools/release-ios.sh` (TestFlight only for tests), `tools/release-android.sh` (store releases;
  first Play upload by hand). Play is submitted first (by 30 Oct), then iOS; release type manual on both.
- Routines (daily, weekly, monthly) get their own design before M3.

## 11. Testing
- Core: free-rule cases including two-layer covers and half offsets; layout invariants for every template ×
  every even count 60-144 × 3 aspect classes × tile-size steps; 1,000 dealt boards replayed per CI run; solver on
  a sample (asserting not "unsolvable"); golden hashes of fixed-seed boards; shuffle and Continue on hand-built
  stacks; progression, daily/weekly, streak travel cases; ad policy; config schema and clamping; honesty guard.
- Widgets: Open pairs label equals core after each move; layouts fit at 375×667, 667×375, 390×844, 844×390,
  1024×1366, 1366×1024 at every tile size with the banner reserved; no overflow at text scale 1.4 with the real
  font loaded; rewarded never starts without the confirm sheet; stuck sheet always has the free exit.
- Goldens on macOS only. Integration test on the iOS simulator plays a board and captures store screenshots.

## 12. Builder's calls (open to change)
- Score formula in §3.9. Theme unlock levels in §4.6. Tile-size steps 1.0/1.2/1.4.
- Daily uses the local date. Shuffle, Continue and undo-past-shuffle are not undoable.
- Atkinson Hyperlegible plus a 13-glyph CJK subset are the only fonts.
