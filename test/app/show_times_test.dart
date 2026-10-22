import 'package:endless_mahjong/app/app.dart';
import 'package:endless_mahjong/app/screenshot_harness.dart';
import 'package:endless_mahjong/app/screens/home_screen.dart';
import 'package:endless_mahjong/app/screens/progress_screen.dart';
import 'package:endless_mahjong/app/screens/settings_screen.dart';
import 'package:endless_mahjong/app/screens/sheets.dart';
import 'package:endless_mahjong/app/state/game_controller.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/app/state/settings.dart';
import 'package:endless_mahjong/core/daily.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Phase-2 brief rule 2.9: the store says "no countdown"; the time a board took is shown only after it is
// finished, and a player can switch every time display off. Screenshots and ad clips are captured with it off.

Future<AppServices> pumpScreen(WidgetTester t, Widget Function() home, SaveData d) async {
  t.view.physicalSize = const Size(402, 874) * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = AppServices.create(data: d, store: MemorySaveStore(), config: RemoteConfig.defaults());
  await t.pumpWidget(AppScope(
    services: s,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home(),
    ),
  ));
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
  return s;
}

SaveData withYesterday({required bool showTimes}) {
  final d = SaveData.fresh()..tutorialDone = true;
  d.settings.showTimes = showTimes;
  d.dailyTimesMs[dayKey(DateTime.now().subtract(const Duration(days: 1)))] = 261000;
  d.bestTimesMs['daily'] = 200000;
  return d;
}

void main() {
  test('show_times_is_on_by_default_and_persists', () {
    expect(Settings().showTimes, isTrue);
    final off = Settings()..showTimes = false;
    expect(Settings.fromJson(off.toJson()).showTimes, isFalse);
    expect(Settings.fromJson(const {}).showTimes, isTrue, reason: 'saves from 1.0.0 keep showing times');
  });

  for (final showTimes in [true, false]) {
    testWidgets('win_sheet_time_and_new_best_follow_the_setting_$showTimes', (t) async {
      await pumpScreen(t, () => Builder(builder: (context) {
            return Scaffold(body: Center(child: FilledButton(
              onPressed: () => showWinSheet(context, const WinSummary(mode: GameMode.level, score: 580, timeMs: 229000, bestMs: 229000, newBest: true),
                  GameMode.level, nextLevel: 13, showTimes: showTimes),
              child: const Text('open'),
            )));
          }), SaveData.fresh());
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('3:49'), showTimes ? findsOneWidget : findsNothing);
      expect(find.text('Time'), showTimes ? findsOneWidget : findsNothing);
      expect(find.text('New best!'), showTimes ? findsOneWidget : findsNothing);
      if (!showTimes) expect(find.text('13'), findsOneWidget, reason: 'the next level takes the place of the time');
    });

    testWidgets('home_yesterday_time_follows_the_setting_$showTimes', (t) async {
      await pumpScreen(t, () => const HomeScreen(), withYesterday(showTimes: showTimes));
      expect(find.textContaining('4:21'), showTimes ? findsOneWidget : findsNothing);
    });

    testWidgets('progress_best_times_follow_the_setting_$showTimes', (t) async {
      await pumpScreen(t, () => const ProgressScreen(), withYesterday(showTimes: showTimes));
      await t.scrollUntilVisible(find.text('Boards won').hitTestable(), 100, scrollable: find.byType(Scrollable).first);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await t.pump();
      expect(find.text('Best times'), showTimes ? findsOneWidget : findsNothing);
      expect(find.textContaining('3:20'), showTimes ? findsOneWidget : findsNothing);
    });
  }

  test('store_and_ad_captures_never_show_a_time', () {
    final d = SaveData.fresh();
    expect(ScreenshotHarness.prepare('win', d, ScreenshotHarness.clock()), isTrue);
    expect(d.settings.showTimes, isFalse);
    final demo = SaveData.fresh();
    ScreenshotHarness.prepare('demo-hint:9', demo, ScreenshotHarness.clock());
    expect(demo.settings.showTimes, isFalse);
  });

  testWidgets('settings_has_a_show_my_times_switch', (t) async {
    final s = await pumpScreen(t, () => const SettingsScreen(), SaveData.fresh()..tutorialDone = true);
    final row = find.text('Show my times');
    await t.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(row);
    await t.pump();
    await t.tap(row);
    await t.pump();
    expect(s.data.settings.showTimes, isFalse);
  });
}
