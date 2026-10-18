import 'package:endless_mahjong/app/app.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/services/ads_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Landscape screens rendered as images (the simulator cannot be rotated from scripts): a layout reference
/// and a regression check. Update after an intended change: flutter test --update-goldens test/app/landscape_render_test.dart
Future<void> _fonts() async {
  final a = FontLoader('Atkinson')
    ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Bold.ttf'));
  await a.load();
  final c = FontLoader('ClassicTilesCJK')..addFont(rootBundle.load('assets/fonts/ClassicTiles-CJK.ttf'));
  await c.load();
}

Future<void> render(WidgetTester t, Size size, String start, String name, {bool leftHanded = false}) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final data = SaveData.fresh()
    ..tutorialDone = true
    ..level = 12
    ..firstOpenUtcMs = 0
    ..settings.leftHanded = leftHanded;
  // A fixed clock: the home screen's week row depends on the day (the goldens were drawn on Sunday 18 Oct 2026).
  final s = AppServices.create(
      data: data, store: MemorySaveStore(), config: RemoteConfig.defaults(), ads: FakeAdsService(testBanner: true),
      now: () => DateTime(2026, 10, 18, 9));
  await t.pumpWidget(MahjongApp(services: s, start: start));
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 300));
  expect(t.takeException(), isNull);
  await expectLater(find.byType(MahjongApp), matchesGoldenFile('../goldens/screens/$name.png'));
}

void main() {
  setUpAll(_fonts);
  testWidgets('phone_landscape_game', (t) => render(t, const Size(844, 390), 'level:12', 'phone_landscape_game'));
  testWidgets('phone_landscape_game_left_handed', (t) => render(t, const Size(844, 390), 'level:12', 'phone_landscape_game_left', leftHanded: true));
  testWidgets('tablet_landscape_game', (t) => render(t, const Size(1366, 1024), 'level:12', 'tablet_landscape_game'));
  testWidgets('phone_landscape_home', (t) => render(t, const Size(844, 390), 'home', 'phone_landscape_home'));
  testWidgets('tablet_landscape_home', (t) => render(t, const Size(1366, 1024), 'home', 'tablet_landscape_home'));
}
