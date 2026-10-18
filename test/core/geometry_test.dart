import 'package:endless_mahjong/core/geometry.dart';
import 'package:flutter_test/flutter_test.dart';

Geometry geo(List<List<int>> s) => Geometry([for (final x in s) Slot(x[0], x[1], x[2])]);
int idx(Geometry g, int c, int r, int l) => g.indexOf(Slot(c, r, l));
bool all(int _) => true;

void main() {
  test('slots_sorted_layer_row_col', () {
    final g = geo([[2, 0, 1], [0, 0, 0], [2, 0, 0]]);
    expect([for (var i = 0; i < g.length; i++) g.slot(i)], [Slot(0, 0, 0), Slot(2, 0, 0), Slot(2, 0, 1)]);
  });

  test('overlap_needs_both_axes_within_one_half_step', () {
    expect(overlaps(Slot(0, 0, 0), Slot(1, 1, 1)), isTrue);
    expect(overlaps(Slot(0, 0, 0), Slot(2, 0, 1)), isFalse);
    expect(overlaps(Slot(0, 0, 0), Slot(1, 2, 1)), isFalse);
  });

  test('free_when_uncovered_and_one_side_open', () {
    final g = geo([[0, 0, 0], [2, 0, 0]]);
    expect(g.isFree(idx(g, 0, 0, 0), all), isTrue);
    expect(g.isFree(idx(g, 2, 0, 0), all), isTrue);
  });

  test('side_blocked_needs_both_sides', () {
    final g = geo([[0, 0, 0], [2, 0, 0], [4, 0, 0]]);
    expect(g.isFree(idx(g, 2, 0, 0), all), isFalse);
    final left = idx(g, 0, 0, 0);
    expect(g.isFree(idx(g, 2, 0, 0), (i) => i != left), isTrue);
  });

  test('neighbour_at_three_half_cols_does_not_block', () {
    final g = geo([[0, 0, 0], [3, 0, 0], [6, 0, 0]]);
    expect(g.isFree(idx(g, 3, 0, 0), all), isTrue);
  });

  test('side_neighbour_with_half_row_offset_blocks', () {
    final g = geo([[0, 1, 0], [2, 0, 0], [4, 1, 0]]);
    expect(g.isFree(idx(g, 2, 0, 0), all), isFalse);
  });

  test('covered_by_half_overlap_one_layer_up', () {
    final g = geo([[0, 0, 0], [2, 0, 0], [1, 0, 1]]);
    expect(g.isFree(idx(g, 0, 0, 0), all), isFalse);
    expect(g.isFree(idx(g, 2, 0, 0), all), isFalse);
    expect(g.isFree(idx(g, 1, 0, 1), all), isTrue);
  });

  test('covered_two_layers_up_through_gap', () {
    // The engineering review's counterexample: C on layer 2 overhangs A although nothing on layer 1 does.
    final g = geo([[0, 0, 0], [2, 0, 1], [1, 0, 2]]);
    expect(g.isFree(idx(g, 0, 0, 0), all), isFalse);
  });

  test('removed_tiles_do_not_block', () {
    final g = geo([[0, 0, 0], [0, 0, 1]]);
    final top = idx(g, 0, 0, 1);
    expect(g.isFree(idx(g, 0, 0, 0), all), isFalse);
    expect(g.isFree(idx(g, 0, 0, 0), (i) => i != top), isTrue);
  });

  test('covers_lists_lower_overlapping_slots', () {
    final g = geo([[0, 0, 0], [2, 0, 0], [1, 0, 1]]);
    expect(g.covers(idx(g, 1, 0, 1)).toSet(), {idx(g, 0, 0, 0), idx(g, 2, 0, 0)});
  });

  test('duplicate_slots_rejected', () {
    expect(() => geo([[0, 0, 0], [0, 0, 0]]), throwsArgumentError);
  });
}
