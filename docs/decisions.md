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
settled before the store records are created (it cannot change after).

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
