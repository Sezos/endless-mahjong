import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../../core/ad_policy.dart';
import '../../core/board.dart';
import '../../core/daily.dart';
import '../../core/generator.dart';
import '../../core/geometry.dart';
import '../../core/layouts.dart';
import '../../core/progression.dart';
import '../../core/remote_config.dart';
import '../../core/rng.dart';
import '../../core/solver.dart';
import 'save_data.dart';

enum GameMode { tutorial, level, daily, weekly }

/// What a tap did. Matches, blocked taps and wins also show up as state changes (and their sounds play there).
enum TapOutcome { ignored, selected, deselected, matched, blocked }

enum BlockReason { covered, sides }

enum RewardedPlacement { hint, shuffle, undo, continueBoard, streakFreeze, themeTrial }

/// Analytics sink. The real one buffers until consent (services/analytics_service.dart).
abstract class Analytics {
  void log(String name, [Map<String, Object> params = const {}]);
}

class NullAnalytics implements Analytics {
  @override
  void log(String name, [Map<String, Object> params = const {}]) {}
}

/// What the player has bought. Read in the app layer only; core never sees it (spec §7).
class Entitlements {
  final bool adsRemoved, gold;
  const Entitlements({this.adsRemoved = false, this.gold = false});
  static const none = Entitlements();
}

/// Asks the player first, then shows a rewarded video; true when the reward should be granted.
typedef RewardedGate = Future<bool> Function(RewardedPlacement placement);

/// Offered an interstitial at the "Next board" moment; the ads service applies the policy.
typedef InterstitialGate = Future<void> Function(int level);

/// The fixed setup a board was dealt from; enough to rebuild its geometry exactly.
class BoardSetup {
  final GameMode mode;
  final int level, seed, tileTypes, tileCount;
  final TemplateId template;
  final Footprint footprint;
  final String? periodKey; // daily YYYY-MM-DD or weekly YYYY-Www

  const BoardSetup({
    required this.mode,
    required this.level,
    required this.seed,
    required this.tileTypes,
    required this.tileCount,
    required this.template,
    required this.footprint,
    this.periodKey,
  });

  Map<String, Object?> toJson() => {
        'mode': mode.name,
        'level': level,
        'seed': seed,
        'tileTypes': tileTypes,
        'tileCount': tileCount,
        'template': template.name,
        'footprint': [footprint.maxCols, footprint.maxRows, footprint.maxLayers],
        'periodKey': periodKey,
      };

  factory BoardSetup.fromJson(Map<String, Object?> j) {
    final f = (j['footprint'] as List).cast<int>();
    return BoardSetup(
      mode: GameMode.values.byName(j['mode'] as String),
      level: j['level'] as int,
      seed: j['seed'] as int,
      tileTypes: j['tileTypes'] as int,
      tileCount: j['tileCount'] as int,
      template: TemplateId.values.byName(j['template'] as String),
      footprint: Footprint(f[0], f[1], f[2]),
      periodKey: j['periodKey'] as String?,
    );
  }
}

class WinSummary {
  final GameMode mode;
  final int score, timeMs;
  final int? bestMs;
  final bool newBest;
  const WinSummary({required this.mode, required this.score, required this.timeMs, required this.bestMs, required this.newBest});
}

/// The tutorial board: small, fixed, six kinds of tile (spec §4.1).
const Footprint tutorialFootprint = Footprint(5, 4, 3);
const int tutorialTiles = 20, tutorialTypes = 6, tutorialSeed = 20261018;

/// Runs one board at a time: dealing, taps, helpers, stuck and win, timing and saving. Faces on the board are
/// *type indices* (0..types-1); the view maps them to classic or shape faces, so the style can change mid-board.
class GameController extends ChangeNotifier {
  final SaveData data;
  RemoteConfig config;
  final Analytics analytics;
  Entitlements Function() entitlements;
  RewardedGate rewardedGate;
  InterstitialGate interstitialGate;
  final Future<void> Function() persist;
  final DateTime Function() now;

  GameController({
    required this.data,
    required this.config,
    required this.persist,
    this.analytics = const _NoAnalytics(),
    Entitlements Function()? entitlements,
    RewardedGate? rewardedGate,
    InterstitialGate? interstitialGate,
    DateTime Function()? now,
  })  : entitlements = entitlements ?? (() => Entitlements.none),
        rewardedGate = rewardedGate ?? ((_) async => true),
        interstitialGate = interstitialGate ?? ((_) async {}),
        now = now ?? DateTime.now;

  BoardSetup? _setup;
  Board? _board;
  BoardAllowances _allowances = BoardAllowances();
  int? _selected;
  (int, BlockReason)? _blocked;
  (int, int)? _hint;
  WinSummary? _win;
  int _baseElapsedMs = 0;
  final Stopwatch _watch = Stopwatch();
  int _shuffles = 0, _hintsUsed = 0, _shufflesUsed = 0, _undosUsed = 0;
  bool _continueUsed = false;
  bool? _shufflePossible;
  bool _busy = false;
  int _version = 0; // bumps on every visible change; the board view repaints on it

  BoardSetup? get setup => _setup;
  Board? get board => _board;
  bool get hasBoard => _board != null;
  GameMode? get mode => _setup?.mode;
  int? get selected => _selected;
  (int, BlockReason)? get blocked => _blocked;
  (int, int)? get hintPair => _hint;
  WinSummary? get win => _win;
  BoardAllowances get allowances => _allowances;
  int get version => _version;
  bool get busy => _busy;
  Duration get elapsed => Duration(milliseconds: _baseElapsedMs + _watch.elapsedMilliseconds);

  /// Screenshot harness only: a store screenshot of a win shows a believable time, not the solver's 0:01.
  void addPlayedTimeForScreenshot(Duration d) => _baseElapsedMs += d.inMilliseconds;
  int get openPairs => _board?.openPairs() ?? 0;
  bool get stuck => _board != null && !_board!.isCleared && _board!.openPairs() == 0;
  bool get canUndo => _board?.canUndo ?? false;
  bool get continueAvailable => _allowances.continueAvailable && !_continueUsed;
  int get _nextShuffleSeed => seedFromString('shuffle:${_setup!.seed}:$_shuffles');
  int get _continueSeed => seedFromString('continue:${_setup!.seed}');

  /// Whether a shuffle exists for the tiles left (false when the last tiles are stacked).
  bool get shufflePossible => _shufflePossible ??= _board != null && !_board!.isCleared && canShuffle(_board!, _nextShuffleSeed);

  void _changed({bool save = true}) {
    _version++;
    _shufflePossible = null;
    notifyListeners();
    if (save) unawaited(_save());
  }

  // ---------------------------------------------------------------------------------------------------- setup

  /// Restores the saved board if there is one. Returns true when a board is ready.
  bool restore() {
    final snap = data.current;
    if (snap == null) return false;
    try {
      final setup = BoardSetup.fromJson((snap['setup'] as Map).cast<String, Object?>());
      final geometry = Geometry(buildLayout(setup.template, setup.tileCount, setup.footprint));
      _setup = setup;
      _board = Board.fromJson((snap['board'] as Map).cast<String, Object?>(), geometry);
      _allowances = BoardAllowances.fromJson((snap['allowances'] as Map).cast<String, Object?>());
      _baseElapsedMs = snap['elapsedMs'] as int;
      _shuffles = snap['shuffles'] as int;
      _hintsUsed = snap['hintsUsed'] as int;
      _shufflesUsed = snap['shufflesUsed'] as int;
      _undosUsed = snap['undosUsed'] as int;
      _continueUsed = snap['continueUsed'] as bool;
      _selected = null;
      _hint = null;
      _win = null;
      _watch.reset();
      _changed(save: false);
      return true;
    } catch (_) {
      data.current = null;
      return false;
    }
  }

  Map<String, Object?> _snapshot() => {
        'setup': _setup!.toJson(),
        'board': _board!.toJson(),
        'allowances': _allowances.toJson(),
        'elapsedMs': elapsed.inMilliseconds,
        'shuffles': _shuffles,
        'hintsUsed': _hintsUsed,
        'shufflesUsed': _shufflesUsed,
        'undosUsed': _undosUsed,
        'continueUsed': _continueUsed,
      };

  Future<void> _save() async {
    data.current = (_board == null || _win != null) ? null : _snapshot();
    await persist();
  }

  BoardSetup setupFor(GameMode mode, Footprint screenFootprint) {
    final today = now();
    switch (mode) {
      case GameMode.tutorial:
        return const BoardSetup(
            mode: GameMode.tutorial,
            level: 0,
            seed: tutorialSeed,
            tileTypes: tutorialTypes,
            tileCount: tutorialTiles,
            template: TemplateId.pyramid,
            footprint: tutorialFootprint);
      case GameMode.level:
        final spec = levelSpec(data.level, screenFootprint, config);
        return BoardSetup(
            mode: mode,
            level: data.level,
            seed: spec.seed,
            tileTypes: spec.tileTypes,
            tileCount: spec.tileCount,
            template: spec.template,
            footprint: screenFootprint);
      case GameMode.daily:
        final seed = dailySeed(today);
        return BoardSetup(
            mode: mode,
            level: data.level,
            seed: seed,
            tileTypes: dailyTypes,
            tileCount: dailyTiles,
            template: dailyTemplate(seed),
            footprint: squareFootprint,
            periodKey: dayKey(today));
      case GameMode.weekly:
        final seed = weeklySeed(today);
        return BoardSetup(
            mode: mode,
            level: data.level,
            seed: seed,
            tileTypes: weeklyTypes,
            tileCount: weeklyTiles,
            template: weeklyTemplate(seed),
            footprint: squareFootprint,
            periodKey: isoWeekKey(today));
    }
  }

  /// Deals a new board for [mode]. [screenFootprint] sizes level boards for this screen and tile size.
  void start(GameMode mode, Footprint screenFootprint) => _deal(setupFor(mode, screenFootprint));

  void _deal(BoardSetup s) {
    final types = List.generate(s.tileTypes, (i) => i);
    Deal d;
    var setup = s;
    try {
      d = deal(slots: buildLayout(s.template, s.tileCount, s.footprint), faceIds: types, seed: s.seed);
    } on DealFailed {
      // CI proves Pyramid always deals; keep the count if it fits, else Pyramid's capacity.
      final count = s.tileCount <= capacity(TemplateId.pyramid, s.footprint) ? s.tileCount : capacity(TemplateId.pyramid, s.footprint);
      setup = BoardSetup(
          mode: s.mode,
          level: s.level,
          seed: s.seed,
          tileTypes: s.tileTypes > count ~/ 2 ? count ~/ 2 : s.tileTypes,
          tileCount: count,
          template: TemplateId.pyramid,
          footprint: s.footprint,
          periodKey: s.periodKey);
      d = deal(slots: buildLayout(TemplateId.pyramid, count, s.footprint), faceIds: List.generate(setup.tileTypes, (i) => i), seed: s.seed);
    }
    _setup = setup;
    _board = d.board;
    final a = config.allowances;
    // Premium adds one free hint per board (D25). A hint only points at a real pair, so the board is unchanged.
    final premiumHint = entitlements().adsRemoved ? 1 : 0;
    _allowances = BoardAllowances(freeHints: a.freeHints + premiumHint, freeShuffles: a.freeShuffles, freeUndos: a.freeUndos);
    _selected = null;
    _blocked = null;
    _hint = null;
    _win = null;
    _baseElapsedMs = 0;
    _shuffles = 0;
    _hintsUsed = _shufflesUsed = _undosUsed = 0;
    _continueUsed = false;
    _watch
      ..reset()
      ..start();
    analytics.log('board_start', {
      'mode': setup.mode.name,
      'level': setup.level,
      'tiles': setup.tileCount,
      'template': setup.template.name,
    });
    _changed();
  }

  /// Same deal again, fresh helpers (spec §3.4: always free).
  void restartBoard() {
    final s = _setup;
    if (s == null) return;
    analytics.log('board_restart', {'mode': s.mode.name, 'level': s.level});
    _deal(s);
  }

  void pauseClock() => _watch.stop();
  void resumeClock() {
    if (_board != null && _win == null) _watch.start();
  }

  // ----------------------------------------------------------------------------------------------------- taps

  /// Handles a tap and says what it did, so the screen plays exactly one fitting sound and haptic.
  TapOutcome tap(int i) {
    final b = _board;
    if (b == null || _win != null || _busy || !b.isPresent(i)) return TapOutcome.ignored;
    _hint = null;
    _blocked = null;
    if (!b.isFree(i)) {
      _blocked = (i, b.geometry.isCovered(i, b.isPresent) ? BlockReason.covered : BlockReason.sides);
      _changed(save: false);
      return TapOutcome.blocked;
    }
    final s = _selected;
    final TapOutcome outcome;
    if (s == null) {
      _selected = i;
      outcome = TapOutcome.selected;
    } else if (s == i) {
      _selected = null;
      outcome = TapOutcome.deselected;
    } else if (b.canMatch(s, i)) {
      b.match(s, i);
      _selected = null;
      _afterMatch();
      outcome = TapOutcome.matched;
    } else {
      _selected = i;
      outcome = TapOutcome.selected;
    }
    _changed();
    return outcome;
  }

  /// Tutorial only: points at a real pair without spending a hint.
  void guideHint() {
    final b = _board;
    if (b == null || _setup?.mode != GameMode.tutorial) return;
    final pairs = b.matchablePairs();
    _hint = pairs.isEmpty ? null : pairs.first;
    _changed(save: false);
  }

  void clearBlocked() {
    if (_blocked == null) return;
    _blocked = null;
    _changed(save: false);
  }

  void _afterMatch() {
    final b = _board!;
    if (b.isCleared) {
      _finish();
      return;
    }
    if (data.settings.autoFinish && b.presentTiles.every(b.isFree)) {
      while (!b.isCleared) {
        final p = b.matchablePairs();
        if (p.isEmpty) break;
        b.match(p.first.$1, p.first.$2);
      }
      if (b.isCleared) _finish();
    }
    if (stuck) analytics.log('stuck', {'mode': _setup!.mode.name, 'remaining': b.remainingCount});
  }

  // -------------------------------------------------------------------------------------------------- helpers

  Cost hintCost() => entitlements().gold ? Cost.free : _allowances.hintCost();
  Cost shuffleCost() => entitlements().gold && _allowances.shuffleCost() == Cost.rewarded ? Cost.free : _allowances.shuffleCost();
  Cost undoCost() => entitlements().gold && _allowances.undoCost() == Cost.rewarded ? Cost.free : _allowances.undoCost();

  /// Asks for the video when the next use needs one; Gold skips the video (never the caps on board-changing helpers).
  Future<bool> _pay(Cost allowanceCost, RewardedPlacement p) async {
    if (allowanceCost == Cost.none) return false;
    if (allowanceCost == Cost.rewarded && !entitlements().gold) {
      analytics.log('rewarded_offer', {'placement': p.name});
      final ok = await rewardedGate(p);
      analytics.log(ok ? 'rewarded_grant' : 'rewarded_decline', {'placement': p.name});
      return ok;
    }
    return true;
  }

  Future<void> requestHint() async {
    final b = _board;
    if (b == null || _win != null || _busy || b.matchablePairs().isEmpty) return;
    final cost = _allowances.hintCost();
    final gold = entitlements().gold;
    if (!gold && !await _pay(cost, RewardedPlacement.hint)) return;
    if (!gold) _allowances.spendHint(cost);
    _hintsUsed++;
    _busy = true;
    notifyListeners();
    final copy = b.copy();
    (int, int)? pair;
    try {
      pair = await Isolate.run(() => bestHint(copy)).timeout(const Duration(milliseconds: 300));
    } catch (_) {
      pair = null;
    }
    _busy = false;
    pair ??= b.matchablePairs().first;
    _hint = pair;
    _selected = null;
    analytics.log('hint', {'mode': _setup!.mode.name, 'level': _setup!.level});
    _changed();
  }

  Future<void> requestShuffle() async {
    final b = _board;
    if (b == null || _win != null || _busy || !shufflePossible) return;
    final cost = _allowances.shuffleCost();
    if (!await _pay(cost == Cost.rewarded && entitlements().gold ? Cost.free : cost, RewardedPlacement.shuffle)) return;
    _allowances.spendShuffle(cost);
    final r = shuffle(b, _nextShuffleSeed);
    if (!r.possible) return;
    _shuffles++;
    _shufflesUsed++;
    _selected = null;
    _hint = null;
    analytics.log('shuffle', {'mode': _setup!.mode.name, 'level': _setup!.level});
    _changed();
  }

  Future<void> requestUndo() async {
    final b = _board;
    if (b == null || _win != null || _busy || !b.canUndo) return;
    final cost = _allowances.undoCost();
    if (!await _pay(cost == Cost.rewarded && entitlements().gold ? Cost.free : cost, RewardedPlacement.undo)) return;
    _allowances.spendUndo(cost);
    b.undo();
    _undosUsed++;
    _selected = null;
    _hint = null;
    analytics.log('undo', {'mode': _setup!.mode.name, 'level': _setup!.level});
    _changed();
  }

  /// Clears up to 6 tiles from the top and re-deals the rest. Once per board, only when truly stuck.
  Future<void> requestContinue() async {
    final b = _board;
    if (b == null || _win != null || _busy || !stuck || !continueAvailable) return;
    if (!await _pay(Cost.rewarded, RewardedPlacement.continueBoard)) return;
    _allowances.spendContinue();
    _continueUsed = true;
    final r = continueMove(b, _continueSeed);
    _selected = null;
    _hint = null;
    analytics.log('continue', {'mode': _setup!.mode.name, 'level': _setup!.level, 'removed': r.removed.length});
    if (r.cleared) {
      _finish();
    }
    _changed();
  }

  // ------------------------------------------------------------------------------------------------------ win

  void _finish() {
    _watch.stop();
    final s = _setup!;
    final b = _board!;
    final timeMs = elapsed.inMilliseconds;
    final pairs = b.geometry.length ~/ 2;
    final score = 10 * pairs + (_hintsUsed == 0 ? 100 : 0) + (_shufflesUsed == 0 ? 50 : 0);
    final key = switch (s.mode) {
      GameMode.daily => 'daily',
      GameMode.weekly => 'weekly',
      _ => 'tiles:${s.tileCount}',
    };
    final previousBest = data.bestTimesMs[key];
    final newBest = s.mode != GameMode.tutorial && (previousBest == null || timeMs < previousBest);
    if (newBest) data.bestTimesMs[key] = timeMs;
    final t = now();
    if (s.mode != GameMode.tutorial) data.wins++;
    switch (s.mode) {
      case GameMode.tutorial:
        data.tutorialDone = true;
        analytics.log('tutorial_done');
      case GameMode.level:
        data.level = s.level + 1;
      case GameMode.daily:
        data.dailyTimesMs[s.periodKey!] = timeMs;
        data.streak = recordDailyWin(data.streak, s.periodKey!, t.toUtc());
        analytics.log('streak_update', {'count': data.streak.count});
      case GameMode.weekly:
        data.weeklyDone.add(s.periodKey!);
    }
    _win = WinSummary(mode: s.mode, score: score, timeMs: timeMs, bestMs: newBest ? timeMs : previousBest, newBest: newBest);
    analytics.log(switch (s.mode) {
      GameMode.daily => 'daily_win',
      GameMode.weekly => 'weekly_win',
      _ => 'board_win',
    }, {
      'mode': s.mode.name,
      'level': s.level,
      'time_ms': timeMs,
      'hints': _hintsUsed,
      'shuffles': _shufflesUsed,
      'undos': _undosUsed,
      'continue': _continueUsed ? 1 : 0,
    });
  }

  /// After a level win: the interstitial moment (policy decides), then the next level's board.
  Future<void> nextBoard(Footprint screenFootprint) async {
    final s = _setup;
    if (s == null || _win == null) return;
    if (s.mode == GameMode.level) await interstitialGate(data.level);
    start(GameMode.level, screenFootprint);
  }

  /// Leaves a finished board (daily, weekly, tutorial) without starting another.
  void closeBoard() {
    _board = null;
    _setup = null;
    _win = null;
    _watch.stop();
    _changed();
  }

  // ---------------------------------------------------------------------------------------------- daily info

  String get todayKey => dayKey(now());
  bool get dailyDoneToday => data.dailyTimesMs.containsKey(todayKey);
  bool get weeklyDoneThisWeek => data.weeklyDone.contains(isoWeekKey(now()));

  /// The player's most recent daily time before today ("beat yesterday").
  int? get previousDailyMs {
    final keys = data.dailyTimesMs.keys.where((k) => k.compareTo(todayKey) < 0).toList()..sort();
    return keys.isEmpty ? null : data.dailyTimesMs[keys.last];
  }

  StreakState get streak => rollover(data.streak, todayKey, now().toUtc());

  /// A streak freeze by video. [gate] asks and plays it from the calling screen.
  Future<void> earnStreakFreeze([RewardedGate? gate]) async {
    if (data.streak.freezes >= maxFreezes) return;
    if (!await (gate ?? rewardedGate)(RewardedPlacement.streakFreeze)) return;
    data.streak = addFreeze(data.streak);
    _changed();
  }
}

class _NoAnalytics implements Analytics {
  const _NoAnalytics();
  @override
  void log(String name, [Map<String, Object> params = const {}]) {}
}
