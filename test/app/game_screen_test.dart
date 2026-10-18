import 'package:endless_mahjong/app/app.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/app/widgets/board_view.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AppServices> pumpApp(WidgetTester t, {Size size = const Size(402, 874), SaveData? data}) async {
  t.view.physicalSize = size * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = AppServices.create(data: data ?? SaveData.fresh(), store: MemorySaveStore(), config: RemoteConfig.defaults());
  await t.pumpWidget(MahjongApp(services: s));
  await t.pump();
  await t.pump(const Duration(milliseconds: 100));
  return s;
}

void main() {
  testWidgets('board_fills_its_area_on_a_phone', (t) async {
    final s = await pumpApp(t);
    expect(s.game.hasBoard, isTrue);
    final paint = find.descendant(of: find.byType(BoardView), matching: find.byType(CustomPaint)).first;
    final size = t.getSize(paint);
    expect(size.width, greaterThan(300));
    expect(size.height, greaterThan(300));
  });
}
