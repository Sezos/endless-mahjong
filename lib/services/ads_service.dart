import 'dart:async';

import 'package:flutter/material.dart';

import '../core/ad_policy.dart';

/// Result of a rewarded video request.
enum RewardResult { watched, failedGranted, cancelled }

/// The ads boundary (spec §6). The AdMob implementation (D19) arrives with the AdMob app IDs (Task 15); until then
/// [FakeAdsService] stands in, so the game, the confirm sheet and the policy are exercised end to end.
abstract class AdsService {
  bool get started;
  /// True while a banner is loaded and on screen; the game reserves space only then.
  bool get bannerAvailable;

  /// The banner itself (AdMob's AdWidget), sized by the shelf; null when there is none.
  Widget? bannerWidget(BuildContext context);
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

  /// Whether the policy allows an interstitial at this "Next board" tap.
  bool due(int level) {
    final t = now();
    return ads.started &&
        policy.mayShowInterstitial(
          sinceFirstSessionStart: t.difference(sessionStart),
          isFirstSession: isFirstSession,
          sinceLastInterstitial: _last == null ? null : t.difference(_last!),
          moment: AdMoment.nextBoardAfterWin,
          level: level,
          adsRemoved: adsRemoved(),
        );
  }

  /// Shows the interstitial and records when, for the 90 s gap.
  Future<bool> show() async {
    final shown = await ads.showInterstitial();
    if (shown) _last = now();
    return shown;
  }

  Future<void> atNextBoard(int level) async {
    if (due(level)) await show();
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
  /// Screenshot and layout runs draw a neutral test banner so the shelf can be seen.
  final bool testBanner;
  int interstitials = 0, rewardeds = 0;
  bool bannerVisible = false;
  FakeAdsService({this.videoLength = const Duration(milliseconds: 600), this.testBanner = false});

  @override
  bool get started => _started || testBanner;
  @override
  bool get bannerAvailable => testBanner;
  @override
  Widget? bannerWidget(BuildContext context) => testBanner ? const _TestBanner() : null;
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

class _TestBanner extends StatelessWidget {
  const _TestBanner();
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: const Color(0xFFE9EEF2), border: Border.all(color: const Color(0xFFB8C2CC))),
        alignment: Alignment.center,
        child: const Text('Test ad', style: TextStyle(fontSize: 16, color: Color(0xFF55606B))),
      );
}
