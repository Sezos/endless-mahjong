import 'dart:async';

import '../core/ad_policy.dart';

/// Result of a rewarded video request.
enum RewardResult { watched, failedGranted, cancelled }

/// The ads boundary (spec §6). The MAX implementation arrives with the AppLovin keys (Task 15); until then
/// [FakeAdsService] stands in, so the game, the confirm sheet and the policy are exercised end to end.
abstract class AdsService {
  bool get started;
  /// True while a banner is loaded and on screen; the game reserves space only then.
  bool get bannerAvailable;
  Future<void> start();
  Future<bool> showInterstitial();
  Future<RewardResult> showRewarded(String placement);
  void showBanner();
  void hideBanner();
}

/// Applies [AdPolicy] with the session facts the policy needs and nothing else.
class InterstitialScheduler {
  final AdsService ads;
  AdPolicy policy;
  final DateTime sessionStart;
  final bool isFirstSession;
  final bool Function() adsRemoved;
  final DateTime Function() now;
  DateTime? _last;

  InterstitialScheduler({
    required this.ads,
    required this.policy,
    required this.sessionStart,
    required this.isFirstSession,
    required this.adsRemoved,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  Future<void> atNextBoard(int level) async {
    final t = now();
    final ok = policy.mayShowInterstitial(
      sinceFirstSessionStart: t.difference(sessionStart),
      isFirstSession: isFirstSession,
      sinceLastInterstitial: _last == null ? null : t.difference(_last!),
      moment: AdMoment.nextBoardAfterWin,
      level: level,
      adsRemoved: adsRemoved(),
    );
    if (!ok || !ads.started) return;
    if (await ads.showInterstitial()) _last = now();
  }
}

/// Grants the reward when no ad arrives within [timeout] (spec §6: a missing ad never costs the player).
Future<RewardResult> rewardedWithTimeout(Future<RewardResult> Function() show, {Duration timeout = const Duration(seconds: 5)}) async {
  try {
    return await show().timeout(timeout);
  } on TimeoutException {
    return RewardResult.failedGranted;
  }
}

class FakeAdsService implements AdsService {
  bool _started = false;
  final Duration videoLength;
  int interstitials = 0, rewardeds = 0;
  bool bannerVisible = false;
  FakeAdsService({this.videoLength = const Duration(milliseconds: 600)});

  @override
  bool get started => _started;
  @override
  bool get bannerAvailable => false; // the fake never draws one
  @override
  Future<void> start() async => _started = true;
  @override
  Future<bool> showInterstitial() async {
    interstitials++;
    return true;
  }

  @override
  Future<RewardResult> showRewarded(String placement) async {
    rewardeds++;
    await Future<void>.delayed(videoLength);
    return RewardResult.watched;
  }

  @override
  void showBanner() => bannerVisible = true;
  @override
  void hideBanner() => bannerVisible = false;
}
