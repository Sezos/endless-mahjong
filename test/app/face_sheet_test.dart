import 'package:endless_mahjong/app/theme/themes.dart';
import 'package:endless_mahjong/app/widgets/board_view.dart';
import 'package:endless_mahjong/core/faces.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders every face with the real tile renderer: the art reference sheet and a visual regression check.
/// Update after an intended art change: flutter test --update-goldens test/app/face_sheet_test.dart
class _Sheet extends CustomPainter {
  final TileStyle style;
  final int count;
  final bool blocked;
  _Sheet(this.style, this.count, {this.blocked = false});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE9E2D3));
    const w = 90.0, h = w * tileAspect, cols = 9;
    final m = BoardMetrics(w, h, w * depthRatio, w * layerRatio, w * gapRatio, Offset.zero, size, size, 0);
    final p = TilePalette.forTheme(const GameTheme('garden', '', Color(0xFF4F7F6A), ThemeAccess.free));
    for (var i = 0; i < count; i++) {
      final x = 16 + (i % cols) * (w + 18), y = 16 + (i ~/ cols) * (h + 22);
      paintTile(canvas, m, Rect.fromLTWH(x, y, w, h), i, style, p, blocked: blocked && i.isOdd);
    }
  }

  @override
  bool shouldRepaint(_Sheet old) => false;
}

Future<void> _fonts() async {
  final a = FontLoader('Atkinson')
    ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Bold.ttf'));
  await a.load();
  final c = FontLoader('ClassicTilesCJK')..addFont(rootBundle.load('assets/fonts/ClassicTiles-CJK.ttf'));
  await c.load();
}

Widget _host(CustomPainter painter, Size size) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: RepaintBoundary(child: CustomPaint(size: size, painter: painter))),
    );

void main() {
  setUpAll(_fonts);

  testWidgets('classic_face_sheet', (t) async {
    const size = Size(1000, 520);
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_host(_Sheet(TileStyle.classic, classicFaceCount), size));
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('../goldens/faces_classic.png'));
  });

  testWidgets('numbers_face_sheet', (t) async {
    const size = Size(1000, 520);
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_host(_Sheet(TileStyle.numbers, classicFaceCount), size));
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('../goldens/faces_numbers.png'));
  });

  testWidgets('shapes_face_sheet', (t) async {
    const size = Size(1000, 520);
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_host(_Sheet(TileStyle.shapes, faceCount), size));
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('../goldens/faces_shapes.png'));
  });
}
