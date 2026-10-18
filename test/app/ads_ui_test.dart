import 'package:endless_mahjong/app/app.dart';
import 'package:endless_mahjong/app/screens/game_screen.dart';
import 'package:endless_mahjong/app/state/game_controller.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/core/daily.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/services/ads_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AppServices> pumpApp(WidgetTester t, {required SaveData data, required FakeAdsService ads, Size size = const Size(402, 874)}) async {
  t.view.physicalSize = size * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = AppServices.create(data: data, store: MemorySaveStore(), config: RemoteConfig.defaults(), ads: ads);
  await t.pumpWidget(MahjongApp(services: s, start: 'level:12'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 100));
  return s;
}

SaveData returning() => SaveData.fresh()
  ..tutorialDone = true
  ..level = 12
  ..firstOpenUtcMs = DateTime.now().toUtc().subtract(const Duration(days: 3)).millisecondsSinceEpoch;

/// A banner that arrives after the board is already on screen, like a real network banner.
class LateBannerAds extends FakeAdsService {
  bool loaded = false;
  bool privacy = false;
  int privacyOpened = 0;
  @override
  bool get bannerAvailable => loaded;
  @override
  Widget? bannerWidget(BuildContext context) => loaded ? const Text('Late ad') : null;
  void arrive() {
    loaded = true;
    notifyListeners();
  }

  @override
  bool get privacyChoicesRequired => privacy;
  @override
  Future<void> showPrivacyChoices() async => privacyOpened++;
}

void main() {
  testWidgets('ad_break_card_shows_before_the_interstitial_then_leaves', (t) async {
    final ads = FakeAdsService();
    final s = await pumpApp(t, data: returning(), ads: ads);
    await ads.start();
    expect(s.game.hasBoard, isTrue);
    expect(s.interstitials.due(12), isTrue);
    final gate = s.game.interstitialGate(12);
    await t.pump(); // a pushed route is offstage for its first frame
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Next board coming up'), findsOneWidget);
    expect(ads.interstitials, 0, reason: 'the card comes first');
    await t.pump(const Duration(milliseconds: 1500));
    await t.pump(const Duration(milliseconds: 400));
    await gate;
    expect(ads.interstitials, 1);
    expect(find.text('Next board coming up'), findsNothing);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('no_ad_break_when_policy_says_no', (t) async {
    final ads = FakeAdsService();
    final s = await pumpApp(t, data: returning()..level = 2, ads: ads);
    await ads.start();
    await s.game.interstitialGate(2); // level 2 is under the level-4 floor
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Next board coming up'), findsNothing);
    expect(ads.interstitials, 0);
  });

  testWidgets('banner_sits_on_its_own_shelf_away_from_the_buttons', (t) async {
    await pumpApp(t, data: returning(), ads: FakeAdsService(testBanner: true));
    final banner = t.getRect(find.text('Test ad'));
    final hint = t.getRect(find.text('Hint'));
    expect(banner.top - hint.bottom, greaterThanOrEqualTo(12));
    expect(t.takeException(), isNull);
  });

  testWidgets('streak_freeze_offer_only_with_a_streak', (t) async {
    final d = returning();
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    d.streak = StreakState(count: 3, lastDay: dayKey(yesterday), lastWinUtcMs: yesterday.toUtc().millisecondsSinceEpoch, freezes: 0, best: 3);
    t.view.physicalSize = const Size(402, 874) * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = AppServices.create(data: d, store: MemorySaveStore(), config: RemoteConfig.defaults(), ads: FakeAdsService());
    await t.pumpWidget(MahjongApp(services: s));
    await t.pump();
    expect(find.text('Protect your streak'), findsOneWidget);
    s.data.streak = StreakState.initial;
    s.game.restartBoard(); // any notify
    await t.pumpWidget(MahjongApp(services: AppServices.create(data: SaveData.fresh()..tutorialDone = true, store: MemorySaveStore(), config: RemoteConfig.defaults())));
    await t.pump();
    expect(find.text('Protect your streak'), findsNothing);
    expect(GameMode.values, isNotEmpty);
  });

  testWidgets('banner_shelf_appears_when_a_banner_loads_after_the_board', (t) async {
    final ads = LateBannerAds();
    await pumpApp(t, data: returning(), ads: ads);
    expect(find.text('Late ad'), findsNothing, reason: 'no empty slot while nothing has loaded');
    ads.arrive();
    await t.pump();
    expect(find.text('Late ad'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('privacy_choices_shows_only_where_the_law_asks', (t) async {
    for (final required in [false, true]) {
      final ads = LateBannerAds()..privacy = required;
      t.view.physicalSize = const Size(402, 874) * 3;
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final s = AppServices.create(data: returning(), store: MemorySaveStore(), config: RemoteConfig.defaults(), ads: ads);
      await t.pumpWidget(MahjongApp(services: s, start: 'settings'));
      await t.pump();
      // The list builds rows lazily: scroll to Terms, the row just above, before looking.
      await t.scrollUntilVisible(find.text('Terms of use'), 200, scrollable: find.byType(Scrollable).first);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await t.pump();
      final row = find.text('Privacy choices');
      expect(row, required ? findsOneWidget : findsNothing);
      if (required) {
        await t.tap(row);
        await t.pump();
        expect(ads.privacyOpened, 1);
      }
    }
  });
}
