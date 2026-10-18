import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/faces.dart';
import '../../core/geometry.dart';
import '../../core/layouts.dart';
import '../state/game_controller.dart';
import '../theme/themes.dart';
import 'textures.dart';
import 'tile_painter.dart';

/// Tile height as a multiple of width; tile thickness (and the step between layers) as a multiple of width;
/// the gap between neighbouring tiles as a multiple of width.
const double tileAspect = 1.28;
const double depthRatio = 0.10; // tile thickness (visible sides)
const double layerRatio = 0.08; // how far each layer steps up and left
const double gapRatio = 0.028;

/// How many tile columns and rows a level board may use on this screen (spec §3.6). Bigger tile sizes drop a
/// column (portrait) or a row (landscape), which makes boards smaller rather than adding pinch or pan.
Footprint footprintFor({required Size area, required bool isTablet, required int sizeStep}) {
  // A layout pass can report an empty or unbounded box (e.g. during a route transition): use the phone default.
  if (!area.width.isFinite || !area.height.isFinite || area.width < 50 || area.height < 50) return Footprint(6 - sizeStep, 8, 4);
  final portrait = area.height >= area.width;
  if (portrait) {
    final cols = (isTablet ? 9 : 6) - sizeStep; // phones: 6 columns at standard size, about 59 pt tiles (D16)
    final tileW = area.width / (cols + 0.5);
    final rows = (area.height / (tileW * tileAspect) - 0.4).floor().clamp(4, isTablet ? 11 : 10);
    return Footprint(cols, rows, 4);
  }
  final rows = (isTablet ? 8 : 5) - (isTablet ? sizeStep : (sizeStep + 1) ~/ 2);
  final tileW = area.height / (rows * tileAspect + 0.5);
  final cols = (area.width / tileW - 0.5).floor().clamp(5, 12);
  return Footprint(cols, rows, 4);
}

/// Pixel geometry of a board fitted into a box, including the felt mat around it.
class BoardMetrics {
  final double tileW, tileH, depth, step, gap;
  final Offset origin;
  final Size size, box;
  final int maxLayer;
  const BoardMetrics(this.tileW, this.tileH, this.depth, this.step, this.gap, this.origin, this.size, this.box, this.maxLayer);

  /// The tile's face rectangle; each layer steps up and to the left.
  Rect face(Slot s) => Rect.fromLTWH(
        origin.dx + s.col * tileW / 2 + (maxLayer - s.layer) * step + gap,
        origin.dy + s.row * tileH / 2 + (maxLayer - s.layer) * step + gap,
        tileW - 2 * gap,
        tileH - 2 * gap,
      );

  /// Face plus the visible sides (down and right), which is what a finger sees and taps.
  Rect drawn(Slot s) {
    final f = face(s);
    return Rect.fromLTRB(f.left, f.top, f.right + depth, f.bottom + depth);
  }

  /// The felt mat fills the whole board area, so it never costs tile size.
  Rect get mat => (Offset.zero & box).deflate(4);

  static BoardMetrics fit(Geometry g, Size box, {double maxTileW = 120}) {
    var maxCol = 0, maxRow = 0, maxLayer = 0;
    for (final s in g.slots) {
      maxCol = math.max(maxCol, s.col);
      maxRow = math.max(maxRow, s.row);
      maxLayer = math.max(maxLayer, s.layer);
    }
    final colsTiles = (maxCol + 2) / 2, rowsTiles = (maxRow + 2) / 2;
    final layersPad = maxLayer * layerRatio + depthRatio;
    const matPad = 0.22; // breathing room inside the mat, in tile widths
    final byW = box.width / (colsTiles + layersPad + matPad);
    final byH = box.height / (rowsTiles * tileAspect + layersPad + matPad);
    final w = math.min(math.min(byW, byH), maxTileW);
    final h = w * tileAspect, d = w * depthRatio, st = w * layerRatio;
    final size = Size(colsTiles * w + maxLayer * st + d, rowsTiles * h + maxLayer * st + d);
    final origin = Offset((box.width - size.width) / 2, (box.height - size.height) / 2);
    return BoardMetrics(w, h, d, st, w * gapRatio, origin, size, box, maxLayer);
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

/// A matched tile on its way out.
class _Ghost {
  final Slot slot;
  final int face;
  _Ghost(this.slot, this.face);
}

class BoardView extends StatefulWidget {
  final GameController controller;
  final TileStyle style;
  final TilePalette palette;
  final Color accent;
  final bool highlightFree;
  final void Function(int tile)? onTap;

  const BoardView({
    super.key,
    required this.controller,
    required this.style,
    required this.palette,
    this.accent = const Color(0xFF4F7F6A),
    this.highlightFree = true,
    this.onTap,
  });

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView> with TickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 340));
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late final AnimationController _shuffle = AnimationController(vsync: this, duration: const Duration(milliseconds: 380), value: 1);
  List<_Ghost> _ghosts = const [];
  List<int>? _lastFaces;
  Geometry? _lastGeometry;

  GameController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_onChange);
    _snapshot();
    Textures.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(BoardView old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onChange);
      widget.controller.addListener(_onChange);
      _snapshot();
    }
  }

  @override
  void dispose() {
    c.removeListener(_onChange);
    _fade.dispose();
    _pulse.dispose();
    _shuffle.dispose();
    super.dispose();
  }

  void _snapshot() {
    final b = c.board;
    _lastGeometry = b?.geometry;
    _lastFaces = b == null ? null : [for (var i = 0; i < b.geometry.length; i++) b.faceAt(i)];
  }

  bool get _reduceMotion => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _onChange() {
    final b = c.board;
    final before = _lastFaces;
    if (b != null && before != null && identical(b.geometry, _lastGeometry) && !_reduceMotion) {
      final removed = <_Ghost>[];
      var changedFaces = 0;
      for (var i = 0; i < before.length; i++) {
        final now = b.faceAt(i);
        if (before[i] >= 0 && now < 0) removed.add(_Ghost(b.geometry.slot(i), before[i]));
        if (before[i] >= 0 && now >= 0 && before[i] != now) changedFaces++;
      }
      if (removed.isNotEmpty && removed.length <= 6) {
        _ghosts = removed;
        _fade.forward(from: 0);
      }
      if (changedFaces > 2) _shuffle.forward(from: 0.25);
    }
    if (c.hintPair != null && !_reduceMotion) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
    }
    _snapshot();
    if (mounted) setState(() {});
  }

  int? _hit(BoardMetrics m, Offset p) {
    final b = c.board!;
    final g = b.geometry;
    // Top layer first, then the most recently drawn (lower-right) tile, matching what the eye sees.
    for (var i = g.length - 1; i >= 0; i--) {
      if (b.isPresent(i) && m.drawn(g.slot(i)).contains(p)) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final board = c.board;
      if (board == null) return const SizedBox.expand();
      final metrics = BoardMetrics.fit(board.geometry, box.biggest);
      final faceIds = faceIdsFor(widget.style, c.setup!.tileTypes);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final hit = _hit(metrics, d.localPosition);
          if (hit != null) (widget.onTap ?? c.tap)(hit);
        },
        child: Stack(fit: StackFit.expand, children: [
          RepaintBoundary(
            child: FadeTransition(
              opacity: _shuffle,
              child: CustomPaint(
                size: box.biggest,
                painter: _BoardPainter(c, metrics, faceIds, widget.style, widget.palette, widget.accent, widget.highlightFree, c.version,
                    Textures.felt, Textures.grain),
              ),
            ),
          ),
          IgnorePointer(
            child: CustomPaint(
              size: box.biggest,
              painter: _OverlayPainter(c, metrics, faceIds, widget.style, widget.palette, _ghosts, _fade, _pulse, Textures.grain),
            ),
          ),
        ]),
      );
    });
  }
}

/// Draws one tile: soft shadow, coloured back, ivory slab, lit face with grain, bevel, outline and the face art.
void paintTile(Canvas canvas, BoardMetrics m, Rect face, int faceId, TileStyle style, TilePalette p,
    {ui.Image? grain, double lift = 0, bool selected = false, bool veiled = false, double opacity = 1}) {
  final r = face.translate(-lift, -lift);
  final radius = Radius.circular(m.tileW * 0.13);
  final t = m.depth;
  final layer = opacity < 1 ? (Paint()..color = Color.fromRGBO(0, 0, 0, opacity)) : null;
  if (layer != null) canvas.saveLayer(r.inflate(t * 3), layer);
  // Shadow, larger when the tile is lifted.
  canvas.drawRRect(
    RRect.fromRectAndRadius(r.translate(t * 1.1 + lift, t * 1.3 + lift), radius),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.26 + (lift > 0 ? 0.1 : 0))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, t * 0.9 + lift),
  );
  // Back (theme colour), then the ivory slab, like a real tile seen from above at an angle.
  final back = RRect.fromRectAndRadius(r.translate(t, t), radius);
  canvas.drawRRect(
    back,
    Paint()
      ..shader = ui.Gradient.linear(back.outerRect.topLeft, back.outerRect.bottomRight, [p.edge, Color.lerp(p.edge, Colors.black, 0.28)!]),
  );
  canvas.drawRRect(RRect.fromRectAndRadius(r.translate(t * 0.42, t * 0.42), radius), Paint()..color = const Color(0xFFE6DCC8));
  // Face.
  final body = RRect.fromRectAndRadius(r, radius);
  final top = selected ? const Color(0xFFFFF1C2) : p.body == const Color(0xFFFFFFFF) ? const Color(0xFFFFFFFF) : const Color(0xFFFFFDF8);
  final bottom = selected ? const Color(0xFFFFE08A) : p.body == const Color(0xFFFFFFFF) ? const Color(0xFFF7F7F7) : const Color(0xFFF1EADB);
  canvas.drawRRect(body, Paint()..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, [top, bottom]));
  if (grain != null && !selected) {
    final scale = m.tileW / 220;
    canvas.drawRRect(
      body,
      Paint()
        ..blendMode = BlendMode.multiply
        ..color = Colors.white.withValues(alpha: 0.5)
        ..shader = ImageShader(grain, TileMode.mirror, TileMode.mirror, Matrix4.diagonal3Values(scale, scale, 1).storage),
    );
  }
  // Bevel: light from the top left, a soft shade at the bottom right.
  final inner = body.deflate(m.tileW * 0.022);
  canvas.drawRRect(
    inner,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = m.tileW * 0.035
      ..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, [
        Colors.white.withValues(alpha: 0.95),
        Colors.white.withValues(alpha: 0.0),
        Colors.black.withValues(alpha: 0.0),
        Colors.black.withValues(alpha: 0.08),
      ], [
        0,
        0.45,
        0.55,
        1
      ]),
  );
  canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, m.tileW * 0.012)
        ..color = Colors.black.withValues(alpha: 0.14));
  FaceCache.draw(canvas, r.deflate(m.tileW * 0.045), faceId, style, p);
  if (veiled) {
    canvas.drawRRect(body, Paint()..color = const Color(0xFF2E2A22).withValues(alpha: 0.24));
  }
  if (selected) {
    canvas.drawRRect(
        body.deflate(m.tileW * 0.02),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = m.tileW * 0.055
          ..color = p.edge);
  }
  if (layer != null) canvas.restore();
}

class _BoardPainter extends CustomPainter {
  final GameController c;
  final BoardMetrics m;
  final List<int> faceIds;
  final TileStyle style;
  final TilePalette p;
  final Color accent;
  final bool highlightFree;
  final int version;
  final ui.Image? felt, grain;

  _BoardPainter(this.c, this.m, this.faceIds, this.style, this.p, this.accent, this.highlightFree, this.version, this.felt, this.grain);

  void _paintMat(Canvas canvas) {
    final mat = RRect.fromRectAndRadius(m.mat, Radius.circular(m.tileW * 0.32));
    canvas.drawRRect(
      mat.shift(Offset(0, m.tileW * 0.08)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, m.tileW * 0.22),
    );
    final base = Color.lerp(accent, Colors.black, 0.18)!;
    canvas.drawRRect(mat, Paint()..color = base);
    if (felt != null) {
      final scale = m.tileW / 160;
      canvas.drawRRect(
        mat,
        Paint()
          ..blendMode = BlendMode.overlay
          ..shader = ImageShader(felt!, TileMode.mirror, TileMode.mirror, Matrix4.diagonal3Values(scale, scale, 1).storage),
      );
    }
    // Soft light in the middle of the mat, darker at its edges.
    canvas.drawRRect(
      mat,
      Paint()
        ..shader = ui.Gradient.radial(m.mat.center, m.mat.longestSide * 0.62, [
          Colors.white.withValues(alpha: 0.10),
          Colors.black.withValues(alpha: 0.22),
        ]),
    );
    canvas.drawRRect(
        mat.deflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 0.12));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final b = c.board!;
    final g = b.geometry;
    _paintMat(canvas);
    final selected = c.selected;
    for (var i = 0; i < g.length; i++) {
      if (!b.isPresent(i) || i == selected) continue;
      paintTile(canvas, m, m.face(g.slot(i)), faceIds[b.faceAt(i)], style, p, grain: grain, veiled: highlightFree && !b.isFree(i));
    }
    // The selected tile is drawn last, lifted towards the player.
    if (selected != null && b.isPresent(selected)) {
      paintTile(canvas, m, m.face(g.slot(selected)), faceIds[b.faceAt(selected)], style, p, grain: grain, lift: m.depth * 0.45, selected: true);
    }
    final blocked = c.blocked?.$1;
    if (blocked != null && b.isPresent(blocked)) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(m.face(g.slot(blocked)), Radius.circular(m.tileW * 0.13)).deflate(m.tileW * 0.02),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = m.tileW * 0.05
            ..color = p.blocked);
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.version != version ||
      old.m.tileW != m.tileW ||
      old.m.origin != m.origin ||
      old.style != style ||
      old.p != p ||
      old.accent != accent ||
      old.highlightFree != highlightFree ||
      old.felt != felt ||
      old.grain != grain ||
      old.faceIds.length != faceIds.length;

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

/// Matched tiles floating away and the pulsing hint outline. Repaints on animation ticks only.
class _OverlayPainter extends CustomPainter {
  final GameController c;
  final BoardMetrics m;
  final List<int> faceIds;
  final TileStyle style;
  final TilePalette p;
  final List<_Ghost> ghosts;
  final Animation<double> fade, pulse;
  final ui.Image? grain;
  final int version;

  _OverlayPainter(this.c, this.m, this.faceIds, this.style, this.p, this.ghosts, this.fade, this.pulse, this.grain)
      : version = c.version,
        super(repaint: Listenable.merge([fade, pulse]));

  @override
  void paint(Canvas canvas, Size size) {
    final v = Curves.easeOutCubic.transform(fade.value);
    if (fade.isAnimating && v < 1) {
      for (final g in ghosts) {
        if (g.face >= faceIds.length) continue;
        final r = m.face(g.slot);
        final grow = r.inflate(r.width * 0.06 * v).translate(0, -m.tileH * 0.35 * v);
        paintTile(canvas, m, grow, faceIds[g.face], style, p, grain: grain, opacity: 1 - v);
      }
    }
    final hint = c.hintPair;
    final b = c.board;
    if (hint != null && b != null) {
      final a = 0.55 + 0.45 * (pulse.isAnimating ? pulse.value : 1);
      for (final i in [hint.$1, hint.$2]) {
        if (!b.isPresent(i)) continue;
        final rr = RRect.fromRectAndRadius(m.face(b.geometry.slot(i)), Radius.circular(m.tileW * 0.13));
        canvas.drawRRect(
            rr.inflate(m.tileW * 0.02),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = m.tileW * 0.07
              ..color = p.hint.withValues(alpha: a)
              ..maskFilter = MaskFilter.blur(BlurStyle.solid, m.tileW * 0.03));
      }
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.ghosts != ghosts || old.m.tileW != m.tileW || old.version != version || old.style != style || old.p != p;
}
