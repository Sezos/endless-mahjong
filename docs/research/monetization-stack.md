# Monetization and measurement stack research

Endless Mahjong is a Flutter game for iOS and Android, aimed at US players aged 55+. It earns mainly from ads through AppLovin MAX. Paid acquisition will run on Meta Advantage+ app campaigns, Apple Ads (formerly Apple Search Ads), AppLovin AppDiscovery, and later Google App campaigns.

Researched on 18 October 2026. Every claim links to the page it came from. "Not verified" means I could not confirm the point on an official page. Prices and limits are copied from vendor pages and are not estimates.

Conventions:
- "pub.dev data" is taken from `https://pub.dev/api/packages/<name>` and `/score` on 18 Oct 2026, and from the published package sources.
- Vendor pages change without notice. Check the live page before signing anything.

---

## 1. MMP choice: AppsFlyer vs Adjust vs Singular

### 1.1 Free tiers at a glance

| | AppsFlyer | Adjust | Singular |
|---|---|---|---|
| Free plan name | **Zero**. New accounts start on a default "Welcome" plan and drop to Zero when it ends ([support](https://support.appsflyer.com/hc/en-us/articles/115000136303)) | **Base** ([pricing](https://www.adjust.com/pricing/)) | **Free** ([pricing](https://www.singular.net/pricing/)) |
| Free volume | Welcome plan: "12,000 free measured conversions or one year of access, whichever expires first" ([support](https://support.appsflyer.com/hc/en-us/articles/115000136303)) | "up to 1,500 monthly conversions for the first year" (18,000 per year). The FAQ says "up to 1,500 monthly attributions for up to 12 months" ([pricing](https://www.adjust.com/pricing/)) | "15,000 paid conversions", no credit card needed ([pricing](https://www.singular.net/pricing/)). **Whether that is per month, per year or lifetime is not stated: not verified.** |
| Paid attribution on the free plan? | **No.** Zero "Measures engagement only: clicks and impressions / Doesn't measure attribution" ([support](https://support.appsflyer.com/hc/en-us/articles/115000136303)). The pricing page says Zero is "Not suitable for apps with paid activities" ([pricing](https://www.appsflyer.com/pricing/)). Paid UA needs **Growth**: same 12K Welcome Package, then "$0.07 each" ([pricing](https://www.appsflyer.com/pricing/)) | Yes. Base gives "access to all features in our Core solution" ([pricing FAQ](https://www.adjust.com/pricing/)) | Yes. The Free plan lists "Best-in-class Mobile Attribution" ([pricing](https://www.singular.net/pricing/)) |
| After the free allowance | Growth at $0.07 per conversion ([pricing](https://www.appsflyer.com/pricing/)) | Core and Enterprise are "Contact us". No public price ([pricing](https://www.adjust.com/pricing/)) | Growth at $0.05 per conversion ([pricing](https://www.singular.net/pricing/)) |
| What counts as billable | Attributed installs, re-engagements and re-attributions. Organic conversions are free ([pricing FAQ](https://www.appsflyer.com/pricing/)) | Attributed conversions. Organic installs are unlimited ("Unlimited organic installs, impressions, and clicks") ([pricing](https://www.adjust.com/pricing/)) | "Paid conversions" ([pricing](https://www.singular.net/pricing/)). The exact definition is not verified. |
| Excluded from the free plan | Premium features: "API access, Protect360 – Fraud Protection Suite, Audiences … Data Locker". Only a 30-day trial of Raw Data API, API Analytics Suite and Custom Dashboards is included ([pricing FAQ](https://www.appsflyer.com/pricing/)). ROI360 (cost data plus in-app ad revenue) is a premium add-on billed per recorded dollar ([support](https://support.appsflyer.com/hc/en-us/articles/115000136303)) | "Growth Solutions are available as add-ons for additional purchase for Core and Enterprise clients". That list includes RevWorks (ad revenue), Fraud Prevention Suite and SpendWorks. Base support is English email only ([pricing](https://www.adjust.com/pricing/)) | Free shows ✗ for Ad Monetization Analytics, ETL, Data Governance, Audience Management, Cross-device and Web attribution in the comparison matrix ([pricing](https://www.singular.net/pricing/)) |

### 1.2 Feature checklist for this game

| Requirement | AppsFlyer | Adjust | Singular |
|---|---|---|---|
| **Cohort ROAS on the free tier** | The pricing page lists "Cohort and retention reports" but does not show which plan includes them (not verified per plan) ([pricing](https://www.appsflyer.com/pricing/)). ROAS also needs revenue and cost, and both come from **ROI360, a premium add-on** ([support](https://support.appsflyer.com/hc/en-us/articles/115000136303)). Result: not free in practice. | Base includes "Unlimited post-install KPI tracking (LTV, retention…)" and Datascape ([pricing](https://www.adjust.com/pricing/)). Ad revenue ROAS needs RevWorks, which Base cannot buy (see below). | Free column: "Flexible cohort reports, Up to 365d cohorts and LTV, ROAS on channels, campaigns, ad groups and ads, ROAS on creative assets, Retention reports" plus cost aggregation ([pricing](https://www.singular.net/pricing/)) |
| **Impression-level ad revenue from AppLovin MAX** | Supported, but the ROI360 ad revenue attribution guide is tagged **Premium** ([ROI360 guide](https://support.appsflyer.com/hc/en-us/articles/217490046-ROI360-guide-ad-revenue-attribution)). MAX setup is in Partner Integrations ([MAX config](https://support.appsflyer.com/hc/en-us/articles/360004707378-Applovin-MAX-ad-revenue-configuration)). | Supported (source `applovin_max_sdk`), but it is part of **RevWorks**: "available as an Adjust Growth Solution … contact sales" ([RevWorks](https://help.adjust.com/en/article/ad-revenue)). Growth Solutions are sold only to Core and Enterprise customers, so **Base cannot get it** ([pricing](https://www.adjust.com/pricing/)). | **The pricing page contradicts itself.** The Free card lists "Ad Mon reporting and attribution", but the matrix shows ✗ for Free and "Ad Revenue Attribution available as an add-on" for Growth and Enterprise ([pricing](https://www.singular.net/pricing/)). **Not verified. Get written confirmation before committing.** |
| **SKAdNetwork 4 / AdAttributionKit** | The Welcome Package includes "SKAdNetwork support" ([pricing FAQ](https://www.appsflyer.com/pricing/)). Apple Ads switched its postbacks to AdAttributionKit from iOS 26.2. AppsFlyer asks apps to send both SKAN and AAK postback copies ([bulletin](https://support.appsflyer.com/hc/en-us/articles/34395758837137-Bulletin-Apple-Ads-now-supports-SKAN-attribution)). | FAQ: "Every client has access to our robust iOS 14+ and SKAdNetwork solutions" at no charge ([pricing FAQ](https://www.adjust.com/pricing/)). The Flutter SDK exposes `updateSkanConversionValue(int, String coarseValue, bool lockWindow)`, a SKAN 4-style call (package source, adjust_sdk 5.8.0, `lib/adjust.dart`). AAK support is described only on Adjust's blog ([blog](https://www.adjust.com/blog/adattributionkit/)). **Not verified in Adjust's docs.** | Free lists "SKAdNetwork Attribution", "SKAdNetwork Cohort Prediction" and "Modeled SKAN analytics" ([pricing](https://www.singular.net/pricing/)). Singular documents how to send AAK postback copies ([AAK article](https://support.singular.net/hc/en-us/articles/4405749380379)). The Flutter SDK has `skanRegisterAppForAdNetworkAttribution()` and `skanUpdateConversionValue()` (package source). |
| **Raw data or API for a daily script** | Cohort API: `POST https://hq1.appsflyer.com/api/cohorts/v1/data/app/{app_id}` ([reference](https://dev.appsflyer.com/hc/reference/post_app-id)). The same reference covers the Aggregate Pull API v2 (Partners daily, Geo daily) and the Raw Data Pull API, including "Attributed ad revenue". **API access is a premium feature after the 30-day trial** ([pricing FAQ](https://www.appsflyer.com/pricing/)). | Report Service API: `GET https://automate.adjust.com/reports-service/csv_report`, with JSON, Parquet and pivot variants, authenticated by an API token ([RS API](https://dev.adjust.com/en/api/rs-api/), [CSV endpoint](https://dev.adjust.com/en/api/rs-api/csv/)). The pricing table lists "Unlimited Report Service API" and "Unlimited raw data access", and Base gets all Core features ([pricing](https://www.adjust.com/pricing/)). The per-tier checkmarks could not be read, so **Base access is not verified.** | Free matrix: "Device-level exports, Reporting API" ([pricing](https://www.singular.net/pricing/)). Reporting API: `POST https://api.singular.net/api/v2.0/create_async_report`, then poll report status to get a download URL. A separate `/api/cohort_metrics` endpoint lists cohort metrics ([reference](https://support.singular.net/hc/en-us/articles/360045245692)). The exact auth parameter name is not verified. |
| **Meta integration** | Yes ([Meta Ads setup](https://support.appsflyer.com/hc/en-us/articles/207033826)) | Yes, including AEM for MAI and MAE ([Set up Meta](https://help.adjust.com/en/article/facebook)) | Yes. Meta MMP covering the self-attributing API, AEM, SKAN and AMM row-level data ([Meta integration](https://support.singular.net/hc/en-us/articles/115003252706)) |
| **Apple Ads (Search Ads) integration** | Click-based attribution. "cost data via API (with an ROI360 subscription)" ([Apple Ads setup](https://support.appsflyer.com/hc/en-us/articles/213747963)) | "Apple Search Ads and Google Organic Tracking" is listed under attribution features ([pricing](https://www.adjust.com/pricing/)) | Self-attributing integration through AdServices ([Apple Ads](https://support.singular.net/hc/en-us/articles/115003234483)) |

### 1.3 Official Flutter SDKs (pub.dev data, 18 Oct 2026)

| | AppsFlyer | Adjust | Singular |
|---|---|---|---|
| Package | [`appsflyer_sdk`](https://pub.dev/packages/appsflyer_sdk) | [`adjust_sdk`](https://pub.dev/packages/adjust_sdk) | [`singular_flutter_sdk`](https://pub.dev/packages/singular_flutter_sdk) |
| Latest version | **7.0.2+2** (15 Sep 2026). The pub.dev API's `latest` field shows `7.0.2+2-rc1`, which is odd semver build metadata. Pin `7.0.2+2` | **5.8.0** (21 Aug 2026) | **1.9.1** (21 Sep 2026) |
| Verified publisher | **Yes**, `appsflyer.com` | No (repo [adjust/flutter_sdk](https://github.com/adjust/flutter_sdk)) | No (repo [singular-labs/Singular-Flutter-SDK](https://github.com/singular-labs/Singular-Flutter-SDK)) |
| pub points / 30-day downloads | 160/160, about 537k | 140/160, about 176k | 130/160, about 39k |

**Logging MAX ad revenue from Flutter.** All three take values from the `applovin_max` (4.6.4) `onAdRevenuePaidCallback` on each ad listener. That callback receives a `MaxAd` with `revenue`, `revenuePrecision`, `networkName`, `adUnitId` and `placement` (package source `applovin_max/lib/src/ad_classes.dart`). **`MaxAd` in 4.6.4 has no currency field.** MAX reports revenue in USD ([Revenue Reporting API](https://support.applovin.com/en/max/reporting-apis/revenue-reporting-api) states "Estimated revenue generated in USD"), so pass `'USD'`.

- **AppsFlyer** (verified in the 7.0.2+2 source, `lib/src/appsflyer_sdk.dart`): `appsflyerSdk.logAdRevenue(monetizationNetwork: ad.networkName, mediationNetwork: AFMediationNetwork.applovinMax, currencyIso4217Code: 'USD', revenue: ad.revenue, additionalParameters: {...})`.
- **Adjust** ([docs](https://dev.adjust.com/en/sdk/flutter/features/ad-revenue)): `final r = AdjustAdRevenue('applovin_max_sdk'); r.setRevenue(ad.revenue, 'USD'); r.adRevenueNetwork = ad.networkName; r.adRevenueUnit = ad.adUnitId; r.adRevenuePlacement = ad.placement; Adjust.trackAdRevenue(r);`. The docs say "extra setup steps in your Adjust dashboard" are needed, meaning RevWorks.
- **Singular** ([docs](https://support.singular.net/hc/en-us/articles/42359912535195-Flutter-SDK-Ad-Revenue-Tracking)): `Singular.adRevenue(SingularAdData('AppLovin', 'USD', ad.revenue));`. The 1.9.1 source signature is `static void adRevenue(SingularAdData? adData)`. **The doc's sample passes a plain `Map` and reads `ad.revenueCurrency`, which does not exist on `MaxAd` in applovin_max 4.6.4. Use `SingularAdData` instead.**

### 1.4 Recommendation: Singular

Singular is the only one of the three whose published free plan covers paid-media attribution, cohort ROAS, cost aggregation, SKAN and a Reporting API ([pricing](https://www.singular.net/pricing/)). It also has the lowest published price above the free allowance ($0.05 per conversion, against AppsFlyer's $0.07).

- **AppsFlyer** is the most polished Flutter integration (verified publisher, 160 points). But its free Zero plan does not measure attribution, and API access, ad revenue (ROI360) and Apple Ads cost are all premium ([support](https://support.appsflyer.com/hc/en-us/articles/115000136303), [pricing](https://www.appsflyer.com/pricing/)).
- **Adjust Base** ends after 12 months, and Base customers cannot buy RevWorks ([pricing](https://www.adjust.com/pricing/)).

Two conditions before integrating Singular:

1. Get written confirmation from Singular that MAX ad revenue attribution, and its use in cohort ROAS, is included on Free. If it is an add-on, get the price.
2. Confirm whether the 15,000-conversion allowance is monthly or lifetime.

If ad revenue turns out to be a paid add-on on every vendor, compare Singular Growth with that add-on against AppsFlyer Growth with ROI360, using real quotes.

---

## 2. Meta app events from Flutter

**Is there an official Meta SDK for Flutter in 2026?** No. Meta's App Events docs list only Android, iOS and Codeless App Events as ways to get started. Flutter does not appear ([Meta App Events](https://developers.facebook.com/docs/app-events/)).

**Most-used community package:** [`facebook_app_events`](https://pub.dev/packages/facebook_app_events).
- Version **0.31.0**, published 14 Oct 2026.
- Verified publisher `oddbit.id`, 160/160 pub points, about 227k downloads in 30 days, 346 likes (pub.dev data).
- It wraps Facebook SDK 18.x: Android `com.facebook.android:facebook-android-sdk:[18.0,19.0)` and iOS `FBSDKCoreKit ~> 18.0` (package source).
- Releases are frequent: 0.30.2 through 0.31.0 between Jul and Oct 2026. 0.31.0 added consent-gated `initializeSdk()` ([changelog](https://pub.dev/packages/facebook_app_events/changelog)).
- The older `flutter_facebook_sdk` was last published in 2021 and has 42 downloads in 30 days (pub.dev data). Avoid it.

**Can the MMP send events to Meta instead?** Yes. Singular is a Meta Mobile Measurement Partner ([Singular Meta integration](https://support.singular.net/hc/en-us/articles/115003252706)):
- Saving the Meta config "automatically tracks installs and sessions to Meta" (`mobile_app_install`, `fb_mobile_activate_app`).
- You map SDK events to Meta's predefined events.
- Ad revenue can be sent as `AdImpression` with value, but "Meta currently supports AdImpression revenue and optimization (VO) for Android apps only".
- For iOS AEM, "Receiving All Installs" and "Receiving All Events" are required, the app needs deep link support, and there is an extra "importing events" step in Meta.
- Meta re-enabled Advanced Mobile Measurement (row-level) data on 17 June 2025.
- Adjust warns against also mapping events through the MMP if the Facebook SDK is already sending them, because the data gets duplicated ([Adjust Meta setup](https://help.adjust.com/en/article/facebook)).

**What Meta requires for app campaign optimisation:**
- The app must be registered in the Meta App Dashboard. Its App ID is entered in the MMP ([Singular](https://support.singular.net/hc/en-us/articles/115003252706)).
- **iOS 14+ campaigns** use either **Aggregated Event Measurement or SKAdNetwork** as the attribution method. Each campaign has one optimization type, there is a limit of 24 campaigns per app, and each Advantage+ app campaign has one ad set ([Meta iOS 14 considerations](https://www.facebook.com/business/help/651033805513936)).
- AEM eligibility is checked per event in Events Manager under Datasets > Settings > "Check app eligibility" ([Meta AEM eligibility](https://www.facebook.com/business/help/617021863580582)).
- Through the Meta SDK, AEM also needs Universal Links and the delegate wiring ([Meta AEM dev guide](https://developers.facebook.com/docs/app-events/guides/aggregated-event-measurement/)).
- **Advantage+ app campaigns limit targeting.** Only OS, country and language can be set. Age defaults to 18+, and only the minimum age can be changed in Advertising settings. Interests and demographics cannot be targeted. A 90-day exclusion window applies ([Meta targeting](https://www.facebook.com/business/help/1153577308409919)).
- **For a 55+ audience, this means the age skew has to come from the creative and the optimisation event, not from targeting.** This is my inference from the targeting limits above.

**Recommended path:** send events through the MMP (Singular) to Meta, and do not ship the Facebook SDK at first. This gives one event pipeline and avoids double counting. If Events Manager reports iOS events as AEM-ineligible through the MMP, add `facebook_app_events` for iOS only and stop mapping the overlapping events through Singular.

---

## 3. Analytics and crash reporting

| | Firebase (Analytics + Crashlytics) | GameAnalytics |
|---|---|---|
| Cost | Analytics and Crashlytics are both "No-cost" on the Spark plan ([Firebase pricing](https://firebase.google.com/pricing)) | Free "No MAU cap". Pro is shown as "$29/mo, billed $348 yearly". PipelineIQ starts "From $499/mo" ([GA pricing](https://gameanalytics.com/pricing)). A fetch of the monthly view showed $49/mo, which I did not re-verify. |
| Flutter SDK | [`firebase_analytics`](https://pub.dev/packages/firebase_analytics) **13.0.0** and [`firebase_crashlytics`](https://pub.dev/packages/firebase_crashlytics) **6.0.0** (both 15 Oct 2026). Verified publisher `firebase.google.com`, 160/160, more than 2.2M downloads in 30 days each | [`gameanalytics_sdk`](https://pub.dev/packages/gameanalytics_sdk) **1.3.1** (19 May 2026). Verified publisher `gameanalytics.com`, 130/160, **364 downloads in 30 days** |
| D1/D3/D7 retention | GA4 Data API cohort report: `runReport` with `cohortSpec`, `cohortNthDay` and `cohortActiveUsers` ([Data API advanced](https://developers.google.com/analytics/devguides/reporting/data/v1/advanced)). Or SQL over the BigQuery export | Retention is built in for D1–D7, D14, D21, D28, D60 and D90, using classic (not rolling) UTC days ([GA glossary](https://docs.gameanalytics.com/gameintel/benchmarks/data-glossary)) |
| Crash-free rate | Crashlytics BigQuery export with "Include sessions" gives the Firebase sessions data used to calculate crash-free users and sessions (Example 1 in the docs) ([Crashlytics export](https://firebase.google.com/docs/crashlytics/bigquery-export)). I found no public REST endpoint for the crash-free metric (not verified) | The Free plan lists "Health: Errors" ([GA pricing](https://gameanalytics.com/pricing)). It is not documented as a native crash reporter with symbolication (not verified) |
| Daily-script API | **BigQuery export.** Analytics: "limited to 1 million events per day" on standard properties ([Firebase BQ export](https://firebase.google.com/docs/projects/bigquery-export), [GA4 help](https://support.google.com/analytics/answer/9358801)). Spark projects use the **BigQuery sandbox**: 10 GiB lifetime storage, 1 TiB of query processing per month, tables expire after 60 days, no streaming or DML ([sandbox](https://docs.cloud.google.com/bigquery/docs/sandbox)). Crashlytics streaming export is not available on Spark or sandbox ([Crashlytics export](https://firebase.google.com/docs/crashlytics/bigquery-export)). **GA Data API quotas** (standard property): 200,000 tokens per day, 40,000 per hour, 14,000 per project per property per hour, 10 concurrent requests ([quotas](https://developers.google.com/analytics/devguides/reporting/data/v1/quotas)) | **Metrics API**: base `https://metrics.gameanalytics.com/metrics/v1/...`, `X-API-Key` header ([API docs](https://apidocs.gameanalytics.com/metrics)). The pricing page places it under **PipelineIQ**, from $499/mo ([GA pricing](https://gameanalytics.com/pricing)). The API docs say it is "only available by subscribing to GameAnalytics Pro" ([API docs](https://apidocs.gameanalytics.com/metrics)). Either way, **it is not on the free plan** |

**Recommendation:** use Firebase Analytics for retention and Firebase Crashlytics for crash-free rate. Both are free with a first-party, verified Flutter SDK. The daily script can read retention from the GA4 Data API, which needs no BigQuery, and crash-free rate from the Crashlytics batch export with sessions in the BigQuery sandbox. The sandbox's 60-day table expiry is fine for a rolling daily job. Move to Blaze only if the 10 GiB sandbox storage or the 1M-events/day export cap becomes a problem. GameAnalytics' API is paid, and its Flutter SDK has very little adoption.

---

## 4. AppLovin MAX reporting API and payout terms

**Revenue Reporting API** ([docs](https://support.applovin.com/en/max/reporting-apis/revenue-reporting-api)):
- Endpoint: `GET https://r.applovin.com/maxReport`.
- Auth: `api_key` = your **Report Key**. A connector guide places it in the dashboard under Account > Report Key ([Nexla guide, third party](https://docs.nexla.com/user-guides/connectors/applovin_api)).
- Daily revenue by country, ad format and network: `columns=day,platform,application,country,ad_format,network,impressions,estimated_revenue,ecpm&start=YYYY-MM-DD&end=YYYY-MM-DD&format=csv`. Every one of those columns is in the official column table.
- `ad_format` values are documented as INTER, BANNER, REWARD.
- `estimated_revenue` and `ecpm` are estimated values in USD.
- Constraints:
  - The request window is the **last 45 days**.
  - `hour` is only available for the last 30 days.
  - Data from the last 1–2 hours may be incomplete.
  - `requests` cannot be combined with `network`.
  - Paginate with `limit` and `offset`.

**MAX payout** ([AppLovin payment FAQ](https://support.applovin.com/en/max/faq/faq-applovin-monetization-payment)):
- AppLovin pays only for revenue from **AppLovin's Ads Manager and AppLovin Exchange (ALX)**. Other mediated networks pay you directly. AppLovin impressions served through Google Open Bidding are paid by Google.
- **Terms: NET 15**, "on or around the 15th of the following month". **Minimum payout is $100** of accumulated earnings, rolled over until reached.
- Methods: ACH, wire, check, PayPal. Some methods may carry fees or higher minimums. Payments are handled through Tipalti, and a tax form is mandatory.

**AdMob payout** ([payment timeline](https://support.google.com/admob/answer/2772140?hl=en), [thresholds](https://support.google.com/admob/answer/2772208?hl=en)):
- The previous month's earnings are finalized on the **3rd**. Payment is issued **around the 21st** (about net 21), and moves to the next business day if the 21st falls on a weekend or holiday.
- Payment details must be changed by the **20th**, and the balance on the 20th must meet the threshold.
- USD thresholds: **payment $100**, payment-method selection $10, address (PIN) verification $10. There is no identity threshold ($0).

---

## 5. app-ads.txt: where to get each network's lines

Host the file at the root of the developer website shown in both store listings ([AppLovin](https://support.applovin.com/en/max/max-dashboard/account/iab-supply-chain-validation)).

| Network | Where the current lines come from |
|---|---|
| **AppLovin (MAX)** | Dashboard: **Account > General > App-ads.txt Info**. Also register the root domain under **Account > General > Basic Info**, because only one domain is allowed per MAX account in sellers.json. The Mediation Debugger checks your app-ads.txt from SDK 11.6.0 ([AppLovin guide](https://support.applovin.com/en/max/max-dashboard/account/iab-supply-chain-validation)). |
| **AdMob** | AdMob UI: **Apps > View all apps > app-ads.txt > How to set up app-ads.txt**. This gives a personalized snippet with your `pub-` ID ([AdMob help](https://support.google.com/admob/answer/9363762?hl=en)). Allow about 24 hours for verification. |
| **Meta Audience Network** | Use your **business ID, property ID or app ID** in a `facebook.com` line ([Meta help](https://www.facebook.com/business/help/718352112419262), [Meta dev docs](https://developers.facebook.com/documentation/audience-network/optimization/best-practices/authorized-sellers-app-ads)). The same file also serves as Meta's app-ownership check (see section 7). |
| **Unity Ads** | Monetization dashboard **Organization settings**: the "App-Ads URL" field shows the expected address, and "Show full list" gives the file contents to copy ([Unity docs](https://docs.unity.com/en-us/monetization/dashboard/app-ads-txt/set-up-app-ads-txt)). Unity says missing app-ads.txt significantly reduces banner demand ([Unity optimization](https://docs.unity.com/grow/en-us/ads/optimization/app-ads-txt)). |
| **Mintegral** | **No public official page with the lines was found (not verified).** Mintegral's docs sit behind the publisher login at [dev.mintegral.com](https://dev.mintegral.com/doc/index.html). Its [app-ads.txt blog post](https://www.mintegral.com/en/blog/how-app-ads-txt-can-help-fight-ad-fraud) did not render any lines. AppLovin's guidance is to "ask each of the ad networks … for the relevant lines" ([AppLovin](https://support.applovin.com/en/max/max-dashboard/account/iab-supply-chain-validation)). Get them from the Mintegral dashboard or your account manager. |

Do not copy the example IDs in AppLovin's doc (for example `mintegral.com, 19435, …`). They are illustrative.

---

## 6. Data safety (Play) and App Privacy (Apple) disclosures

Store rules: [Play Data safety](https://support.google.com/googleplay/android-developer/answer/10787469) and [Apple App Privacy details](https://developer.apple.com/app-store/app-privacy-details/). The developer must declare data collected by every bundled SDK.

| SDK | Google Play Data safety source | Apple App Privacy source |
|---|---|---|
| **AppLovin MAX SDK** | No SDK-specific mapping found. The Google Play SDK Index "View data safety guidance" link for `com.applovin:applovin-sdk` goes to [legal.applovin.com/privacy](https://legal.applovin.com/privacy/) ([SDK Index](https://play.google.com/sdks/details/com-applovin-applovin-sdk)). AppLovin tells publishers to "List AppLovin in your privacy policy as a third-party that collects data" ([MAX privacy](https://support.applovin.com/en/max/android/overview/privacy)). **No per-data-type table found (not verified).** | Same privacy policy. No dedicated App Privacy mapping found (not verified). |
| **AdMob** (Google Mobile Ads SDK) | [Play data disclosure](https://developers.google.com/admob/android/privacy/play-data-disclosure): IP address, user product interactions, diagnostics, and device or account identifiers, used for advertising, analytics and fraud prevention, encrypted in transit | [iOS data disclosure](https://developers.google.com/admob/ios/privacy/data-disclosure) (page exists; contents not reviewed) |
| **Meta Audience Network** | Meta's consolidated resource (July 2022) lists device identifiers, device attributes, and ad performance info ([Meta blog](https://developers.facebook.com/blog/post/2022/07/18/resources-for-completing-app-store-data-practice-questionnaires-apps-facebook-or-audience-network-sdk)). It is dated, so **check it for currency (not verified)** | Same resource |
| **Unity Ads** | [Unity Google data safety](https://docs.unity.com/en-us/monetization/privacy/developer-consent/google-data-safety): approximate location, personal identifiers, purchase history, page views and taps (inside ads only), app usage times (only if Acquire Optimization is on), app diagnostics, device IDs | [Unity Apple privacy survey](https://docs.unity.com/en-us/monetization/privacy/developer-consent/apple-privacy-survey) (page exists; contents not reviewed) |
| **Mintegral** | **No public official data-safety page found (not verified).** Privacy policy: [mintegral.com/en/privacy](https://www.mintegral.com/en/privacy). SDK docs require login ([dev.mintegral.com](https://dev.mintegral.com/doc/index.html)) | Same |
| **Singular** (recommended MMP) | [Singular: Google Play Data Safety guide](https://support.singular.net/hc/en-us/articles/5755762951835-Submitting-the-Google-Play-Data-Safety-Section-Form) | [Singular: App Privacy Details](https://support.singular.net/hc/en-us/articles/360053160271) and [privacy manifest FAQ](https://support.singular.net/hc/en-us/articles/24045392537243) |
| **Firebase** (Analytics, Crashlytics) | [Firebase Play data disclosure](https://firebase.google.com/docs/android/play-data-disclosure). Crashlytics: stack traces, app state, device metadata, Crashlytics installation UUID, plus custom keys and logs if used. For Analytics, the page refers you to the GA docs | [Firebase App Store data collection](https://firebase.google.com/docs/ios/app-store-data-collection) |

Action: before submitting, run the release build through each network's current page and through the MAX Mediation Debugger. Ask AppLovin and Mintegral support for written data-type lists, because neither publishes one openly.

---

## 7. Meta Audience Network bidding via MAX

Requirements, all from official pages:

1. **Bidding only.** "Audience Network exclusively uses bidding … You cannot manually set CPMs or waterfall positions" ([Meta quick start](https://developers.facebook.com/documentation/audience-network/quick-start)).
2. **The app must be live in the store.** Monetization Manager "cannot register a property for an unlisted app". Ship the first version without the Audience Network adapter if needed ([Meta quick start](https://developers.facebook.com/documentation/audience-network/quick-start)).
3. **A Meta Business Suite (Business Manager) account is required.** Monetization Manager cannot be used with a personal account alone ([Meta quick start](https://developers.facebook.com/documentation/audience-network/quick-start)).
4. **Property registration.** Create one property per app; iOS and Android can share a property. Each platform allows up to 4 Ad Spaces, with placements inside them. Enter the Meta Placement ID on each MAX ad unit (MAX > Manage > Ad Units) ([AppLovin network guide](https://support.applovin.com/en/max/mediated-network-guides/sdk-bidder-network-guides)).
5. **Payout info is required before any fill** ([AppLovin network guide](https://support.applovin.com/en/max/mediated-network-guides/sdk-bidder-network-guides)).
6. **App ownership verification.** Use app-ads.txt, or email verification for Android only. Store-listing URL changes can take "up to 7 days" to appear ([Meta help](https://www.facebook.com/business/help/718352112419262)).
7. **Policy review.** "within 72 hours". It may be followed by an "extended review" of "around 7 days", during which the app can earn up to $25 a day ([Meta app status](https://www.facebook.com/business/help/331129351478041)).
8. **Business verification:** none of the Meta or AppLovin pages I reviewed says it is required for Audience Network. **Not verified either way.**
9. For California users, implement Meta's Limited Data Use flag ([AppLovin network guide](https://support.applovin.com/en/max/mediated-network-guides/sdk-bidder-network-guides)).

**Timeline.** This is my estimate built from the documented durations above, not a Meta figure. Store launch is day 0. The website, app-ads.txt and store-listing update take 0–7 days. Review takes up to 72 hours, plus about 7 days if it goes to extended review. **Expect roughly 1–2.5 weeks from launch to full Audience Network demand.** The other MAX bidders (AppLovin, AdMob, Unity, Mintegral) can serve from day 0, so do not block launch on Meta.

---

## Recommended stack

**MMP: Singular (Free plan, then Growth at $0.05 per conversion).** Its published free plan is the only one of the three that covers paid-media attribution together with cohort ROAS, cost aggregation (Meta, Apple Ads, AppLovin), SKAN/AAK support, fraud prevention and a Reporting API for the daily script ([pricing](https://www.singular.net/pricing/)). AppsFlyer's Zero plan does not measure attribution, and it puts APIs, ad revenue and Apple Ads cost behind premium add-ons ([support](https://support.appsflyer.com/hc/en-us/articles/115000136303), [Apple Ads](https://support.appsflyer.com/hc/en-us/articles/213747963)). Adjust Base lasts 12 months and cannot add RevWorks ad revenue ([pricing](https://www.adjust.com/pricing/)). Singular's Flutter SDK (1.9.1) is not from a verified pub.dev publisher and scores 130/160. It is still Singular's official repo, and the ad-revenue call is a single `Singular.adRevenue(SingularAdData('AppLovin','USD', ad.revenue))`. Get written confirmation first that MAX ad revenue attribution is included on Free, because the pricing page contradicts itself on this, and ask whether the 15,000 conversions are monthly. If either answer is bad, get quotes for Singular Growth and AppsFlyer Growth with ROI360 before deciding.

**Analytics: Firebase Analytics (`firebase_analytics` 13.0.0).** It is free on Spark and has a first-party, verified Flutter SDK ([pricing](https://firebase.google.com/pricing)). D1/D3/D7 retention comes straight from the GA4 Data API cohort report (`cohortSpec` / `cohortActiveUsers`). That fits a daily script well within the 200,000 tokens-per-day quota and needs no BigQuery ([Data API](https://developers.google.com/analytics/devguides/reporting/data/v1/advanced), [quotas](https://developers.google.com/analytics/devguides/reporting/data/v1/quotas)). The raw-event BigQuery export through the free sandbox is there if deeper funnels are needed ([sandbox](https://docs.cloud.google.com/bigquery/docs/sandbox)). GameAnalytics' free dashboards are good, but its Metrics API is paid and its Flutter SDK is barely used ([GA pricing](https://gameanalytics.com/pricing)).

**Crash reporting: Firebase Crashlytics (`firebase_crashlytics` 6.0.0).** It is free on Spark and handles native and Dart crashes through the same verified FlutterFire suite. Crash-free users and sessions can be computed daily from the Crashlytics BigQuery batch export with "Include sessions" turned on, in the BigQuery sandbox. Streaming export is not needed ([Crashlytics export](https://firebase.google.com/docs/crashlytics/bigquery-export)). GameAnalytics "Health: Errors" is not documented as a full native crash reporter.

**Meta events path: Singular forwards events to Meta, with no Facebook SDK at launch.** There is no official Meta Flutter SDK ([Meta docs](https://developers.facebook.com/docs/app-events/)). Singular, as a Meta MMP, sends installs and app opens automatically and forwards mapped events. It covers iOS AEM, provided all installs and events are sent and deep links are set up, plus SKAN ([Singular Meta](https://support.singular.net/hc/en-us/articles/115003252706)). One pipeline means no double counting, which Adjust warns about when both SDK and MMP send the same events ([Adjust](https://help.adjust.com/en/article/facebook)). Optimise Advantage+ on a retention-quality event such as `fb_mobile_level_achieved` at a meaningful level, mapped from Singular. Ad-revenue value optimisation through `AdImpression` is Android-only per Singular. If Events Manager marks the iOS events AEM-ineligible through the MMP, add [`facebook_app_events`](https://pub.dev/packages/facebook_app_events) 0.31.0 (verified publisher, actively maintained) for iOS and remove the overlapping Singular mappings ([Meta AEM eligibility](https://www.facebook.com/business/help/617021863580582)).
