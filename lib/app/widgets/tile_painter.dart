import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/faces.dart';
import '../theme/themes.dart';

/// Records each face once per (face, style, palette, size) and replays it: faces draw text and paths, and a
/// board repaints on every tap.
class FaceCache {
  static final Map<(int, TileStyle, TilePalette, int), ui.Picture> _pictures = {};

  static void draw(Canvas canvas, Rect r, int faceId, TileStyle style, TilePalette p) {
    final key = (faceId, style, p, (r.width * 4).round());
    final picture = _pictures[key] ??= () {
      final recorder = ui.PictureRecorder();
      paintFace(Canvas(recorder), Offset.zero & r.size, faceId, style, p);
      return recorder.endRecording();
    }();
    canvas.save();
    canvas.translate(r.left, r.top);
    canvas.drawPicture(picture);
    canvas.restore();
    if (_pictures.length > 600) _pictures.clear();
  }
}

/// Draws one tile face (not the body) inside [r]. All drawing is our own vector art (spec §3.7).
void paintFace(Canvas canvas, Rect r, int faceId, TileStyle style, TilePalette p) {
  if (style == TileStyle.shapes) {
    _paintShapes(canvas, r, face(faceId), p);
  } else {
    _paintClassic(canvas, r, classicFace(faceId), p);
  }
}

// ------------------------------------------------------------------------------------------------- classic

void _text(Canvas c, String s, Offset center, double size, Color color, {String family = 'Atkinson', FontWeight weight = FontWeight.w700}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, color: color, height: 1.0)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

/// Positions of n marks in a unit square (0..1), traditional-style arrangements.
List<Offset> _pips(int n) {
  const l = 0.22, m = 0.5, h = 0.78;
  return switch (n) {
    1 => [const Offset(m, m)],
    2 => [const Offset(m, l), const Offset(m, h)],
    3 => [const Offset(l, l), const Offset(m, m), const Offset(h, h)],
    4 => [const Offset(l, l), const Offset(h, l), const Offset(l, h), const Offset(h, h)],
    5 => [const Offset(l, l), const Offset(h, l), const Offset(m, m), const Offset(l, h), const Offset(h, h)],
    6 => [const Offset(l, l), const Offset(h, l), const Offset(l, m), const Offset(h, m), const Offset(l, h), const Offset(h, h)],
    7 => [const Offset(l, 0.16), const Offset(m, 0.3), const Offset(h, 0.44), const Offset(l, 0.66), const Offset(h, 0.66), const Offset(l, 0.86), const Offset(h, 0.86)],
    8 => [for (final y in [0.16, 0.39, 0.62, 0.85]) ...[Offset(l + 0.04, y), Offset(h - 0.04, y)]],
    _ => [for (final y in [l, m, h]) for (final x in [l, m, h]) Offset(x, y)],
  };
}

void _paintClassic(Canvas c, Rect r, ClassicFace f, TilePalette p) {
  // Art area below the corner index.
  final index = f.index;
  // Corner index: at least 17 pt, the only rank most US players can read on characters tiles (a11y review).
  // Small tiles (home preview, brand mark) skip the index: there it only adds clutter.
  final showIndex = r.width >= 34;
  final indexSize = math.max(r.width * 0.34, 17.0);
  if (index.isNotEmpty && showIndex) {
    _text(c, index, Offset(r.left + indexSize * 0.42 + r.width * 0.04, r.top + indexSize * 0.55), indexSize, p.ink);
  }
  final art = Rect.fromLTRB(r.left + r.width * 0.07, r.top + r.height * (showIndex ? 0.23 : 0.08), r.right - r.width * 0.06, r.bottom - r.height * 0.04);
  switch (f.suit) {
    case Suit.dots:
      final pips = _pips(f.rank);
      final radius = math.min(art.width, art.height) * (f.rank == 1 ? 0.36 : f.rank <= 4 ? 0.19 : f.rank <= 6 ? 0.155 : 0.125);
      for (final o in pips) {
        final center = Offset(art.left + o.dx * art.width, art.top + o.dy * art.height);
        c.drawCircle(center, radius, Paint()..color = p.dots);
        c.drawCircle(center, radius * 0.55, Paint()..color = p.body);
        c.drawCircle(center, radius * 0.28, Paint()..color = f.rank == 1 ? p.dragonRed : p.dots);
      }
    case Suit.bamboo:
      final pips = _pips(f.rank);
      final stickW = art.width * (f.rank == 1 ? 0.26 : f.rank <= 4 ? 0.17 : 0.135);
      final stickH = art.height * (f.rank == 1 ? 0.86 : f.rank <= 3 ? 0.4 : f.rank <= 6 ? 0.34 : 0.25);
      for (final o in pips) {
        final center = Offset(art.left + o.dx * art.width, art.top + o.dy * art.height);
        final stick = RRect.fromRectAndRadius(Rect.fromCenter(center: center, width: stickW, height: stickH), Radius.circular(stickW / 2));
        c.drawRRect(stick, Paint()..color = p.bamboo);
        final node = Paint()
          ..color = p.body
          ..strokeWidth = math.max(1.2, stickW * 0.18);
        c.drawLine(Offset(center.dx - stickW / 2, center.dy), Offset(center.dx + stickW / 2, center.dy), node);
        if (f.rank == 1) {
          for (final dy in [-stickH * 0.28, stickH * 0.28]) {
            c.drawLine(Offset(center.dx - stickW / 2, center.dy + dy), Offset(center.dx + stickW / 2, center.dy + dy), node);
          }
        }
      }
    case Suit.characters:
      _text(c, f.glyph!, Offset(art.center.dx, art.top + art.height * 0.28), art.height * 0.48, p.characters, family: 'ClassicTilesCJK');
      _text(c, '萬', Offset(art.center.dx, art.top + art.height * 0.76), art.height * 0.46, p.dragonRed, family: 'ClassicTilesCJK');
    case Suit.wind:
      _text(c, f.glyph!, art.center, art.height * 0.72, p.wind, family: 'ClassicTilesCJK');
    case Suit.dragon:
      if (f.glyph != null) {
        _text(c, f.glyph!, art.center, art.height * 0.72, f.rank == 1 ? p.dragonRed : p.dragonGreen, family: 'ClassicTilesCJK');
      } else {
        final frame = Rect.fromCenter(center: r.center, width: r.width * 0.62, height: r.height * 0.7);
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..color = p.dragonWhite
          ..strokeWidth = r.width * 0.06;
        c.drawRRect(RRect.fromRectAndRadius(frame, Radius.circular(r.width * 0.06)), paint);
        c.drawRRect(RRect.fromRectAndRadius(frame.deflate(r.width * 0.1), Radius.circular(r.width * 0.03)), paint..strokeWidth = r.width * 0.03);
      }
  }
}

// --------------------------------------------------------------------------------------------------- shapes

Path _shapePath(Shape s, Offset c, double rad) {
  final path = Path();
  switch (s) {
    case Shape.circle:
      path.addOval(Rect.fromCircle(center: c, radius: rad));
    case Shape.square:
      path.addRRect(RRect.fromRectAndRadius(Rect.fromCircle(center: c, radius: rad * 0.88), Radius.circular(rad * 0.15)));
    case Shape.triangle:
      path
        ..moveTo(c.dx, c.dy - rad)
        ..lineTo(c.dx + rad * 0.95, c.dy + rad * 0.8)
        ..lineTo(c.dx - rad * 0.95, c.dy + rad * 0.8)
        ..close();
    case Shape.diamond:
      path
        ..moveTo(c.dx, c.dy - rad * 1.05)
        ..lineTo(c.dx + rad * 0.8, c.dy)
        ..lineTo(c.dx, c.dy + rad * 1.05)
        ..lineTo(c.dx - rad * 0.8, c.dy)
        ..close();
    case Shape.star:
      for (var k = 0; k < 10; k++) {
        final a = -math.pi / 2 + k * math.pi / 5;
        final rr = k.isEven ? rad * 1.05 : rad * 0.45;
        final pt = Offset(c.dx + rr * math.cos(a), c.dy + rr * math.sin(a));
        k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
    case Shape.flower:
      for (var k = 0; k < 5; k++) {
        final a = -math.pi / 2 + k * 2 * math.pi / 5;
        path.addOval(Rect.fromCircle(center: Offset(c.dx + rad * 0.52 * math.cos(a), c.dy + rad * 0.52 * math.sin(a)), radius: rad * 0.48));
      }
  }
  return path;
}

void _pattern(Canvas c, Path shape, Rect bounds, int pattern, Color body) {
  c.save();
  c.clipPath(shape);
  final ink = Paint()
    ..color = body
    ..strokeWidth = math.max(1.0, bounds.width * 0.09);
  switch (pattern) {
    case 0: // solid
      break;
    case 1: // ring
      c.drawCircle(bounds.center, bounds.width * 0.22, Paint()..color = body);
    case 2: // stripes
      for (var x = bounds.left - bounds.height; x < bounds.right; x += bounds.width * 0.28) {
        c.drawLine(Offset(x, bounds.bottom), Offset(x + bounds.height, bounds.top), ink);
      }
    case 3: // dots
      for (final o in [const Offset(-0.22, -0.18), const Offset(0.22, -0.18), const Offset(0, 0.2)]) {
        c.drawCircle(bounds.center + Offset(o.dx * bounds.width, o.dy * bounds.height), bounds.width * 0.08, Paint()..color = body);
      }
    case 4: // cross-hatch
      final thin = ink..strokeWidth = math.max(1.0, bounds.width * 0.06);
      for (var x = bounds.left; x < bounds.right; x += bounds.width * 0.3) {
        c.drawLine(Offset(x, bounds.top), Offset(x, bounds.bottom), thin);
      }
      for (var y = bounds.top; y < bounds.bottom; y += bounds.height * 0.3) {
        c.drawLine(Offset(bounds.left, y), Offset(bounds.right, y), thin);
      }
    default: // centre dot
      c.drawCircle(bounds.center, bounds.width * 0.11, Paint()..color = body);
  }
  c.restore();
}

void _paintShapes(Canvas c, Rect r, FaceSpec f, TilePalette p) {
  final color = p.glyph[f.colour];
  final art = r.deflate(r.width * 0.06);
  final centres = switch (f.count) {
    1 => [art.center],
    2 => [Offset(art.center.dx, art.top + art.height * 0.27), Offset(art.center.dx, art.top + art.height * 0.73)],
    _ => [
        Offset(art.center.dx, art.top + art.height * 0.2),
        Offset(art.left + art.width * 0.28, art.top + art.height * 0.72),
        Offset(art.left + art.width * 0.72, art.top + art.height * 0.72),
      ],
  };
  final rad = art.width * (f.count == 1 ? 0.42 : f.count == 2 ? 0.3 : 0.25);
  for (final o in centres) {
    final path = _shapePath(f.shape, o, rad);
    c.drawPath(path, Paint()..color = color);
    _pattern(c, path, Rect.fromCircle(center: o, radius: rad), patternOf(f.colour), p.body);
    c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, rad * 0.08)
          ..color = Color.lerp(color, Colors.black, 0.35)!);
  }
}
