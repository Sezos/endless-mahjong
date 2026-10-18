import 'dart:async';

import 'package:flutter/material.dart';

import '../core/rng.dart';
import '../core/solver.dart';
import 'app.dart';
import 'widgets/ads_ui.dart';

import '../core/daily.dart';
import 'screens/game_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'state/game_controller.dart';
import 'state/save_data.dart';

/// Opens one screen directly for screenshot and store-capture runs (`--dart-define=EM_START=<start>`).
/// Compiled out of normal builds: the start string is a compile-time constant and is empty there.
///
///   home, home-streak, tutorial, level:N, settings, themes, win, stuck, confirm, adbreak, ads
/// (ads: level 12 with the test banner; also pass --dart-define=EM_ADS=test)
class ScreenshotHarness {
  /// Screenshot runs use a fixed Thursday morning, so the week row and the streak always agree (on a Monday the
  /// row would show only today while the card says "4 days in a row"), and the time matches the 9:41 status bar.
  static DateTime clock() => DateTime(2026, 10, 22, 9, 41);

  /// Adjusts saved data before the app starts. Returns false when [start] is not a harness start.
  static bool prepare(String start, SaveData data, DateTime now) {
    if (start.isEmpty) return false;
    data.current = null;
    const theme = String.fromEnvironment('EM_THEME');
    if (theme.isNotEmpty) data.settings.themeId = theme;
    data.tutorialDone = start != 'tutorial';
    if (start.startsWith('level:')) data.level = int.tryParse(start.substring(6)) ?? 1;
    if (start == 'home-streak' || start == 'win' || start == 'ads') {
      final yesterday = now.subtract(const Duration(days: 1));
      data
        ..level = 12
        ..streak = StreakState(
            count: 4, lastDay: dayKey(yesterday), lastWinUtcMs: yesterday.toUtc().millisecondsSinceEpoch, freezes: 1, best: 6)
        ..dailyTimesMs.addAll({
          // Four days in a row ending yesterday, matching the streak count; yesterday's time is 4:21.
          for (var d = 1; d <= 4; d++) dayKey(now.subtract(Duration(days: d))): (4 * 60 + 12 + 9 * d) * 1000,
        });
    }
    return true;
  }

  static Widget home(String start) => switch (start) {
        'tutorial' => const GameScreen(mode: GameMode.tutorial),
        'settings' => const SettingsScreen(),
        'themes' => const ThemesScreen(),
        'win' || 'stuck' || 'confirm' || 'adbreak' => _SheetOver(start),
        'ads' => const GameScreen(mode: GameMode.level),
        _ when start.startsWith('level:') => const GameScreen(mode: GameMode.level),
        _ => const HomeScreen(),
      };
}

class _SheetOver extends StatefulWidget {
  final String which;
  const _SheetOver(this.which);
  @override
  State<_SheetOver> createState() => _SheetOverState();
}

class _SheetOverState extends State<_SheetOver> {
  @override
  void initState() {
    super.initState();
    // Real states, not staged ones: the game itself raises each sheet.
    Future<void>.delayed(const Duration(milliseconds: 1500), () async {
      if (!mounted) return;
      final c = AppScope.of(context).game;
      switch (widget.which) {
        case 'win':
          // Play the solver's moves to a real win; the win sheet follows, with a believable time.
          c.addPlayedTimeForScreenshot(const Duration(minutes: 3, seconds: 48));
          while (c.win == null && c.board != null && !c.board!.isCleared) {
            final p = bestHint(c.board!, totalBudget: 50000);
            if (p == null) break;
            c.tap(p.$1);
            c.tap(p.$2);
          }
        case 'stuck':
          // Random legal moves until no pair is open; the stuck sheet follows.
          final rng = Pcg32(7);
          for (var tries = 0; tries < 20 && !c.stuck; tries++) {
            while (c.board != null && !c.stuck && c.win == null) {
              final pairs = c.board!.matchablePairs();
              if (pairs.isEmpty) break;
              final (a, b) = pairs[rng.nextInt(pairs.length)];
              c.tap(a);
              c.tap(b);
            }
            if (!c.stuck) c.restartBoard();
          }
        case 'adbreak':
          await showAdBreak(context, () async {}, hold: true);
        default:
          // Spend the free hint, then ask for another: the video confirmation follows.
          await c.requestHint();
          await Future<void>.delayed(const Duration(milliseconds: 500));
          if (mounted) unawaited(c.requestHint());
      }
    });
  }

  @override
  Widget build(BuildContext context) => const GameScreen(mode: GameMode.level);
}
