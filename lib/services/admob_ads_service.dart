import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'admob_ids.dart';
import 'ads_service.dart';
import 'privacy_signals.dart';

/// One paid impression, kept for "Report an ad" and handed to measurement (spec §6, D19).
class PaidImpression {
  final String format, adUnit, network, currency, precision;
  final double valueMicros;
  final DateTime at;
  const PaidImpression(this.format, this.adUnit, this.network, this.valueMicros, this.currency, this.precision, this.at);
}

/// AdMob mediation (decisions D19). Started only after the first board is won (D7): consent first, then the SDK.
/// Real units only in a build made with --dart-define=EM_ADS=live; everything else requests Google's test ads.
class AdMobAdsService extends AdsService {
  static const bool live = String.fromEnvironment('EM_ADS') == 'live';
  final void Function(PaidImpression)? onPaid;
  AdMobAdsService({this.onPaid});

  /// G-rated ads only, and every request tagged not child-directed and not under the age of consent: the app is
  /// rated 4+/Everyone for an adult audience (phase-2 brief 3D). 9.1.0's replacement, `ageRestrictedTreatment`,
  /// can only say "child", "teen" or nothing, so the explicit "no" tags stay until the plugin offers one.
  static final requestConfiguration = RequestConfiguration(
    maxAdContentRating: MaxAdContentRating.g,
    // ignore: deprecated_member_use
    tagForChildDirectedTreatment: TagForChildDirectedTreatment.no,
    // ignore: deprecated_member_use
    tagForUnderAgeOfConsent: TagForUnderAgeOfConsent.no,
  );

  AdUnits get _units => Platform.isIOS ? (live ? liveIos : testIos) : (live ? liveAndroid : testAndroid);

  bool _started = false, _starting = false, _canRequest = false, _privacyRequired = false, _bannerWanted = true, _us = false;
  bool? _consentRequired;
  int _consentEpoch = 0;
  BannerAd? _banner;
  bool _bannerLoaded = false;
  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  Completer<RewardedAd?>? _rewardedLoading;
  final List<PaidImpression> recent = [];

  @override
  bool get started => _started;
  @override
  bool get bannerAvailable => _bannerLoaded && _bannerWanted;
  @override
  bool get privacyChoicesRequired => _privacyRequired;
  @override
  bool get usPrivacyRegion => _us;
  @override
  bool? get consentRequired => _consentRequired;
  @override
  int get consentEpoch => _consentEpoch;

  @override
  Future<bool?> checkConsent() async {
    final done = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => done.complete(true),
      (error) {
        debugPrint('ads: consent check: ${error.message}');
        done.complete(false);
      },
    );
    if (!await done.future) return _consentRequired;
    // Only what measurement needs: the Settings entries appear once ads start after the first win (D7), because
    // closing the privacy form starts ads.
    await _readConsent(entries: false);
    notifyListeners();
    return _consentRequired;
  }

  /// What the form decided: whether it still has to ask, whether Settings needs the entries, and the US region.
  Future<void> _readConsent({bool entries = true}) async {
    try {
      _consentRequired = await ConsentInformation.instance.getConsentStatus() == ConsentStatus.required;
      if (entries) {
        _privacyRequired =
            await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() == PrivacyOptionsRequirementStatus.required;
      }
      final signals = await PrivacySignals.read();
      // Google writes the GPP keys once a US player has seen its notice; before that, an entry that is required
      // outside GDPR can only be the US one.
      _us = signals.us.usRegulated || (_privacyRequired && !signals.gdprApplies);
    } catch (e) {
      debugPrint('ads: consent state: $e');
    }
    _consentEpoch++;
  }

  @override
  Widget? bannerWidget(BuildContext context) => bannerAvailable ? AdWidget(ad: _banner!) : null;

  @override
  Future<void> start() async {
    if (_started || _starting) return;
    _starting = true;
    try {
      await _gatherConsent();
      _canRequest = await ConsentInformation.instance.canRequestAds();
      await _readConsent();
      if (_canRequest) {
        await MobileAds.instance.initialize();
        await MobileAds.instance.updateRequestConfiguration(requestConfiguration);
        _started = true;
        _loadBanner();
        _loadInterstitial();
        _loadRewarded();
      }
    } catch (e) {
      debugPrint('ads: start failed: $e');
    } finally {
      _starting = false;
      notifyListeners();
    }
  }

  /// Google UMP: refresh what the law needs here, then show the form only when it is required.
  Future<void> _gatherConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error != null) debugPrint('ads: consent form: ${error.message}');
        if (!done.isCompleted) done.complete();
      }),
      (error) {
        debugPrint('ads: consent update: ${error.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  @override
  Future<void> showPrivacyChoices() async {
    final done = Completer<void>();
    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) debugPrint('ads: privacy options: ${error.message}');
      if (!done.isCompleted) done.complete();
    });
    await done.future;
    final could = _canRequest;
    _canRequest = await ConsentInformation.instance.canRequestAds();
    await _readConsent();
    if (!could && _canRequest && !_started) await start();
    notifyListeners();
  }

  void _paid(String format, Ad ad, double micros, PrecisionType precision, String currency) {
    final impression = PaidImpression(format, ad.adUnitId, ad.responseInfo?.loadedAdapterResponseInfo?.adSourceName ?? 'unknown',
        micros, currency, precision.name, DateTime.now());
    recent.add(impression);
    if (recent.length > 5) recent.removeAt(0);
    onPaid?.call(impression);
  }

  AdSize get _bannerSize {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final shortest = view.physicalSize.shortestSide / view.devicePixelRatio;
    return shortest >= 600 ? AdSize.leaderboard : AdSize.banner; // the shelf is 728×90 on tablets, 320×50 on phones
  }

  void _loadBanner() {
    if (!_canRequest) return;
    final ad = BannerAd(
      adUnitId: _units.banner,
      size: _bannerSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          _bannerLoaded = true;
          notifyListeners();
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          _banner = null;
          _bannerLoaded = false;
          notifyListeners();
          Future<void>.delayed(const Duration(seconds: 60), _loadBanner); // quietly try again; no empty slot meanwhile
        },
        onPaidEvent: (ad, micros, precision, currency) => _paid('banner', ad, micros, precision, currency),
      ),
    );
    _banner = ad;
    ad.load();
  }

  void _loadInterstitial() {
    if (!_canRequest) return;
    InterstitialAd.load(
      adUnitId: _units.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          ad.onPaidEvent = (ad, micros, precision, currency) => _paid('interstitial', ad, micros, precision, currency);
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) => Future<void>.delayed(const Duration(seconds: 60), _loadInterstitial),
      ),
    );
  }

  void _loadRewarded() {
    if (!_canRequest || _rewardedLoading != null) return;
    final loading = _rewardedLoading = Completer<RewardedAd?>();
    RewardedAd.load(
      adUnitId: _units.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          ad.onPaidEvent = (ad, micros, precision, currency) => _paid('rewarded', ad, micros, precision, currency);
          _rewarded = ad;
          _rewardedLoading = null;
          loading.complete(ad);
        },
        onAdFailedToLoad: (error) {
          _rewardedLoading = null;
          loading.complete(null);
        },
      ),
    );
  }

  @override
  Future<bool> showInterstitial() async {
    final ad = _interstitial;
    if (!_started || ad == null) {
      _loadInterstitial();
      return false;
    }
    _interstitial = null;
    final closed = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete(false);
      },
    );
    await ad.show();
    final shown = await closed.future;
    _loadInterstitial();
    return shown;
  }

  /// The caller wraps this in [rewardedWithTimeout]: an ad that has not appeared within 5 s grants the reward,
  /// and then this shows nothing (the loaded ad is kept for next time).
  @override
  Future<RewardResult> showRewarded(String placement, RewardedTicket ticket) async {
    if (!_started) return RewardResult.failedGranted;
    var ad = _rewarded;
    if (ad == null) {
      _loadRewarded();
      ad = await _rewardedLoading?.future;
      if (ad == null) return RewardResult.failedGranted;
    }
    if (ticket.expired) return RewardResult.failedGranted;
    _rewarded = null;
    var earned = false;
    final closed = Completer<RewardResult>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => ticket.markShown(),
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete(earned ? RewardResult.watched : RewardResult.cancelled);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete(RewardResult.failedGranted);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    final result = await closed.future;
    _loadRewarded();
    return result;
  }

  @override
  List<String> recentAds() => [
        for (final i in recent.reversed) '${i.at.toUtc().toIso8601String()}  ${i.format}  ${i.network}  ${i.adUnit}',
      ];

  @override
  void showBanner() {
    _bannerWanted = true;
    notifyListeners();
  }

  @override
  void hideBanner() {
    _bannerWanted = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _banner?.dispose();
    _interstitial?.dispose();
    _rewarded?.dispose();
    super.dispose();
  }
}
