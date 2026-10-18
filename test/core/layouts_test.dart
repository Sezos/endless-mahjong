import 'package:endless_mahjong/core/geometry.dart';
import 'package:endless_mahjong/core/layouts.dart';
import 'package:flutter_test/flutter_test.dart';

const footprints = [
  Footprint(7, 8), Footprint(6, 7), Footprint(5, 6), // phone portrait: standard, large, largest
  Footprint(11, 5), Footprint(9, 4), Footprint(8, 4), // phone landscape
  Footprint(9, 11), Footprint(12, 8), // tablet portrait, landscape
  squareFootprint,
];

void check(List<Slot> slots, Footprint f, String label) {
  final set = slots.toSet();
  expect(set.length, slots.length, reason: '$label: duplicate slots');
  for (final a in slots) {
    expect(a.col, inInclusiveRange(0, 2 * f.maxCols - 2), reason: '$label: $a outside columns');
    expect(a.row, inInclusiveRange(0, 2 * f.maxRows - 2), reason: '$label: $a outside rows');
    expect(a.layer, inInclusiveRange(0, f.maxLayers - 1), reason: '$label: $a above layer cap');
    for (final b in slots) {
      if (!identical(a, b) && a != b && a.layer == b.layer) {
        expect(overlaps(a, b), isFalse, reason: '$label: $a overlaps $b');
      }
    }
    if (a.layer > 0) {
      // Full support: every half-cell of an upper tile lies inside some tile on the layer below.
      for (final (dc, dr) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
        final c = a.col + dc, r = a.row + dr;
        final supported = slots.any((b) => b.layer == a.layer - 1 && c >= b.col && c <= b.col + 1 && r >= b.row && r <= b.row + 1);
        expect(supported, isTrue, reason: '$label: $a overhangs at half-cell ($c, $r)');
      }
    }
  }
}

void main() {
  test('every_template_every_count_every_footprint_is_valid', () {
    var built = 0;
    for (final t in TemplateId.values) {
      for (final f in footprints) {
        final cap = capacity(t, f);
        for (var n = 20; n <= 144 && n <= cap; n += 2) {
          final slots = buildLayout(t, n, f);
          expect(slots.length, n, reason: '$t $f $n');
          check(slots, f, '$t $f $n');
          built++;
        }
      }
    }
    expect(built, greaterThan(3000));
  });

  test('normalised_to_origin', () {
    for (final t in TemplateId.values) {
      final s = buildLayout(t, 60, const Footprint(7, 8));
      expect(s.map((x) => x.col).reduce((a, b) => a < b ? a : b), lessThanOrEqualTo(1));
      expect(s.map((x) => x.row).reduce((a, b) => a < b ? a : b), lessThanOrEqualTo(1));
    }
  });

  test('deterministic', () {
    for (final t in TemplateId.values) {
      expect(buildLayout(t, 60, squareFootprint), buildLayout(t, 60, squareFootprint));
      expect(capacity(t, squareFootprint), greaterThanOrEqualTo(96), reason: '$t must hold the daily board');
    }
  });

  test('mirror_symmetry_where_designed', () {
    for (final t in [TemplateId.pyramid, TemplateId.bridge, TemplateId.butterfly, TemplateId.fortress, TemplateId.lantern, TemplateId.gardenRows]) {
      for (final n in [60, 80, 100]) {
        final s = buildLayout(t, n, const Footprint(7, 8));
        final maxC = s.map((x) => x.col).reduce((a, b) => a > b ? a : b);
        final minC = s.map((x) => x.col).reduce((a, b) => a < b ? a : b);
        final mirrored = s.where((x) => s.contains(Slot(minC + maxC - x.col, x.row, x.layer))).length;
        expect(mirrored, greaterThanOrEqualTo(n - 1), reason: '$t $n');
      }
    }
  });

  test('enough_templates_hold_large_boards', () {
    // Progression picks among templates that can hold the target; these keep that choice varied.
    int holding(Footprint f, int n) => TemplateId.values.where((t) => capacity(t, f) >= n).length;
    expect(holding(squareFootprint, 120), greaterThanOrEqualTo(6), reason: 'weekly board');
    expect(holding(const Footprint(7, 8), 120), greaterThanOrEqualTo(8), reason: 'phone portrait, standard size');
    expect(holding(const Footprint(7, 8), 144), greaterThanOrEqualTo(6));
    expect(holding(const Footprint(5, 6), 72), greaterThanOrEqualTo(6), reason: 'largest tile size still varied at level 1');
  });

  test('over_capacity_throws', () {
    expect(() => buildLayout(TemplateId.pyramid, capacity(TemplateId.pyramid, const Footprint(5, 6)) + 2, const Footprint(5, 6)),
        throwsArgumentError);
  });

  test('print_capacities', () {
    for (final t in TemplateId.values) {
      // ignore: avoid_print
      print('${t.name.padRight(14)} ${[for (final f in footprints) capacity(t, f).toString().padLeft(4)].join()}');
    }
  });
}
