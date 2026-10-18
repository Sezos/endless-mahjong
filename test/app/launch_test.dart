import 'package:endless_mahjong/app/app.dart';
import 'package:endless_mahjong/app/screens/game_screen.dart';
import 'package:endless_mahjong/app/state/game_controller.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/core/daily.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/services/ads_service.dart';
import 'package:endless_mahjong/services/launch_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AppServices> pump(WidgetTester t, SaveData data) async {
  t.view.physicalSize = const Size(402, 874) * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = AppServices.create(data: data, store: MemorySaveStore(), config: RemoteConfig.defaults(), ads: FakeAdsService(),
      now: () => DateTime(2026, 11, 4, 9));
  await t.pumpWidget(MahjongApp(services: s));
  await t.pump(const Duration(milliseconds: 200));
  return s;
}

void main() {
  test('only_daily_links_count', () {
    expect(LaunchActions.isDaily(Uri.parse('endlessmahjong://daily?homeWidget')), isTrue);
    expect(LaunchActions.isDaily(Uri.parse('endlessmahjong://other?homeWidget')), isFalse);
    expect(LaunchActions.isDaily(null), isFalse);
  });

  testWidgets('a_reminder_or_widget_tap_opens_todays_board', (t) async {
    final s = await pump(t, SaveData.fresh()..tutorialDone = true);
    s.openTodaysBoard();
    await t.pump(); // a pushed route is offstage for its first frame
    await t.pump(const Duration(milliseconds: 400));
    final game = t.widget<GameScreen>(find.byType(GameScreen));
    expect(game.mode, GameMode.daily);
  });

  testWidgets('no_jump_before_the_tutorial_or_once_today_is_done', (t) async {
    final fresh = await pump(t, SaveData.fresh());
    fresh.openTodaysBoard();
    await t.pump(const Duration(milliseconds: 400));
    expect(t.widget<GameScreen>(find.byType(GameScreen)).mode, GameMode.tutorial);

    final done = await pump(t, SaveData.fresh()
      ..tutorialDone = true
      ..dailyTimesMs[dayKey(DateTime(2026, 11, 4))] = 200000);
    done.openTodaysBoard();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(GameScreen), findsNothing, reason: 'today is done: stay on the home screen');
  });
}
