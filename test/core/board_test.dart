import 'package:endless_mahjong/core/board.dart';
import 'package:endless_mahjong/core/geometry.dart';
import 'package:flutter_test/flutter_test.dart';

/// A row of tiles on layer 0 at cols 0, 3, 6, ... (half-tile gaps, so every tile is free) with the given faces.
Board row(List<int> faces) {
  final g = Geometry([for (var i = 0; i < faces.length; i++) Slot(i * 3, 0, 0)]);
  return Board(g, List.of(faces));
}

void main() {
  test('open_pairs_is_sum_floor_k_over_2', () {
    expect(row([5, 5, 5, 9, 9]).openPairs(), 2);
    expect(row([5, 5, 5, 5]).openPairs(), 2);
    expect(row([1, 2, 3]).openPairs(), 0);
  });

  test('open_pairs_counts_only_free_tiles', () {
    final g = Geometry([Slot(0, 0, 0), Slot(0, 0, 1), Slot(4, 0, 0)]);
    final b = Board(g, [7, 7, 7]..[g.indexOf(Slot(4, 0, 0))] = 7);
    expect(b.openPairs(), 1); // the covered bottom tile does not count
  });

  test('match_and_undo_restore', () {
    final b = row([1, 1, 2, 2]);
    b.match(0, 1);
    expect(b.remainingCount, 2);
    expect(b.isPresent(0), isFalse);
    expect(b.canUndo, isTrue);
    b.undo();
    expect(b.remainingCount, 4);
    expect(b.faceAt(0), 1);
  });

  test('cannot_match_different_or_blocked_or_same_tile', () {
    final b = row([1, 2, 1]);
    expect(b.canMatch(0, 1), isFalse);
    expect(b.canMatch(0, 0), isFalse);
    final g = Geometry([Slot(0, 0, 0), Slot(0, 0, 1), Slot(4, 0, 0), Slot(8, 0, 0)]);
    final faces = List.filled(4, 0);
    faces[g.indexOf(Slot(0, 0, 0))] = 3;
    faces[g.indexOf(Slot(0, 0, 1))] = 4;
    faces[g.indexOf(Slot(4, 0, 0))] = 3;
    faces[g.indexOf(Slot(8, 0, 0))] = 4;
    final c = Board(g, faces);
    expect(c.canMatch(g.indexOf(Slot(0, 0, 0)), g.indexOf(Slot(4, 0, 0))), isFalse);
    expect(() => c.match(g.indexOf(Slot(0, 0, 0)), g.indexOf(Slot(4, 0, 0))), throwsStateError);
  });

  test('undo_stops_at_barrier', () {
    final b = row([1, 1, 2, 2]);
    b.match(0, 1);
    b.barrier();
    expect(b.canUndo, isFalse);
    b.match(2, 3);
    expect(b.isCleared, isTrue);
    b.undo();
    expect(b.canUndo, isFalse);
    expect(b.remainingCount, 2);
  });

  test('matchable_pairs_lists_every_pair', () {
    expect(row([5, 5, 5]).matchablePairs().length, 3);
  });

  test('json_round_trip_keeps_history_and_barriers', () {
    final b = row([1, 1, 2, 2, 3, 3]);
    b.match(0, 1);
    b.barrier();
    b.match(2, 3);
    final c = Board.fromJson(b.toJson(), b.geometry);
    expect(c.toJson(), b.toJson());
    c.undo();
    expect(c.remainingCount, 4);
    expect(c.canUndo, isFalse);
  });

  test('copy_is_independent', () {
    final b = row([1, 1]);
    final c = b.copy();
    c.match(0, 1);
    expect(b.remainingCount, 2);
  });

  test('setFaces_replaces_faces_of_present_tiles_only', () {
    final b = row([1, 1, 2, 2]);
    b.match(0, 1);
    b.setFaces({2: 7, 3: 7});
    expect(b.faceAt(2), 7);
    expect(() => b.setFaces({0: 1}), throwsStateError);
  });
}
