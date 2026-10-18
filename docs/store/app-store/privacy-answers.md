# App Privacy answers (App Store Connect) for Endless Mahjong 1.0

Where: App Store Connect → Endless Mahjong: Big Tiles → App Privacy → Get Started. Only Badral can publish these.
Basis: the SDKs in 1.0 are Google Mobile Ads (AdMob, with mediation), Firebase Analytics and Firebase Crashlytics.
Google's own list for its ads SDK: https://developers.google.com/admob/ios/privacy/data-disclosure
No accounts, no names, no emails, no contacts, no photos. **Premium is in this release**, so also tick
**Purchases → Purchase history** (App Functionality, Analytics; not linked; not tracking) — see the table.

**Do you or your third-party partners collect data from this app?** Yes.

Tick exactly these data types:

| Data type (Apple's name) | Purposes | Linked to the user's identity? | Used for tracking? |
|---|---|---|---|
| Location → **Coarse Location** (from IP address) | Third-Party Advertising, Analytics | No | Yes |
| Identifiers → **Device ID** (advertising ID when allowed, app instance IDs) | Third-Party Advertising, Analytics | No | Yes |
| Usage Data → **Product Interaction** (taps, boards played, video views) | Third-Party Advertising, Analytics | No | Yes |
| Usage Data → **Advertising Data** (ads seen) | Third-Party Advertising, Analytics | No | Yes |
| Purchases → **Purchase History** (Premium) | App Functionality, Analytics | No | No |
| Diagnostics → **Crash Data** | App Functionality, Analytics | No | No |
| Diagnostics → **Performance Data** (launch time, hangs) | App Functionality, Analytics, Third-Party Advertising | No | No |

Why "tracking: yes": with the player's permission (Apple's tracking prompt), Google's ad SDK uses the advertising
ID and these signals with other companies' apps and sites. Declaring it is the safe and honest answer; the store
page then shows "Data Used to Track You". "Linked: no" because the game has no accounts or personal details.

Privacy policy URL (already set): https://mahjong.badral.dev/privacy.html

---

# Google Play Data safety answers

Where: Play Console → the app → Policy → App content → Data safety.

- Does the app collect or share any of the required user data types? **Yes**
- Is all collected data encrypted in transit? **Yes**
- Do you provide a way for users to request that their data is deleted? **Yes** — Delete data URL:
  https://mahjong.badral.dev/delete-data.html

| Data type | Collected | Shared | Optional? | Purposes |
|---|---|---|---|---|
| Location → Approximate location | Yes | Yes (ad networks) | No | Advertising or marketing, Analytics |
| App activity → App interactions | Yes | Yes (ad networks) | No | Analytics, Advertising or marketing |
| Financial info → Purchase history (Premium) | Yes | No | No | App functionality, Analytics |
| App info and performance → Crash logs | Yes | No | No | App functionality, Analytics |
| App info and performance → Diagnostics | Yes | Yes (ad networks) | No | App functionality, Analytics, Advertising |
| Device or other IDs | Yes | Yes (ad networks) | No | Advertising or marketing, Analytics |

Also in App content: Ads → **Yes, contains ads**. Target audience → **18 and over** (not designed for children).
Content rating questionnaire → a puzzle game: no violence, no gambling, no user content; ads are shown.
