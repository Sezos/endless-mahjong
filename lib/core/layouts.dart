import 'dart:math' as math;

import 'geometry.dart';

/// Twelve original layout templates (spec §3.6). Each template is a height map over a W×H grid of tile cells:
/// a cell of height h holds a stack of h aligned tiles (layers 0..h-1), so every upper tile is fully supported.
/// Some templates add "caps": a tile at a half offset on top of a 2×2 block of equal-height stacks, which is
/// also fully supported. Shapes are scaled to the smallest size that holds the target count, then trimmed
/// symmetrically, removing only tiles that have nothing on them.
///
/// Never edit a shipped template's shape: dealt boards (daily and weekly included) would change. Add a new one.
enum Aspect { portrait, landscape, square }

enum TemplateId { pyramid, bridge, steppedTurtle, twoTowers, butterfly, fortress, gardenRows, crescent, lantern, arrow, spiralSteps, island }

const Set<TemplateId> gentleTemplates = {TemplateId.pyramid, TemplateId.bridge, TemplateId.gardenRows};

class Footprint {
  final int maxCols, maxRows, maxLayers;
  const Footprint(this.maxCols, this.maxRows, [this.maxLayers = 4]);

  @override
  bool operator ==(Object other) =>
      other is Footprint && other.maxCols == maxCols && other.maxRows == maxRows && other.maxLayers == maxLayers;

  @override
  int get hashCode => Object.hash(maxCols, maxRows, maxLayers);

  @override
  String toString() => 'Footprint($maxCols×$maxRows×$maxLayers)';
}

/// The fixed footprint of daily and weekly boards, so everyone's board is the same in any orientation.
const Footprint squareFootprint = Footprint(7, 7, 4);

class _Shape {
  final int w, h;
  final List<int> heights; // row-major, w*h
  final List<(int, int)> caps; // top-left cell (x, y) of 2×2 blocks capped with one half-offset tile
  _Shape(this.w, this.h, this.heights, this.caps);

  int at(int x, int y) => heights[y * w + x];

  int get count => heights.fold(0, (a, b) => a + b) + caps.length;

  List<Slot> slots() {
    final out = <Slot>[];
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        for (var l = 0; l < at(x, y); l++) {
          out.add(Slot(2 * x, 2 * y, l));
        }
      }
    }
    for (final (x, y) in caps) {
      out.add(Slot(2 * x + 1, 2 * y + 1, at(x, y)));
    }
    return out;
  }
}

typedef _HeightFn = int Function(int x, int y, int w, int h, int layers);

int _clampH(num v, int layers) => v.isNaN ? 0 : math.max(0, math.min(layers, v.floor()));

double _nx(int x, int w) => w <= 1 ? 0 : (x - (w - 1) / 2) / ((w - 1) / 2); // -1..1
double _ny(int y, int h) => h <= 1 ? 0 : (y - (h - 1) / 2) / ((h - 1) / 2);

final Map<TemplateId, _HeightFn> _heights = {
  // Classic stepped pyramid: each layer one tile in from every edge.
  TemplateId.pyramid: (x, y, w, h, l) => _clampH(1 + math.min(math.min(x, w - 1 - x), math.min(y, h - 1 - y)), l),

  // Bridge: a hump-backed bridge seen from the side; the deck arches up in the middle and is highest there.
  // (Revised 18 Oct before release: the earlier open arches read as a hole in the board.)
  TemplateId.bridge: (x, y, w, h, l) {
    final nx = _nx(x, w).abs();
    final topEdge = ((h - 1) * 0.4 * nx * nx).round();
    if (y < topEdge) return 0;
    return _clampH(1 + (1 - nx) * 2.2, l);
  },

  // Stepped turtle: an oval rising in steps towards a centre dome.
  TemplateId.steppedTurtle: (x, y, w, h, l) {
    final r = math.sqrt(math.pow(_nx(x, w), 2) + math.pow(_ny(y, h), 2));
    if (r > 1.08) return 0;
    return _clampH(1 + (1.05 - r) * l, l);
  },

  // Two towers joined by a low wall along the bottom.
  TemplateId.twoTowers: (x, y, w, h, l) {
    final third = math.max(1, (w / 3).round());
    final inLeft = x < third, inRight = x >= w - third;
    if (inLeft || inRight) {
      final tx = inLeft ? x : x - (w - third);
      final edge = math.min(math.min(tx, third - 1 - tx), math.min(y, h - 1 - y));
      return _clampH(2 + edge, l);
    }
    return y >= h - 2 ? 1 : 0;
  },

  // Butterfly: wings widen away from a tall body.
  TemplateId.butterfly: (x, y, w, h, l) {
    final dx = _nx(x, w).abs(), dy = _ny(y, h).abs();
    if (dx < 0.2) return _clampH(l, l);
    final reach = 0.35 + 0.65 * dx;
    if (dy > reach) return 0;
    return _clampH(dy < reach * 0.5 && dx < 0.7 ? 2 : 1, l);
  },

  // Fortress: a two-high wall with three-high corner towers around a raised keep.
  TemplateId.fortress: (x, y, w, h, l) {
    final edge = x == 0 || y == 0 || x == w - 1 || y == h - 1;
    final corner = (x <= 1 || x >= w - 2) && (y <= 1 || y >= h - 2);
    if (corner) return _clampH(3, l);
    if (edge) return _clampH(2, l);
    if (_nx(x, w).abs() < 0.4 && _ny(y, h).abs() < 0.4) return _clampH(3, l);
    return 1;
  },

  // Garden rows: long beds with walkways between them, raised in the middle.
  TemplateId.gardenRows: (x, y, w, h, l) {
    if (h >= 4 && y % 3 == 2) return 0;
    return _clampH(_nx(x, w).abs() < 0.45 ? 2 : 1, l);
  },

  // Crescent: a thick moon opening to the right, thickest at the back.
  TemplateId.crescent: (x, y, w, h, l) {
    final ox = _nx(x, w), oy = _ny(y, h);
    final outer = ox * ox + oy * oy;
    final ix = ox - 0.75;
    final inner = ix * ix + oy * oy;
    if (outer > 1.15 || inner < 0.55) return 0;
    return _clampH(1 + (inner - 0.55) * 2.2, l);
  },

  // Lantern: a diamond with a tall centre.
  TemplateId.lantern: (x, y, w, h, l) {
    final d = _nx(x, w).abs() + _ny(y, h).abs();
    if (d > 1.2) return 0;
    return _clampH(1 + (1.2 - d) * l * 0.85, l);
  },

  // Arrow pointing up: a wide head over a raised shaft.
  TemplateId.arrow: (x, y, w, h, l) {
    final dx = _nx(x, w).abs();
    final fromTop = h <= 1 ? 0.0 : y / (h - 1);
    if (fromTop <= 0.55) {
      if (dx > fromTop / 0.55 + 0.12) return 0;
      return _clampH(dx < 0.3 ? 2 : 1, l);
    }
    if (dx > 0.36) return 0;
    return _clampH(dx < 0.2 ? 3 : 2, l);
  },

  // Spiral steps: a staircase climbing from one corner to the opposite one.
  TemplateId.spiralSteps: (x, y, w, h, l) => _clampH(1 + l * (x + (h - 1 - y)) / math.max(1, w + h - 1), l),

  // Island: a rounded shore with an off-centre hill.
  TemplateId.island: (x, y, w, h, l) {
    final ox = _nx(x, w), oy = _ny(y, h);
    final shore = 1.05 + 0.12 * math.sin(3 * math.atan2(oy, ox));
    final r = math.sqrt(ox * ox + oy * oy);
    if (r > shore) return 0;
    final hx = ox + 0.2, hy = oy - 0.15;
    final hill = math.sqrt(hx * hx + hy * hy);
    return _clampH(1 + (1.1 - hill) * l, l);
  },
};

/// Templates that cap the summit of their tallest 2×2 block with one half-offset tile.
const Set<TemplateId> _capped = {TemplateId.steppedTurtle, TemplateId.pyramid, TemplateId.lantern};

/// [lift] raises every non-empty stack by the same amount (capped at [layers]); used only when the flat shape
/// cannot hold the count, so the template keeps its outline and every tile stays fully supported.
_Shape _shape(TemplateId t, int w, int h, int layers, [int lift = 0]) {
  final fn = _heights[t]!;
  final heights = [
    for (var y = 0; y < h; y++)
      for (var x = 0; x < w; x++)
        (() {
          final v = fn(x, y, w, h, layers);
          return v == 0 ? 0 : math.min(layers, v + lift);
        })()
  ];
  final shape = _Shape(w, h, heights, []);
  if (_capped.contains(t)) {
    // One cap on the highest 2×2 block of equal heights below the layer limit, nearest the centre.
    (int, int)? best;
    var bestScore = -1.0;
    for (var y = 0; y + 1 < h; y++) {
      for (var x = 0; x + 1 < w; x++) {
        final v = shape.at(x, y);
        if (v == 0 || v >= layers) continue;
        if (shape.at(x + 1, y) != v || shape.at(x, y + 1) != v || shape.at(x + 1, y + 1) != v) continue;
        final centre = (x + 0.5 - (w - 1) / 2).abs() + (y + 0.5 - (h - 1) / 2).abs();
        final score = v * 100 - centre;
        if (score > bestScore) {
          bestScore = score;
          best = (x, y);
        }
      }
    }
    if (best != null) shape.caps.add(best);
  }
  return shape;
}

/// Largest even tile count this template can place within the footprint.
int capacity(TemplateId t, Footprint f) {
  final c = _shape(t, f.maxCols, f.maxRows, f.maxLayers, f.maxLayers - 1).count;
  return c - c % 2;
}

/// Exactly [tileCount] slots (even, ≥ 2) for template [t] within [f]. Throws if the count exceeds capacity.
List<Slot> buildLayout(TemplateId t, int tileCount, Footprint f) {
  if (tileCount.isOdd || tileCount < 2) throw ArgumentError('tileCount must be even and >= 2');
  if (tileCount > capacity(t, f)) throw ArgumentError('$t holds at most ${capacity(t, f)} tiles in $f');
  // Lowest lift first (fewest stacked tiles). Within a lift, among shapes that hold the count without trimming
  // more than a quarter, prefer the one that gives the biggest tiles on this screen (it fills the footprint in
  // proportion), then the fewest tiles to trim, then the larger area.
  double tileScale(_Shape s) => math.min(f.maxCols / s.w, f.maxRows / s.h);
  for (var lift = 0; lift < f.maxLayers; lift++) {
    _Shape? best;
    for (var w = 2; w <= f.maxCols; w++) {
      for (var h = 2; h <= f.maxRows; h++) {
        final s = _shape(t, w, h, f.maxLayers, lift);
        if (s.count < tileCount || s.count > tileCount * 1.25 + 2) continue;
        if (best == null) {
          best = s;
          continue;
        }
        final a = tileScale(s), b = tileScale(best);
        if (a > b + 1e-9 ||
            ((a - b).abs() <= 1e-9 && (s.count < best.count || (s.count == best.count && w * h > best.w * best.h)))) {
          best = s;
        }
      }
    }
    if (best != null) return _normalise(_trim(best.slots(), tileCount));
  }
  // Nothing within a quarter of the count: the smallest shape that holds it.
  for (var lift = 0; lift < f.maxLayers; lift++) {
    _Shape? best;
    for (var w = 2; w <= f.maxCols; w++) {
      for (var h = 2; h <= f.maxRows; h++) {
        final s = _shape(t, w, h, f.maxLayers, lift);
        if (s.count >= tileCount && (best == null || s.count < best.count)) best = s;
      }
    }
    if (best != null) return _normalise(_trim(best.slots(), tileCount));
  }
  throw StateError('unreachable: capacity checked');
}

/// Removes tiles that have nothing on them, outermost and highest first, in mirror pairs where possible.
List<Slot> _trim(List<Slot> slots, int target) {
  final set = {...slots};
  if (set.length == target) return (set.toList()..sort());
  var minC = 1 << 30, maxC = -(1 << 30), minR = 1 << 30, maxR = -(1 << 30);
  for (final s in set) {
    minC = math.min(minC, s.col);
    maxC = math.max(maxC, s.col);
    minR = math.min(minR, s.row);
    maxR = math.max(maxR, s.row);
  }
  final cc = (minC + maxC) / 2, cr = (minR + maxR) / 2;
  Slot mirror(Slot s) => Slot(minC + maxC - s.col, s.row, s.layer);
  bool hasTileOn(Slot s) => set.any((o) => o.layer > s.layer && overlaps(o, s));
  int score(Slot s) => ((s.col - cc).abs() * 2 + (s.row - cr).abs() * 2 + s.layer * 3).round() * 1000 + s.col * 10 + s.row;
  int byScore(Slot a, Slot b) {
    final d = score(b) - score(a);
    return d != 0 ? d : a.compareTo(b);
  }

  // Remove mirror pairs (both uncovered) so the shape stays symmetric; a centre-column tile is its own mirror.
  // Only when no symmetric choice exists does a single off-centre tile go.
  while (set.length > target) {
    final removable = set.where((s) => !hasTileOn(s)).toList()..sort(byScore);
    final need = set.length - target;
    Slot? single;
    var removed = false;
    for (final pick in removable) {
      final m = mirror(pick);
      if (m == pick) {
        single ??= pick;
        continue;
      }
      if (need >= 2 && set.contains(m) && !hasTileOn(m)) {
        set
          ..remove(pick)
          ..remove(m);
        removed = true;
        break;
      }
    }
    if (removed) continue;
    set.remove(single ?? removable.first);
  }
  return (set.toList()..sort());
}

/// Shifts slots so the leftmost column and top row are 0 (by whole tiles, so parity and geometry are unchanged).
List<Slot> _normalise(List<Slot> slots) {
  var minC = slots.first.col, minR = slots.first.row;
  for (final s in slots) {
    minC = math.min(minC, s.col);
    minR = math.min(minR, s.row);
  }
  minC -= minC % 2;
  minR -= minR % 2;
  return [for (final s in slots) Slot(s.col - minC, s.row - minR, s.layer)]..sort();
}
