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
  switch (style) {
    case TileStyle.shapes:
      _paintShapes(canvas, r, face(faceId), p);
    case TileStyle.numbers:
      _paintNumbers(canvas, r, classicFace(faceId), p);
    case TileStyle.classic:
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
      _paintDots(c, art, f.rank, p);
    case Suit.bamboo:
      _paintBamboo(c, art, f.rank, p);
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

// -------------------------------------------------------------------------------------------------- numbers

/// Big numbers (1.1): the most readable style for low vision. One large digit (or wind letter) in its suit's
/// colour, and a small suit mark under it with its own shape, so suits differ by shape as well as colour:
/// dots a ring, bamboo an upright bar, characters a diamond. Dragons keep their big 中 and 發, white a frame.
void _paintNumbers(Canvas c, Rect r, ClassicFace f, TilePalette p) {
  final big = r.height * 0.56;
  final centre = Offset(r.center.dx, r.top + r.height * 0.42);
  final markCentre = Offset(r.center.dx, r.top + r.height * 0.82);
  final mark = r.width * 0.11;
  switch (f.suit) {
    case Suit.dots:
      _text(c, '${f.rank}', centre, big, p.dots);
      c.drawCircle(markCentre, mark, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = mark * 0.45
        ..color = p.dots);
    case Suit.bamboo:
      _text(c, '${f.rank}', centre, big, p.bamboo);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: markCentre, width: mark * 0.8, height: mark * 2.4), Radius.circular(mark * 0.4)),
          Paint()..color = p.bamboo);
    case Suit.characters:
      _text(c, '${f.rank}', centre, big, p.dragonRed); // red, as on traditional character tiles
      final d = Path()
        ..moveTo(markCentre.dx, markCentre.dy - mark * 1.2)
        ..lineTo(markCentre.dx + mark, markCentre.dy)
        ..lineTo(markCentre.dx, markCentre.dy + mark * 1.2)
        ..lineTo(markCentre.dx - mark, markCentre.dy)
        ..close();
      c.drawPath(d, Paint()..color = p.dragonRed);
    case Suit.wind:
      _text(c, f.index, Offset(r.center.dx, r.center.dy), r.height * 0.6, p.wind);
    case Suit.dragon:
      if (f.glyph != null) {
        _text(c, f.glyph!, r.center, r.height * 0.6, f.rank == 1 ? p.dragonRed : p.dragonGreen, family: 'ClassicTilesCJK');
      } else {
        final frame = Rect.fromCenter(center: r.center, width: r.width * 0.62, height: r.height * 0.7);
        c.drawRRect(RRect.fromRectAndRadius(frame, Radius.circular(r.width * 0.06)), Paint()
          ..style = PaintingStyle.stroke
          ..color = p.dragonWhite
          ..strokeWidth = r.width * 0.07);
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

// ---------------------------------------------------------------------------------------------- dots & bamboo

/// Colour of each dot by rank, in the traditional spirit (blue, green, red), so ranks differ by more than count.
List<Color> _dotColours(int rank, TilePalette p) {
  final b = p.dots, g = p.bamboo, r = p.dragonRed;
  return switch (rank) {
    2 => [g, b],
    3 => [b, r, g],
    4 => [b, g, g, b],
    5 => [b, g, r, g, b],
    6 => [g, g, r, r, r, r],
    7 => [g, g, g, r, r, r, r],
    8 => List.filled(8, b),
    9 => [b, b, b, r, r, r, g, g, g],
    _ => [b],
  };
}

void _paintDots(Canvas c, Rect art, int rank, TilePalette p) {
  if (rank == 1) {
    // One large rosette: blue ring, green ring, red centre.
    final o = art.center;
    final rad = math.min(art.width, art.height) * 0.4;
    c.drawCircle(o, rad, Paint()..color = p.dots);
    c.drawCircle(o, rad * 0.78, Paint()..color = p.body);
    c.drawCircle(o, rad * 0.66, Paint()..color = p.bamboo);
    c.drawCircle(o, rad * 0.46, Paint()..color = p.body);
    c.drawCircle(o, rad * 0.32, Paint()..color = p.dragonRed);
    c.drawCircle(o, rad * 0.1, Paint()..color = p.body);
    return;
  }
  final pips = _pips(rank);
  final colours = _dotColours(rank, p);
  final radius = math.min(art.width, art.height) * (rank <= 4 ? 0.19 : rank <= 6 ? 0.155 : 0.128);
  for (var i = 0; i < pips.length; i++) {
    final o = Offset(art.left + pips[i].dx * art.width, art.top + pips[i].dy * art.height);
    final col = colours[i % colours.length];
    c.drawCircle(o, radius, Paint()..color = col);
    c.drawCircle(o, radius * 0.6, Paint()..color = p.body);
    c.drawCircle(o, radius * 0.38, Paint()..color = col);
  }
}

/// Bamboo stick positions (centre, unit square) per rank, laid out so sticks never touch.
List<List<Offset>> _bambooRows(int rank) {
  List<Offset> row(double y, int n) => [for (var i = 0; i < n; i++) Offset(n == 1 ? 0.5 : 0.2 + 0.6 * i / (n - 1), y)];
  return switch (rank) {
    2 => [row(0.27, 1), row(0.73, 1)],
    3 => [row(0.27, 1), row(0.73, 2)],
    4 => [row(0.27, 2), row(0.73, 2)],
    5 => [row(0.27, 2), row(0.5, 1), row(0.73, 2)],
    6 => [row(0.27, 3), row(0.73, 3)],
    7 => [row(0.17, 1), row(0.5, 3), row(0.83, 3)],
    8 => [row(0.27, 4), row(0.73, 4)],
    _ => [row(0.17, 3), row(0.5, 3), row(0.83, 3)],
  };
}

void _paintBamboo(Canvas c, Rect art, int rank, TilePalette p) {
  if (rank == 1) {
    _paintSprout(c, art, p);
    return;
  }
  final rows = _bambooRows(rank);
  final stickH = art.height * (rows.length == 2 ? 0.42 : 0.29);
  final perRow = rows.map((r) => r.length).reduce(math.max);
  final stickW = math.min(art.width * (perRow >= 4 ? 0.115 : perRow == 3 ? 0.155 : 0.2), stickH * 0.5);
  var n = 0;
  for (final r in rows) {
    for (final o in r) {
      final centre = Offset(art.left + o.dx * art.width, art.top + o.dy * art.height);
      // Traditional accents: the middle stick of 5, the top stick of 7 and the middle column of 9 are red.
      final red = (rank == 5 && n == 2) || (rank == 7 && n == 0) || (rank == 9 && o.dx == 0.5);
      _stick(c, Rect.fromCenter(center: centre, width: stickW, height: stickH), red ? p.dragonRed : p.bamboo, p.body);
      n++;
    }
  }
}

void _stick(Canvas c, Rect r, Color colour, Color body) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(r.width * 0.45));
  c.drawRRect(rr, Paint()..color = colour);
  // Highlight down one side and two joints, so it reads as a bamboo stem rather than a bar.
  c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(r.left + r.width * 0.22, r.top + r.height * 0.12, r.width * 0.18, r.height * 0.76), Radius.circular(r.width)),
      Paint()..color = body.withValues(alpha: 0.35));
  final joint = Paint()
    ..color = body
    ..strokeWidth = math.max(1.2, r.height * 0.06);
  for (final f in [0.36, 0.64]) {
    final y = r.top + r.height * f;
    c.drawLine(Offset(r.left, y), Offset(r.right, y), joint);
  }
}

/// The one of bamboo: a young sprout with two leaves (our own drawing).
void _paintSprout(Canvas c, Rect art, TilePalette p) {
  final stem = Rect.fromCenter(center: Offset(art.center.dx, art.top + art.height * 0.56), width: art.width * 0.16, height: art.height * 0.78);
  _stick(c, stem, p.bamboo, p.body);
  Path leaf(Offset base, double dir) {
    final len = art.width * 0.34;
    final tip = base + Offset(dir * len, -len * 0.55);
    return Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(base.dx + dir * len * 0.45, base.dy - len * 0.85, tip.dx, tip.dy)
      ..quadraticBezierTo(base.dx + dir * len * 0.6, base.dy - len * 0.05, base.dx, base.dy)
      ..close();
  }

  c.drawPath(leaf(Offset(stem.center.dx, stem.top + stem.height * 0.3), -1), Paint()..color = p.bamboo);
  c.drawPath(leaf(Offset(stem.center.dx, stem.top + stem.height * 0.5), 1), Paint()..color = p.bamboo);
  c.drawCircle(Offset(stem.center.dx, stem.top - art.height * 0.02), art.width * 0.08, Paint()..color = p.dragonRed);
}
