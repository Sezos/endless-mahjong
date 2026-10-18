import 'package:endless_mahjong/app/app.dart';
import 'package:endless_mahjong/app/screens/game_screen.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/services/ads_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AppServices> openThemes(WidgetTester t, SaveData data) async {
  t.view.physicalSize = const Size(402, 874) * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = AppServices.create(data: data, store: MemorySaveStore(), config: RemoteConfig.defaults(), ads: FakeAdsService()..start());
  await t.pumpWidget(MahjongApp(services: s, start: 'themes'));
  await t.pump(const Duration(milliseconds: 300));
  return s;
}

SaveData player() => SaveData.fresh()
  ..tutorialDone = true
  ..level = 8
  ..firstOpenUtcMs = 0;

void main() {
  testWidgets('premium_theme_offers_a_one_board_try_with_a_video', (t) async {
    final s = await openThemes(t, player());
    final autumn = find.text('Autumn', skipOffstage: false);
    await t.ensureVisible(autumn);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(autumn);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Autumn is part of Premium'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 400));
    await t.ensureVisible(find.byKey(const Key('tryTheme')));
    await t.tap(find.byKey(const Key('tryTheme')));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await t.ensureVisible(find.byKey(const Key('watch')));
    await t.tap(find.byKey(const Key('watch')));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(s.trialThemeId, 'autumn');
    expect(s.boardThemeId, 'autumn');
    expect(find.byType(GameScreen), findsOneWidget);
    expect(s.data.settings.themeId, 'garden', reason: 'a try lasts one board; the chosen theme is unchanged');
    await t.pump(const Duration(seconds: 6)); // the 5 s "no ad" grace timer
  });

  testWidgets('premium_owners_choose_any_theme', (t) async {
    final s = await openThemes(t, player()..premium = true);
    final autumn = find.text('Autumn', skipOffstage: false);
    await t.ensureVisible(autumn);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(autumn);
    await t.pump(const Duration(milliseconds: 300));
    expect(s.data.settings.themeId, 'autumn');
    expect(s.entitlements.adsRemoved, isTrue);
  });
}
