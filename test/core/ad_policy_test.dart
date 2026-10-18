import 'package:endless_mahjong/core/ad_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const c = AdPolicyConfig.floors;
  final p = AdPolicy(c);

  bool may({
    Duration since = const Duration(minutes: 10),
    bool first = false,
    Duration? last,
    AdMoment m = AdMoment.nextBoardAfterWin,
    int level = 10,
    bool removed = false,
  }) =>
      p.mayShowInterstitial(
          sinceFirstSessionStart: since, isFirstSession: first, sinceLastInterstitial: last, moment: m, level: level, adsRemoved: removed);

  test('only_next_board_moment_allows', () {
    expect(may(), isTrue);
    for (final m in [AdMoment.boardStart, AdMoment.midBoard, AdMoment.resume, AdMoment.appOpen, AdMoment.dailyWin]) {
      expect(may(m: m), isFalse, reason: '$m');
    }
  });

  test('none_in_first_180s_of_first_session', () {
    expect(may(first: true, since: const Duration(seconds: 179)), isFalse);
    expect(may(first: true, since: const Duration(seconds: 180)), isTrue);
    expect(may(first: false, since: const Duration(seconds: 10)), isTrue);
  });

  test('gap_of_90s_enforced', () {
    expect(may(last: const Duration(seconds: 89)), isFalse);
    expect(may(last: const Duration(seconds: 90)), isTrue);
  });

  test('no_interstitial_before_level_floor', () {
    expect(may(level: c.noInterstitialBeforeLevel - 1), isFalse);
    expect(may(level: c.noInterstitialBeforeLevel), isTrue);
  });

  test('ads_removed_blocks_all', () {
    expect(may(removed: true), isFalse);
  });

  test('config_can_only_be_stricter_than_floors', () {
    final loose = AdPolicyConfig(minGapSeconds: 30, firstSessionDelaySeconds: 60, noInterstitialBeforeLevel: 1).clamped();
    expect(loose.minGapSeconds, 90);
    expect(loose.firstSessionDelaySeconds, 180);
    expect(loose.noInterstitialBeforeLevel, AdPolicyConfig.floors.noInterstitialBeforeLevel);
    final strict = AdPolicyConfig(minGapSeconds: 150, firstSessionDelaySeconds: 600, noInterstitialBeforeLevel: 8).clamped();
    expect(strict.minGapSeconds, 150);
    expect(strict.firstSessionDelaySeconds, 600);
    expect(strict.noInterstitialBeforeLevel, 8);
  });

  test('ten_minute_simulated_session_shows_about_three', () {
    // A returning player at level 20 clears a board every 150 s for 10 minutes.
    var shown = 0;
    Duration? sinceLast;
    for (var t = 150; t <= 600; t += 150) {
      final now = Duration(seconds: t);
      if (may(since: now, last: sinceLast == null ? null : now - sinceLast, level: 20)) {
        shown++;
        sinceLast = now;
      }
    }
    expect(shown, inInclusiveRange(3, 4));
  });

  group('allowances', () {
    test('allowances_match_spec', () {
      final a = BoardAllowances();
      expect(a.freeHints, 1);
      expect(a.rewardedHintsLeft, 3);
      expect(a.freeShuffles, 1);
      expect(a.freeUndos, 3);
      expect(a.continueAvailable, isTrue);
    });
    test('free_then_rewarded_then_none_for_hints', () {
      final a = BoardAllowances();
      expect(a.hintCost(), Cost.free);
      a.spendHint(Cost.free);
      for (var i = 0; i < 3; i++) {
        expect(a.hintCost(), Cost.rewarded);
        a.spendHint(Cost.rewarded);
      }
      expect(a.hintCost(), Cost.none);
    });
    test('shuffle_and_undo_free_then_rewarded', () {
      final a = BoardAllowances();
      a.spendShuffle(Cost.free);
      expect(a.shuffleCost(), Cost.rewarded);
      for (var i = 0; i < 3; i++) {
        expect(a.undoCost(), Cost.free);
        a.spendUndo(Cost.free);
      }
      expect(a.undoCost(), Cost.rewarded);
    });
    test('continue_once', () {
      final a = BoardAllowances();
      a.spendContinue();
      expect(a.continueAvailable, isFalse);
    });
    test('json_round_trip', () {
      final a = BoardAllowances()..spendHint(Cost.free)..spendUndo(Cost.free);
      final b = BoardAllowances.fromJson(a.toJson());
      expect(b.toJson(), a.toJson());
    });
  });
}
