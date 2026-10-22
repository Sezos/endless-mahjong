# Age ratings and audience answers (phase-2 brief 3D)

Recorded 22 Oct 2026. The app is a puzzle game for adults, rated 4+ / Everyone, with ads. Apple 2.5.18 requires
every ad shown to match that rating, which is why AdMob asks for G-rated ads only (see "Ads" below).

## App Store (App Information → Age Rating)
Source: `docs/store/app-store/app-store.json` → `age_rating`, applied by `tools/asc.py store apply`; App Store
Connect reports `appStoreAgeRating: FOUR_PLUS` (read 22 Oct, 04:10 UTC).

| Question | Answer |
|---|---|
| Advertising (capability declared) | **Yes** (`advertising: true`) |
| Medical or treatment information | **None** |
| Health or wellness topics | **No** |
| Gambling / simulated gambling / contests / loot boxes | **No / None / None / No** |
| Violence, horror, weapons, sexual content, profanity, drugs | **None** |
| User-generated content, messaging, social media, unrestricted web | **No** |
| Parental controls, age assurance | **No** |
| Kids category / age band | **None** (not a kids app) |

Nothing is declared under Medical, Wellness or Chance-based. No store text or ad makes a health, memory or
cognitive claim (rule 2.9; `tools/test_store_text.py` enforces it).

## Google Play (Policy → App content)
Source: `docs/store/app-store/privacy-answers.md` (the Play section) and the first-upload steps in
`docs/store/play/first-upload.md`; Play Console shows "Contains ads" on the public listing (read 21 Oct, 16:58 UTC).
The Android Publisher API cannot read App content answers, so this table is what the answers must be; the
"appeal to children" row was not in the earlier notes and is checked by hand on the next Play Console visit.

| Item | Answer |
|---|---|
| Content rating (IARC questionnaire) | Puzzle game; no violence, gambling, user content or sharing; ads shown → **Everyone** |
| Ads | **Yes, contains ads** |
| Target audience | **18 and over** only |
| Appeal to children | **No** to "Could your store listing unintentionally appeal to children?" |
| Families policy | Not opted in; the app is not designed for children |

## Ads
- Every AdMob request: maximum ad content rating **G**, tagged **not child-directed** and **not under the age of
  consent** (`AdMobAdsService.requestConfiguration`, pinned by `test/services/admob_request_test.dart`).
- AdMob app settings and the category blocks (gambling, social casino, dating, alcohol, tobacco and cannabis,
  politics, sexual and suggestive, violence and horror, weapons, crypto and get-rich-quick) are set in the AdMob,
  Unity Ads and Liftoff dashboards; no API can read them, so they are checked by hand (ClickUp Badral list).
