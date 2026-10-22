import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'app/screenshot_harness.dart';
import 'app/state/save_data.dart';
import 'core/remote_config.dart';
import 'firebase_options.dart';
import 'services/admob_ads_service.dart';
import 'services/analytics_service.dart';
import 'services/launch_actions.dart';
import 'services/measurement_service.dart';
import 'services/privacy_signals.dart';
import 'services/purchase_service.dart';
import 'services/remote_config_service.dart';
import 'services/reminder_service.dart';
import 'services/review_service.dart';
import 'services/widget_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  final store = PrefsSaveStore();
  final data = SaveData.decode(await store.read());
  // Screenshot and store-capture runs open one screen directly (lib/app/screenshot_harness.dart).
  const start = String.fromEnvironment('EM_START');
  final DateTime Function()? clock = start.isEmpty ? null : ScreenshotHarness.clock;
  ScreenshotHarness.prepare(start, data, (clock ?? DateTime.now)());
  // Real ads (AdMob, D19) except in screenshot runs and EM_ADS=test, which draw the neutral test banner.
  const adsMode = String.fromEnvironment('EM_ADS');
  final useAdMob = start.isEmpty && adsMode != 'test' && adsMode != 'off';
  // Firebase (D15) in the real app only: crash handlers now, collection only after consent (D7).
  FirebaseAnalyticsSink? analytics;
  if (useAdMob) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      analytics = FirebaseAnalyticsSink();
    } catch (e) {
      debugPrint('firebase: $e');
    }
  }
  // Attribution (Singular, D15): inert without the SDK key; see Measurement for when it may start.
  final measurement = useAdMob ? Measurement(SingularAttribution()) : null;
  final ads = useAdMob
      ? AdMobAdsService(onPaid: (p) {
          analytics?.adImpression(p);
          measurement?.adImpression(p);
        })
      : null;
  // Remote tuning: the last good copy from the site (else bundled defaults); a fresh copy is fetched in the
  // background for the next launch, so nothing changes mid-session.
  final remote = RemoteConfigService();
  final config = useAdMob ? await remote.cachedOrDefaults() : RemoteConfig.defaults();
  if (useAdMob) unawaited(remote.refresh());
  final sinks = [?analytics, ?measurement];
  final services = AppServices.create(
      data: data, store: store, config: config, ads: ads, analytics: sinks.isEmpty ? null : TeeAnalytics(sinks), now: clock);
  // Consent is gathered when ads start (after the first won board); measurement switches on at the same moment.
  if (ads != null && analytics != null) {
    final sink = analytics;
    void onAds() {
      if (ads.started) sink.enable();
    }
    ads.addListener(onAds);
  }
  services.game.restore();
  if (useAdMob) {
    services.reminder = ReminderService();
    services.review = ReviewService();
    services.purchases = PurchaseService(data: data, save: services.save)..init();
    services.widget = WidgetService();
    unawaited(LaunchActions(services).init()); // reminder and widget taps open today's board
    services.refreshOutside(); // the widget's day and streak; the reminder week's text and today's skip
  }
  runApp(MahjongApp(services: services, start: start));
  // Ads and consent wait for the first won board (D7); after that, every launch starts them once the UI is up.
  if (useAdMob && data.tutorialDone) WidgetsBinding.instance.addPostFrameCallback((_) => services.ads.start());
  // Attribution starts at launch where no consent is needed (a silent check, no form), and re-reads the consent
  // whenever it may have changed: ads starting after the first win, or Privacy choices closing.
  if (ads != null && measurement != null) {
    var epoch = -1;
    Future<void> refresh() async {
      if (ads.consentEpoch == epoch) return;
      epoch = ads.consentEpoch;
      measurement.update(consentRequired: ads.consentRequired, signals: await PrivacySignals.read());
    }
    ads.addListener(() => unawaited(refresh()));
    unawaited(ads.checkConsent().then((_) => refresh()));
  }
}
