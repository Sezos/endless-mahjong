import 'package:endless_mahjong/app/state/game_controller.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/core/ad_policy.dart';
import 'package:endless_mahjong/core/layouts.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/core/solver.dart';
import 'package:flutter_test/flutter_test.dart';

class Recorder implements Analytics {
  final events = <String>[];
  @override
  void log(String name, [Map<String, Object> params = const {}]) => events.add(name);
}

const phone = Footprint(7, 8);

GameController make({SaveData? data, MemorySaveStore? store, RewardedGate? gate, Entitlements ent = Entitlements.none, Recorder? rec}) {
  final d = data ?? SaveData.fresh();
  final s = store ?? MemorySaveStore();
  return GameController(
    data: d,
    config: RemoteConfig.defaults(),
    persist: () => s.write(d.encode()),
    analytics: rec ?? Recorder(),
    entitlements: () => ent,
    rewardedGate: gate,
    now: () => DateTime(2026, 10, 18, 9),
  );
}

/// Plays the best available pair until the board is cleared or stuck (at most [max] matches).
void playPairs(GameController c, [int max = 1000]) {
  for (var k = 0; k < max; k++) {
    final b = c.board!;
    if (b.isCleared || c.win != null) return;
    final p = b.matchablePairs();
    if (p.isEmpty) return;
    c.tap(p.first.$1);
    c.tap(p.first.$2);
  }
}

/// Plays the solver's preferred pair each move: reaches a win on dealt boards.
void playToWin(GameController c) {
  while (c.win == null && !c.board!.isCleared) {
    final p = bestHint(c.board!, totalBudget: 50000);
    if (p == null) break;
    c.tap(p.$1);
    c.tap(p.$2);
  }
}

void main() {
  test('tap_matches_two_free_same_face', () {
    final c = make()..start(GameMode.level, phone);
    final before = c.board!.remainingCount;
    final (a, b) = c.board!.matchablePairs().first;
    c.tap(a);
    expect(c.selected, a);
    c.tap(b);
    expect(c.board!.remainingCount, before - 2);
    expect(c.selected, isNull);
  });

  test('tap_selected_again_deselects', () {
    final c = make()..start(GameMode.level, phone);
    final a = c.board!.freeTiles().first;
    c.tap(a);
    c.tap(a);
    expect(c.selected, isNull);
  });

  test('blocked_tap_reports_reason', () {
    final c = make()..start(GameMode.level, phone);
    final b = c.board!;
    final blocked = b.presentTiles.firstWhere((i) => !b.isFree(i));
    c.tap(blocked);
    expect(c.blocked?.$1, blocked);
    expect(c.selected, isNull);
  });

  test('each_tap_reports_one_outcome_for_one_sound', () {
    final c = make()..start(GameMode.level, phone);
    final b = c.board!;
    final (x, y) = b.matchablePairs().first;
    expect(c.tap(x), TapOutcome.selected);
    expect(c.tap(x), TapOutcome.deselected, reason: 'tapping the same tile twice puts it down');
    expect(c.tap(x), TapOutcome.selected);
    expect(c.tap(y), TapOutcome.matched, reason: 'a match plays the chime, not a click as well');
    final blocked = b.presentTiles.firstWhere((i) => !b.isFree(i));
    expect(c.tap(blocked), TapOutcome.blocked);
    expect(c.tap(x), TapOutcome.ignored, reason: 'a removed tile does nothing');
  });

  test('premium_gets_one_extra_free_hint_per_board', () {
    final plain = make()..start(GameMode.level, phone);
    final premium = make(ent: const Entitlements(adsRemoved: true))..start(GameMode.level, phone);
    expect(premium.allowances.freeHints, plain.allowances.freeHints + 1);
    expect(premium.allowances.freeShuffles, plain.allowances.freeShuffles, reason: 'only hints change');
  });

  test('open_pairs_matches_board', () {
    final c = make()..start(GameMode.level, phone);
    expect(c.openPairs, c.board!.openPairs());
  });

  test('rewarded_helper_requires_confirmation', () async {
    var asked = 0;
    final c = make(gate: (_) async {
      asked++;
      return false;
    })
      ..start(GameMode.level, phone);
    await c.requestHint(); // free one
    expect(c.hintPair, isNotNull);
    final hintsLeft = c.allowances.rewardedHintsLeft;
    await c.requestHint(); // needs a video; player says no
    expect(asked, 1);
    expect(c.allowances.rewardedHintsLeft, hintsLeft);
  });

  test('gold_has_unlimited_hints_without_videos', () async {
    var asked = 0;
    final c = make(
        gate: (_) async {
          asked++;
          return true;
        },
        ent: const Entitlements(gold: true))
      ..start(GameMode.level, phone);
    for (var k = 0; k < 6; k++) {
      await c.requestHint();
    }
    expect(asked, 0);
    expect(c.hintPair, isNotNull);
  });

  test('restart_board_is_free_and_same_deal', () {
    final c = make()..start(GameMode.level, phone);
    final first = c.board!.toJson();
    playPairs(c, 3);
    c.restartBoard();
    expect(c.board!.toJson(), first);
  });

  test('win_records_score_time_best_and_advances_level', () {
    final d = SaveData.fresh();
    final c = make(data: d)..start(GameMode.level, phone);
    playToWin(c);
    expect(c.win, isNotNull);
    expect(d.level, 2);
    expect(c.win!.score, greaterThan(0));
    expect(d.bestTimesMs.isNotEmpty, isTrue);
    expect(d.current, isNull);
  });

  test('continue_once_then_unavailable', () async {
    final c = make()..start(GameMode.level, phone);
    // Greedy play strands most boards; try a few deals until one is stuck.
    for (var tries = 0; tries < 30 && !c.stuck; tries++) {
      playPairs(c);
      if (!c.stuck) {
        c.data.level++;
        c.start(GameMode.level, phone);
      }
    }
    expect(c.stuck, isTrue, reason: 'no stuck state reached in 30 boards');
    await c.requestContinue();
    expect(c.continueAvailable, isFalse);
    expect(c.board!.isCleared || c.openPairs >= 1, isTrue);
  });

  test('resumes_in_progress_board_exactly', () async {
    final store = MemorySaveStore();
    final d = SaveData.fresh();
    final c = make(data: d, store: store)..start(GameMode.level, phone);
    playPairs(c, 4);
    await c.requestHint();
    await Future<void>.delayed(Duration.zero);
    final board = c.board!.toJson();
    final allowances = c.allowances.toJson();
    final restoredData = SaveData.decode(store.value);
    final c2 = make(data: restoredData, store: store);
    expect(c2.restore(), isTrue);
    expect(c2.board!.toJson(), board);
    expect(c2.allowances.toJson(), allowances);
    expect(c2.setup!.seed, c.setup!.seed);
    expect(c2.elapsed.inMilliseconds, greaterThanOrEqualTo(0));
  });

  test('shuffle_seed_derives_from_board_seed_and_shuffle_index', () async {
    final a = make()..start(GameMode.level, phone);
    final b = make()..start(GameMode.level, phone);
    expect(a.shufflePossible, isTrue);
    await a.requestShuffle();
    await b.requestShuffle();
    expect(a.board!.toJson(), b.board!.toJson());
  });

  test('analytics_events_emitted_for_each_action', () async {
    final rec = Recorder();
    final c = make(rec: rec)..start(GameMode.level, phone);
    final (x, y) = c.board!.matchablePairs().first;
    c.tap(x);
    c.tap(y);
    await c.requestHint();
    await c.requestUndo();
    expect(rec.events, containsAll(['board_start', 'hint', 'undo']));
  });

  test('daily_win_updates_streak', () {
    final d = SaveData.fresh();
    final c = make(data: d)..start(GameMode.daily, phone);
    expect(c.setup!.footprint, squareFootprint);
    playToWin(c);
    expect(c.win, isNotNull);
    expect(d.streak.count, 1);
    expect(c.dailyDoneToday, isTrue);
  });

  test('daily_board_is_the_same_for_any_screen', () {
    final a = make()..start(GameMode.daily, phone);
    final b = make()..start(GameMode.daily, const Footprint(11, 5));
    expect(a.board!.toJson(), b.board!.toJson());
  });

  test('tutorial_board_is_small_and_fixed', () {
    final c = make()..start(GameMode.tutorial, phone);
    expect(c.board!.remainingCount, tutorialTiles);
    final again = make()..start(GameMode.tutorial, phone);
    expect(c.board!.toJson(), again.board!.toJson());
  });

  test('save_round_trip_and_bad_save_starts_fresh', () {
    final d = SaveData.fresh()..level = 7;
    expect(SaveData.decode(d.encode()).level, 7);
    expect(SaveData.decode('{broken').level, 1);
    expect(SaveData.decode('{"version": 99}').level, 1);
  });

  test('costs_follow_allowances', () {
    final c = make()..start(GameMode.level, phone);
    expect(c.hintCost(), Cost.free);
    expect(c.undoCost(), Cost.free);
  });
}
