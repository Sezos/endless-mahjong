# Attribution, consent and reporting APIs: facts for 3C and 3F (22 Oct 2026)

Every line carries its source. Read on 22 Oct 2026 unless the page states its own date. "Unconfirmed" means no
source settled it.

## Singular
- **Flutter plugin:** `singular_flutter_sdk` 1.9.1, published 21 Sep 2026.
  - Swift Package Manager is supported since 1.9.0. The plugin pins `Singular-iOS-SDK` 12.14.2 (iOS 13+) and Android `com.singular.sdk:singular_sdk` 12.16.1, which comes from `https://maven.singular.net/` (minSdk 21).
  - Sources: https://pub.dev/packages/singular_flutter_sdk and https://github.com/singular-labs/Singular-Flutter-SDK (commit ab908d80).
- **Dart API, from the package source:**
  - Config: `SingularConfig(key, secret)` with `waitForTrackingAuthorizationWithTimeoutInterval`, `skAdNetworkEnabled`, `manualSkanConversionManagement` and `limitDataSharing`.
  - Calls: `Singular.start`, `event`, `eventWithArgs`, `limitDataSharing`, `stopAllTracking`, `resumeAllTracking`.
  - Ad revenue: `adRevenue(SingularAdData(platform, currency, amount))`, where the amount is in currency units, not micros.
- **ATT wait:** Singular recommends 300 s and calls 30-300 s the usual range.
  - Our tracking prompt comes after the first won board (D7), often after 300 s, so the first session may go without IDFA.
  - Source: https://support.singular.net/hc/en-us/articles/37278069241755 (updated 13 Oct 2026).
- **iOS postback copies:** `NSAdvertisingAttributionReportEndpoint` and AdAttributionKit's `AttributionCopyEndpoint` both point at `https://singular-bi.net`.
  - Singular source: https://support.singular.net/hc/en-us/articles/4405749380379
  - Apple source for the key: https://developer.apple.com/documentation/adattributionkit/configuring-an-advertised-app (read from its JSON data)
- **iOS frameworks:** Swift Package Manager does not link AdServices or AppTrackingTransparency, so both are linked in Xcode, with AdServices marked optional.
  - Source: https://support.singular.net/hc/en-us/articles/12054824479387
- **Android:** the SDK's POM pulls in `installreferrer` 2.2, `play-services-ads-identifier` and `play-services-appset`.
  - Source: https://maven.singular.net/com/singular/sdk/singular_sdk/12.16.1/singular_sdk-12.16.1.pom
- **Free plan, the two task-12 questions:**
  - **(a) Ad revenue attribution on Free: conflicting.**
    - The Free card lists "Ad Mon reporting and attribution", but the comparison table puts ad-revenue tracking under Growth, with attribution as an add-on.
    - The onboarding guide says ad revenue attribution is "not enabled by default".
    - Sources: https://www.singular.net/pricing/ and https://support.singular.net/hc/en-us/articles/4418187811611 (25 Aug 2026).
    - **Unconfirmed until Singular answers in writing.**
  - **(b) The 15,000 attributed conversions are counted from account creation (lifetime), not monthly.**
    - Organic installs are free. At the cap the dashboard locks, but data is kept.
    - Source: https://support.singular.net/hc/en-us/articles/20605832449307 (FAQ, 22 Dec 2024).
  - **Growth** costs $0.05 per attributed conversion (pricing page).
- **AppsFlyer:** Zero is free but "not suitable for apps with paid activities". Zero and Growth both get 12K free conversions in the first year, then Growth costs $0.07 per conversion. Whether ad revenue is included on the free tier is unconfirmed.
  - Source: https://www.appsflyer.com/pricing/
- **Meta through Singular, without the Facebook SDK:**
  - Entering the Meta App ID in Singular's partner configuration sends installs and app opens.
  - Map `__ADMON_USER_LEVEL_REVENUE__` to `AdImpression` with its value. Meta optimises on ad revenue on Android only.
  - iOS AEM needs "MMP" as the preferred connection in Events Manager.
  - Source: https://support.singular.net/hc/en-us/articles/115003252706
- **Reporting API:**
  - Request `POST https://api.singular.net/api/v2.0/create_async_report` (`dimensions`, `metrics`, `cohort_metrics`, `cohort_periods`), then poll `get_report_status` and download the result.
  - Each request covers at most 30 days.
  - Source: https://support.singular.net/hc/en-us/articles/360045245692
- **Testing:**
  - Singular's Testing Console (Developer Tools) registers a device's IDFA or GAID and shows its events live.
  - For a SKAN test postback, use iOS Developer Mode → Ad Attribution Testing → Development Postbacks.
  - Source: https://developer.apple.com/documentation/adattributionkit/creating-postbacks-in-developer-settings

## Google consent (UMP) and US privacy
- **google_mobile_ads 9.1.0:** `tagForChildDirectedTreatment` and `tagForUnderAgeOfConsent` are deprecated in favour of `AgeRestrictedTreatment {unspecified, child, teen}`. Neither field can say "not child-directed", so the explicit `no` tags stay.
  - Source: package source at tag v9.1.0 (`lib/src/request_configuration.dart`).
- **UMP writes only `IABGPP_GppSID` and `IABGPP_HDR_GppString`.**
  - It uses section 7 (US National) for 19 states and section 13 for Florida.
  - SaleOptOut, SharingOptOut and TargetedAdvertisingOptOut start as "did not opt out" and change to "opted out" when the player chooses so.
  - Sources: https://developers.google.com/admob/android/privacy/us-iab-support and https://support.google.com/admob/answer/10862202
- **Bit layouts, from the IAB specs in the Global-Privacy-Platform repo** (values: 0 n/a, 1 opted out, 2 did not):
  - usnat v1: SaleOptOut at bits 18-19, SharingOptOut 20-21, TargetedAdvertisingOptOut 22-23.
  - usfl v1: SaleOptOut at bits 12-13, TargetedAdvertisingOptOut 14-15.
- **Entry point:** Google's design is one privacy-options entry point that shows the regional message, and Google sets no label.
  - California regulations allow "Your Privacy Choices" in place of "Do Not Sell or Share" (11 CCR §7015).
  - We show both "Privacy choices" and, in US regions, "Do not sell or share my personal information", as the brief asks.

## Reporting APIs for the daily routine
- **AdMob Reporting API v1:**
  - Requests: `accounts/{pub}/networkReport:generate` and `mediationReport:generate`. Times are in America/Los_Angeles only, and money is in micros.
  - Auth is an authenticated user only: OAuth with a desktop client, scope `admob.readonly`. An app "In production" for its own owner needs no verification.
  - Refresh tokens expire after 7 days while the consent screen is in "Testing".
  - Sources: https://developers.google.com/admob/api/v1/reference/rest/v1/accounts.networkReport/generate and https://developers.google.com/identity/protocols/oauth2
- **GA4 Data API:**
  - Request: `properties/{id}:runReport` with `cohortSpec`. The cohort dimension must be `firstSessionDate`.
  - Find the property id with `firebase.googleapis.com/v1beta1/projects/endless-mahjong-68b29/analyticsDetails`.
  - Auth: a service account added to the GA4 property as Viewer.
  - Data takes 24-48 h to process.
- **Crashlytics API v1alpha:** `projects.apps.reports` exposes `crashFreeUsersPercentage` per day.
  - Source: https://firebase.google.com/docs/reference/crashlytics/rest
- **Play Developer Reporting:** `crashRateMetricSet:query`, with days in America/Los_Angeles.
  - The service account needs "View app information" in Play Console, and the API must be enabled in its Cloud project.
- **Play reviews:** `reviews.list` covers the last 7 days, and only reviews with text.
- **Play installs:** CSVs in `gs://pubsite_prod_rev_<id>/stats/installs/`, 3-7 days late.
- **App Store Connect:**
  - `customerReviews`: works with the current key.
  - `salesReports`: needs the vendor number and a Sales/Finance/Admin key, and is ready about 08:00 Pacific.
  - Analytics Reports: one ONGOING request by an Admin key, with the first report after 1-2 days.
- **Meta Marketing API:** v26.0 is current. Insights at `level=ad&date_preset=yesterday` give spend, `actions[mobile_app_install]` and `cost_per_action_type`. A system user token with `ads_read` is needed.
