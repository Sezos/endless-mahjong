import 'package:endless_mahjong/app/app.dart';
import 'package:endless_mahjong/app/screens/game_screen.dart';
import 'package:endless_mahjong/app/screens/home_screen.dart';
import 'package:endless_mahjong/app/screens/settings_screen.dart';
import 'package:endless_mahjong/app/screens/sheets.dart';
import 'package:endless_mahjong/app/state/game_controller.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/app/widgets/board_view.dart';
import 'package:endless_mahjong/core/daily.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/services/ads_service.dart';
import 'package:endless_mahjong/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> loadFonts() async {
  final atkinson = FontLoader('Atkinson')
    ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Bold.ttf'));
  await atkinson.load();
  final cjk = FontLoader('ClassicTilesCJK')..addFont(rootBundle.load('assets/fonts/ClassicTiles-CJK.ttf'));
  await cjk.load();
}

Future<AppServices> pump(WidgetTester t, Widget Function() home, {Size size = const Size(375, 667), double textScale = 1.0, SaveData? data}) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final d = data ?? (SaveData.fresh()..tutorialDone = true);
  final s = AppServices.create(data: d, store: MemorySaveStore(), config: RemoteConfig.defaults());
  await t.pumpWidget(AppScope(
    services: s,
    child: MaterialApp(
      theme: ThemeData(fontFamily: 'Atkinson'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery.withClampedTextScaling(minScaleFactor: 1.0, maxScaleFactor: 2.0, child: child!),
      home: home(),
    ),
  ));
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
  return s;
}

void main() {
  setUpAll(loadFonts);

  for (final size in const [Size(375, 667), Size(667, 375), Size(402, 874), Size(1024, 1366), Size(1366, 1024)]) {
    for (final scale in const [1.0, 1.4]) {
      testWidgets('no_overflow_${size.width.toInt()}x${size.height.toInt()}_text_$scale', (t) async {
        await pump(t, () => const HomeScreen(), size: size, textScale: scale);
        expect(t.takeException(), isNull, reason: 'home');
        await pump(t, () => const GameScreen(mode: GameMode.level), size: size, textScale: scale);
        expect(t.takeException(), isNull, reason: 'game');
        await pump(t, () => const SettingsScreen(), size: size, textScale: scale);
        expect(t.takeException(), isNull, reason: 'settings');
      });
    }
  }

  testWidgets('board_tiles_stay_inside_the_board_area_in_both_orientations', (t) async {
    for (final size in const [Size(375, 667), Size(667, 375), Size(1024, 1366), Size(1366, 1024)]) {
      final s = await pump(t, () => const GameScreen(mode: GameMode.level), size: size);
      final view = find.byType(BoardView);
      final box = t.getRect(view);
      final board = s.game.board!;
      final m = BoardMetrics.fit(board.geometry, box.size);
      for (final i in board.presentTiles) {
        final r = m.face(board.geometry.slot(i)).shift(box.topLeft);
        expect(box.inflate(1).contains(r.topLeft) && box.inflate(1).contains(r.bottomRight), isTrue, reason: '$size tile $i');
      }
      if (size.width < 600 || size.height < 600) {
        expect(m.tileW, greaterThanOrEqualTo(size.width < size.height ? 44 : 34), reason: '$size tile width ${m.tileW}');
      }
    }
  });

  testWidgets('landscape_uses_side_rail_and_left_handed_swaps_it', (t) async {
    var s = await pump(t, () => const GameScreen(mode: GameMode.level), size: const Size(844, 390));
    final boardX = t.getRect(find.byType(BoardView)).center.dx;
    final hintX = t.getRect(find.text('Hint')).center.dx;
    expect(hintX, greaterThan(boardX));
    s = await pump(t, () => const GameScreen(mode: GameMode.level), size: const Size(844, 390),
        data: SaveData.fresh()
          ..tutorialDone = true
          ..settings.leftHanded = true);
    expect(t.getRect(find.text('Hint')).center.dx, lessThan(t.getRect(find.byType(BoardView)).center.dx));
    expect(s.data.settings.leftHanded, isTrue);
  });

  testWidgets('stuck_sheet_always_has_free_exit', (t) async {
    await pump(t, () => Builder(builder: (context) {
          return Scaffold(body: Center(child: FilledButton(
            onPressed: () => showStuckSheet(context, shufflePossible: false, continueAvailable: false),
            child: const Text('open'),
          )));
        }));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('stuckRestart')), findsOneWidget);
    expect(find.byKey(const Key('stuckShuffle')), findsNothing);
    expect(find.byKey(const Key('stuckContinue')), findsNothing);
  });

  testWidgets('rewarded_never_starts_without_confirmation', (t) async {
    final s = await pump(t, () => const GameScreen(mode: GameMode.level), size: const Size(402, 874));
    await t.pump(const Duration(milliseconds: 50));
    final ads = s.ads;
    // Spend the free hint, then ask again: the confirm sheet must appear before any video.
    await t.tap(find.text('Hint'));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Hint'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600)); // the hint keeps pulsing, so never pumpAndSettle here
    expect(find.byKey(const Key('watch')), findsOneWidget);
    expect((ads as FakeAdsService).rewardeds, 0);
    await t.tap(find.byKey(const Key('noThanks')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(ads.rewardeds, 0);
  });

  for (final size in const [Size(375, 667), Size(1024, 1366)]) {
    testWidgets('no_overflow_at_200_percent_text_${size.width.toInt()}', (t) async {
      // A returning player with a streak and one freeze: the fullest home card.
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final streaky = SaveData.fresh()
        ..tutorialDone = true
        ..streak = StreakState(count: 4, lastDay: dayKey(yesterday), lastWinUtcMs: yesterday.toUtc().millisecondsSinceEpoch, freezes: 1, best: 6);
      await pump(t, () => const HomeScreen(), size: size, textScale: 1.0, data: streaky);
      expect(t.takeException(), isNull, reason: 'home with streak');
      await pump(t, () => const HomeScreen(), size: size, textScale: 2.0, data: streaky);
      expect(t.takeException(), isNull, reason: 'home with streak at 200%');
      await pump(t, () => const HomeScreen(), size: size, textScale: 2.0);
      expect(t.takeException(), isNull, reason: 'home');
      await pump(t, () => const SettingsScreen(), size: size, textScale: 2.0);
      expect(t.takeException(), isNull, reason: 'settings');
      await pump(t, () => const ThemesScreen(), size: size, textScale: 2.0);
      expect(t.takeException(), isNull, reason: 'themes');
    });
  }

  testWidgets('home_shows_level_daily_weekly_and_streak', (t) async {
    await pump(t, () => const HomeScreen(), size: const Size(402, 874), data: SaveData.fresh()
      ..tutorialDone = true
      ..level = 12);
    expect(find.textContaining('Level 12'), findsOneWidget);
    expect(find.text("Today's board"), findsOneWidget);
    expect(find.text('Weekly board'), findsOneWidget);
    expect(find.text('No streak yet'), findsOneWidget);
  });

  testWidgets('matching_animates_and_settles_without_errors', (t) async {
    final s = await pump(t, () => const GameScreen(mode: GameMode.level), size: const Size(402, 874));
    await t.pump(const Duration(milliseconds: 50));
    final g = s.game;
    final before = g.board!.remainingCount;
    final (a, b) = g.board!.matchablePairs().first;
    final box = t.getRect(find.byType(BoardView));
    final m = BoardMetrics.fit(g.board!.geometry, box.size);
    await t.tapAt(m.face(g.board!.geometry.slot(a)).center + box.topLeft);
    await t.pump(const Duration(milliseconds: 50));
    expect(g.selected, a);
    await t.tapAt(m.face(g.board!.geometry.slot(b)).center + box.topLeft);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 60)); // the matched pair floats away
    }
    expect(g.board!.remainingCount, before - 2);
    expect(t.takeException(), isNull);
  });

  testWidgets('stuck_sheet_appears_when_no_pairs_are_open', (t) async {
    final s = await pump(t, () => const GameScreen(mode: GameMode.level), size: const Size(402, 874));
    await t.pump(const Duration(milliseconds: 50));
    final c = s.game;
    // Random legal moves until stuck (restart and retry if a board clears).
    var seed = 1;
    for (var tries = 0; tries < 30 && !c.stuck; tries++) {
      while (!c.stuck && c.win == null && c.board!.matchablePairs().isNotEmpty) {
        final pairs = c.board!.matchablePairs();
        final (a, b) = pairs[(seed = (seed * 1103515245 + 12345) & 0x7fffffff) % pairs.length];
        c.tap(a);
        c.tap(b);
      }
      if (!c.stuck) c.restartBoard();
    }
    expect(c.stuck, isTrue);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('stuckRestart')), findsOneWidget);
  });
}
