import 'dart:async';

import 'package:flutter/material.dart';

import '../core/ad_policy.dart';

/// Result of a rewarded video request.
enum RewardResult { watched, failedGranted, cancelled }

/// The ads boundary (spec §6). [AdMobAdsService] in the apps; [FakeAdsService] in tests, screenshots and the
/// simulator harness, so the game, the confirm sheet and the policy are exercised end to end.
/// It notifies when the banner loads or goes, so the game reserves the shelf only while a real banner shows.
abstract class AdsService extends ChangeNotifier {
  bool get started;
  /// True while a banner is loaded and on screen; the game reserves space only then.
  bool get bannerAvailable;

  /// The banner itself (AdMob's AdWidget), sized by the shelf; null when there is none.
  Widget? bannerWidget(BuildContext context);
  Future<void> start();
  Future<bool> showInterstitial();
  /// Shows a rewarded video. Calls [RewardedTicket.markShown] the moment the ad is on screen, and shows nothing
  /// if the ticket has already expired (the player was granted the reward instead).
  Future<RewardResult> showRewarded(String placement, RewardedTicket ticket);
  void showBanner();
  void hideBanner();

  /// Whether the law asks for a "Privacy choices" entry (GDPR, US states). Known only after [start].
  bool get privacyChoicesRequired;
  /// Opens Google's privacy options form so the player can change their consent.
  Future<void> showPrivacyChoices();

  /// A US state privacy law applies here, so Settings also names the entry "Do not sell or share my personal
  /// information" (phase-2 brief 3D). Known only after [start].
  bool get usPrivacyRegion => false;

  /// Whether Google's form still has to ask for consent here (GDPR regions before an answer); null until known.
  bool? get consentRequired => false;

  /// Finds out [consentRequired] without showing anything (the form itself waits for the first won board, D7).
  Future<bool?> checkConsent() async => consentRequired;

  /// Bumped whenever consent may have changed (ads started, Privacy choices closed), so measurement re-reads it.
  int get consentEpoch => 0;

  /// The last few ads shown (network, format, ad unit, time), for "Report an ad" (Apple 2.5.18, spec §6).
  List<String> recentAds() => const [];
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

/// One rewarded request. The 5 s grace covers only the wait for the ad to appear, never the video itself.
class RewardedTicket {
  bool _shown = false, _expired = false;
  bool get shown => _shown;
  bool get expired => _expired;
  void markShown() => _shown = true;
}

/// Grants the reward when no ad has appeared within [timeout] (spec §6: a missing ad never costs the player).
/// Once an ad is on screen, the result waits for the player to finish or close it.
Future<RewardResult> rewardedWithTimeout(Future<RewardResult> Function(RewardedTicket ticket) show,
    {Duration timeout = const Duration(seconds: 5)}) {
  final ticket = RewardedTicket();
  final result = show(ticket);
  final Future<RewardResult> grace = Future<void>.delayed(timeout).then((_) {
    if (ticket.shown) return result;
    ticket._expired = true;
    return Future.value(RewardResult.failedGranted);
  });
  return Future.any([result, grace]);
}

class FakeAdsService extends AdsService {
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
  Future<RewardResult> showRewarded(String placement, RewardedTicket ticket) async {
    rewardeds++;
    ticket.markShown();
    await Future<void>.delayed(videoLength);
    return RewardResult.watched;
  }

  @override
  void showBanner() => bannerVisible = true;
  @override
  void hideBanner() => bannerVisible = false;
  @override
  bool get privacyChoicesRequired => false;
  @override
  Future<void> showPrivacyChoices() async {}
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
