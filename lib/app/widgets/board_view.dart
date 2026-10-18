import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/faces.dart';
import '../../core/geometry.dart';
import '../../core/layouts.dart';
import '../state/game_controller.dart';
import '../theme/themes.dart';
import 'tile_painter.dart';

/// Tile height as a multiple of width, and the 3D step per layer as a multiple of width.
const double tileAspect = 1.28;
const double depthRatio = 0.075;

/// How many tile columns and rows a level board may use on this screen (spec §3.6). Bigger tile sizes drop a
/// column (portrait) or a row (landscape), which makes boards smaller rather than adding pinch or pan.
Footprint footprintFor({required Size area, required bool isTablet, required int sizeStep}) {
  // A layout pass can report an empty or unbounded box (e.g. during a route transition): use the phone default.
  if (!area.width.isFinite || !area.height.isFinite || area.width < 50 || area.height < 50) return Footprint(7 - sizeStep, 8, 4);
  final portrait = area.height >= area.width;
  if (portrait) {
    final cols = (isTablet ? 9 : 7) - sizeStep;
    final tileW = area.width / (cols + 0.5);
    final rows = (area.height / (tileW * tileAspect) - 0.4).floor().clamp(4, isTablet ? 11 : 10);
    return Footprint(cols, rows, 4);
  }
  final rows = (isTablet ? 8 : 5) - (isTablet ? sizeStep : (sizeStep + 1) ~/ 2);
  final tileW = area.height / (rows * tileAspect + 0.5);
  final cols = (area.width / tileW - 0.5).floor().clamp(5, 12);
  return Footprint(cols, rows, 4);
}

/// Pixel geometry of a board fitted into a box.
class BoardMetrics {
  final double tileW, tileH, depth;
  final Offset origin;
  final Size size;
  final int maxLayer;
  const BoardMetrics(this.tileW, this.tileH, this.depth, this.origin, this.size, this.maxLayer);

  /// The tile's face rectangle; layers step up and to the left.
  Rect face(Slot s) => Rect.fromLTWH(
        origin.dx + s.col * tileW / 2 + (maxLayer - s.layer) * depth,
        origin.dy + s.row * tileH / 2 + (maxLayer - s.layer) * depth,
        tileW,
        tileH,
      );

  static BoardMetrics fit(Geometry g, Size box, {double maxTileW = 120}) {
    var maxCol = 0, maxRow = 0, maxLayer = 0;
    for (final s in g.slots) {
      maxCol = math.max(maxCol, s.col);
      maxRow = math.max(maxRow, s.row);
      maxLayer = math.max(maxLayer, s.layer);
    }
    final colsTiles = (maxCol + 2) / 2, rowsTiles = (maxRow + 2) / 2;
    final layersPad = (maxLayer + 1) * depthRatio;
    final byW = box.width / (colsTiles + layersPad);
    final byH = box.height / (rowsTiles * tileAspect + layersPad);
    final w = math.min(math.min(byW, byH), maxTileW);
    final h = w * tileAspect, d = w * depthRatio;
    final size = Size(colsTiles * w + (maxLayer + 1) * d, rowsTiles * h + (maxLayer + 1) * d);
    final origin = Offset((box.width - size.width) / 2, (box.height - size.height) / 2);
    return BoardMetrics(w, h, d, origin, size, maxLayer);
  }
}

/// Spoken name of a face for VoiceOver and TalkBack.
String faceLabel(int faceId, TileStyle style) {
  if (style == TileStyle.shapes) {
    final f = face(faceId);
    const colours = ['blue', 'red', 'green', 'amber', 'plum', 'charcoal'];
    return '${f.count} ${colours[f.colour]} ${f.shape.name}${f.count > 1 ? 's' : ''}';
  }
  final f = classicFace(faceId);
  const winds = ['East', 'South', 'West', 'North'];
  const dragons = ['Red dragon', 'Green dragon', 'White dragon'];
  return switch (f.suit) {
    Suit.dots => '${f.rank} of dots',
    Suit.bamboo => '${f.rank} of bamboo',
    Suit.characters => '${f.rank} of characters',
    Suit.wind => '${winds[f.rank - 1]} wind',
    Suit.dragon => dragons[f.rank - 1],
  };
}

class BoardView extends StatelessWidget {
  final GameController controller;
  final TileStyle style;
  final TilePalette palette;
  final void Function(int tile)? onTap;

  const BoardView({super.key, required this.controller, required this.style, required this.palette, this.onTap});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final board = controller.board;
          if (board == null) return const SizedBox.expand();
          final metrics = BoardMetrics.fit(board.geometry, box.biggest);
          final faceIds = faceIdsFor(style, controller.setup!.tileTypes);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final hit = _hit(controller, metrics, d.localPosition);
              if (hit != null) (onTap ?? controller.tap)(hit);
            },
            child: CustomPaint(
              size: box.biggest,
              painter: _BoardPainter(controller, metrics, faceIds, style, palette, controller.version),
            ),
          );
        },
      );
    });
  }

  static int? _hit(GameController c, BoardMetrics m, Offset p) {
    final b = c.board!;
    final g = b.geometry;
    // Top layer first, then the most recently drawn (lower-right) tile, matching what the eye sees.
    for (var i = g.length - 1; i >= 0; i--) {
      if (!b.isPresent(i)) continue;
      final r = m.face(g.slot(i));
      final drawn = Rect.fromLTRB(r.left, r.top, r.right + m.depth, r.bottom + m.depth);
      if (drawn.contains(p)) return i;
    }
    return null;
  }
}

class _BoardPainter extends CustomPainter {
  final GameController c;
  final BoardMetrics m;
  final List<int> faceIds;
  final TileStyle style;
  final TilePalette p;
  final int version;

  _BoardPainter(this.c, this.m, this.faceIds, this.style, this.p, this.version);

  @override
  void paint(Canvas canvas, Size size) {
    final b = c.board!;
    final g = b.geometry;
    final radius = Radius.circular(m.tileW * 0.12);
    final hint = c.hintPair;
    final blocked = c.blocked?.$1;
    for (var i = 0; i < g.length; i++) {
      if (!b.isPresent(i)) continue;
      final face = m.face(g.slot(i));
      final side = face.translate(m.depth, m.depth);
      canvas.drawRRect(RRect.fromRectAndRadius(side.translate(m.depth * 0.6, m.depth * 0.8), radius), Paint()..color = p.shadow);
      canvas.drawRRect(RRect.fromRectAndRadius(side, radius), Paint()..color = p.edge);
      final body = RRect.fromRectAndRadius(face, radius);
      final isSelected = c.selected == i;
      final isHint = hint != null && (hint.$1 == i || hint.$2 == i);
      canvas.drawRRect(body, Paint()..color = isSelected ? p.selected : p.body);
      canvas.drawRRect(
          body,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, m.tileW * 0.02)
            ..color = p.outline);
      paintFace(canvas, face.deflate(m.tileW * 0.06), faceIds[b.faceAt(i)], style, p);
      if (isSelected || isHint || blocked == i) {
        canvas.drawRRect(
            body.deflate(m.tileW * 0.025),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = m.tileW * 0.07
              ..color = isSelected ? p.edge : (isHint ? p.hint : p.blocked));
      }
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.version != version || old.m.tileW != m.tileW || old.style != style || old.p != p || old.faceIds.length != faceIds.length;

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
        final b = c.board!;
        final g = b.geometry;
        return [
          for (final i in b.freeTiles())
            CustomPainterSemantics(
              rect: m.face(g.slot(i)),
              properties: SemanticsProperties(
                label: '${faceLabel(faceIds[b.faceAt(i)], style)}, free',
                selected: c.selected == i,
                button: true,
                textDirection: TextDirection.ltr,
                onTap: () => c.tap(i),
              ),
            ),
        ];
      };

  @override
  bool shouldRebuildSemantics(_BoardPainter old) => old.version != version;
}
