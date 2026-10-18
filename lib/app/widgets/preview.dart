import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/board.dart';
import '../../core/faces.dart';
import '../../core/generator.dart';
import '../../core/layouts.dart';
import '../../core/progression.dart';
import '../../core/remote_config.dart';
import '../theme/design.dart';
import '../theme/themes.dart';
import 'board_view.dart';
import 'textures.dart';

/// The brand mark: two thick tiles, fanned, drawn with the real tile renderer (red dragon over one of dots).
class BrandMark extends StatelessWidget {
  final double size;
  final Color accent;
  const BrandMark({super.key, this.size = 56, required this.accent});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _MarkPainter(accent)));
}

class _MarkPainter extends CustomPainter {
  final Color accent;
  _MarkPainter(this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * 0.5, h = w * tileAspect;
    final m = BoardMetrics(w, h, w * depthRatio, w * layerRatio, 0, Offset.zero, size, size, 0);
    final p = TilePalette.forTheme(GameTheme('mark-${accent.toARGB32()}', '', accent, ThemeAccess.free));
    void tile(double angle, Offset at, int faceId) {
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(angle);
      paintTile(canvas, m, Rect.fromCenter(center: Offset.zero, width: w, height: h), faceId, TileStyle.classic, p);
      canvas.restore();
    }

    tile(-0.22, Offset(size.width * 0.38, size.height * 0.5), 0);
    tile(0.12, Offset(size.width * 0.6, size.height * 0.48), 31);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.accent != accent;
}

/// A small, static picture of the board a level will deal (home screen hero). Same renderer as the game.
class BoardPreview extends StatelessWidget {
  final int level;
  final TileStyle style;
  final TilePalette palette;
  final Color accent;
  final RemoteConfig config;
  final bool tablet, landscape;
  const BoardPreview(
      {super.key,
      required this.level,
      required this.style,
      required this.palette,
      required this.accent,
      required this.config,
      this.tablet = false,
      this.landscape = false});

  static final Map<(int, bool, bool), Board> _cache = {};

  /// The board this device will deal for [level] in its current orientation (standard tile size).
  Board _board() => _cache[(level, tablet, landscape)] ??= () {
        final f = switch ((tablet, landscape)) {
          (true, true) => const Footprint(12, 8, 4),
          (true, false) => const Footprint(9, 11, 4),
          (false, true) => const Footprint(11, 5, 4),
          (false, false) => const Footprint(6, 8, 4),
        };
        final spec = levelSpec(level, f, config);
        return deal(slots: buildLayout(spec.template, spec.tileCount, f), faceIds: List.generate(spec.tileTypes, (i) => i), seed: spec.seed).board;
      }();

  @override
  Widget build(BuildContext context) {
    final b = _board();
    final ids = faceIdsFor(style, b.presentTiles.map(b.faceAt).fold(0, math.max) + 1);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) => CustomPaint(size: box.biggest, painter: _PreviewPainter(b, ids, style, palette, accent, Textures.grain)),
      ),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  final Board b;
  final List<int> ids;
  final TileStyle style;
  final TilePalette p;
  final Color accent;
  final ui.Image? grain;
  _PreviewPainter(this.b, this.ids, this.style, this.p, this.accent, this.grain);

  @override
  void paint(Canvas canvas, Size size) {
    final m = BoardMetrics.fit(b.geometry, size);
    final tray = RRect.fromRectAndRadius(m.mat, Radius.circular(m.tileW * 0.3));
    canvas.drawRRect(tray, Paint()..color = Palette.tray);
    canvas.drawRRect(
        tray.deflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = accent.withValues(alpha: 0.5));
    final g = b.geometry;
    for (var i = 0; i < g.length; i++) {
      if (!b.isPresent(i)) continue;
      paintTile(canvas, m, m.face(g.slot(i)), ids[b.faceAt(i)], style, p, grain: grain);
    }
  }

  @override
  bool shouldRepaint(_PreviewPainter old) => old.b != b || old.style != style || old.p != p || old.grain != grain;
}
