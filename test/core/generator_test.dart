import 'package:endless_mahjong/core/board.dart';
import 'package:endless_mahjong/core/generator.dart';
import 'package:endless_mahjong/core/geometry.dart';
import 'package:endless_mahjong/core/layouts.dart';
import 'package:endless_mahjong/core/rng.dart';
import 'package:flutter_test/flutter_test.dart';

const footprints = [Footprint(7, 8), Footprint(5, 6), Footprint(11, 5), Footprint(9, 11), squareFootprint];

/// A random but reproducible board spec for seed [s].
(List<Slot>, List<int>) spec(int s) {
  final r = Pcg32(s, 7);
  final f = footprints[r.nextInt(footprints.length)];
  final t = TemplateId.values[r.nextInt(TemplateId.values.length)];
  final cap = capacity(t, f);
  final maxN = cap < 144 ? cap : 144;
  final n = 20 + 2 * r.nextInt((maxN - 20) ~/ 2 + 1);
  final types = ((n ~/ 2) + 2) ~/ 3 > 24 ? ((n ~/ 2) + 2) ~/ 3 : 24;
  return (buildLayout(t, n, f), List.generate(types.clamp(1, 36), (i) => i));
}

void replay(Board b, List<(int, int)> solution, String label) {
  for (final (a, c) in solution) {
    expect(b.canMatch(a, c), isTrue, reason: '$label: pair ($a, $c) not matchable');
    b.match(a, c);
  }
  expect(b.isCleared, isTrue, reason: label);
}

Board stacked(List<Slot> slots, List<int> facesBySlot) {
  final g = Geometry(slots);
  final faces = List.filled(g.length, -1);
  for (var k = 0; k < slots.length; k++) {
    faces[g.indexOf(slots[k])] = facesBySlot[k];
  }
  return Board(g, faces);
}

void main() {
  test('one_thousand_boards_replay_to_clear', () {
    var restarts = 0;
    for (var s = 0; s < 1000; s++) {
      final (slots, faces) = spec(s);
      final d = deal(slots: slots, faceIds: faces, seed: s);
      restarts += d.restarts;
      replay(d.board.copy(), d.solution, 'seed $s');
    }
    // ignore: avoid_print
    print('total restarts over 1000 deals: $restarts');
    expect(restarts, lessThan(1000));
  });

  test('pair_chosen_from_pre_removal_free_set', () {
    for (var s = 0; s < 50; s++) {
      final (slots, faces) = spec(s);
      final d = deal(slots: slots, faceIds: faces, seed: s);
      final b = d.board.copy();
      for (final (a, c) in d.solution) {
        expect(b.isFree(a) && b.isFree(c), isTrue);
        b.match(a, c);
      }
    }
  });

  test('same_seed_same_board', () {
    final (slots, faces) = spec(3);
    expect(deal(slots: slots, faceIds: faces, seed: 99).board.toJson(), deal(slots: slots, faceIds: faces, seed: 99).board.toJson());
    expect(deal(slots: slots, faceIds: faces, seed: 99).board.toJson(), isNot(deal(slots: slots, faceIds: faces, seed: 100).board.toJson()));
  });

  test('face_limits_respected', () {
    for (var s = 0; s < 200; s++) {
      final (slots, faces) = spec(s);
      final b = deal(slots: slots, faceIds: faces, seed: s).board;
      final counts = <int, int>{};
      for (final i in b.presentTiles) {
        counts.update(b.faceAt(i), (v) => v + 1, ifAbsent: () => 1);
      }
      for (final c in counts.values) {
        expect(c.isEven && c >= 2 && c <= 6, isTrue, reason: 'seed $s: a face appears $c times');
      }
    }
  });

  test('too_few_face_types_rejected', () {
    final slots = buildLayout(TemplateId.pyramid, 60, const Footprint(7, 8));
    expect(() => deal(slots: slots, faceIds: [0, 1, 2], seed: 1), throwsArgumentError);
  });

  test('impossible_slot_set_throws_never_loops', () {
    // A pure stack of four: only the top tile is ever free.
    final slots = [for (var l = 0; l < 4; l++) Slot(0, 0, l)];
    expect(() => deal(slots: slots, faceIds: [0, 1], seed: 5), throwsA(isA<DealFailed>()));
  });

  test('shuffle_keeps_face_multiset_and_slots_and_replays', () {
    for (var s = 0; s < 200; s++) {
      final (slots, faces) = spec(s);
      final d = deal(slots: slots, faceIds: faces, seed: s);
      final b = d.board;
      final r = Pcg32(s, 3);
      final moves = r.nextInt(31);
      for (var k = 0; k < moves && b.matchablePairs().isNotEmpty; k++) {
        final options = b.matchablePairs();
        final (a, c) = options[r.nextInt(options.length)];
        b.match(a, c);
      }
      if (b.isCleared) continue;
      final before = b.presentTiles;
      final multiset = ([for (final i in before) b.faceAt(i)]..sort());
      final res = shuffle(b, s * 31 + 7);
      if (!res.possible) continue;
      expect(b.presentTiles, before);
      expect(([for (final i in b.presentTiles) b.faceAt(i)]..sort()), multiset);
      expect(b.canUndo, isFalse);
      replay(b.copy(), res.solution!, 'shuffle seed $s');
    }
  });

  // The store text says every board has a solution; a Shuffle re-deals faces, so it must keep that true.
  // Counts real shuffles (boards played part-way, then shuffled) until 1,000 have been replayed to a clear.
  test('one_thousand_shuffled_boards_replay_to_clear', () {
    var shuffled = 0, unavailable = 0, s = 0;
    while (shuffled < 1000) {
      expect(s, lessThan(3000), reason: 'too few boards could be shuffled ($shuffled of $s)');
      final (slots, faces) = spec(s);
      final b = deal(slots: slots, faceIds: faces, seed: s).board;
      final r = Pcg32(s, 11);
      final moves = r.nextInt(b.remainingCount ~/ 2);
      for (var k = 0; k < moves && b.matchablePairs().isNotEmpty; k++) {
        final options = b.matchablePairs();
        final (a, c) = options[r.nextInt(options.length)];
        b.match(a, c);
      }
      s++;
      if (b.isCleared) continue;
      final res = shuffle(b, s * 7919 + 3);
      if (!res.possible) {
        unavailable++;
        continue;
      }
      replay(b.copy(), res.solution!, 'shuffled seed ${s - 1}');
      shuffled++;
    }
    // ignore: avoid_print
    print('1000 shuffles replayed from $s boards ($unavailable could not be shuffled)');
  });

  test('shuffle_unavailable_on_pure_stack', () {
    final b = stacked([Slot(0, 0, 0), Slot(0, 0, 1)], [4, 4]);
    expect(b.openPairs(), 0);
    expect(canShuffle(b, 1), isFalse);
    final before = b.toJson();
    expect(shuffle(b, 1).possible, isFalse);
    expect(b.toJson(), before);
  });

  test('continue_on_pure_two_stack_clears', () {
    final b = stacked([Slot(0, 0, 0), Slot(0, 0, 1)], [4, 4]);
    final r = continueMove(b, 1);
    expect(r.cleared, isTrue);
    expect(b.isCleared, isTrue);
  });

  test('continue_on_three_stack_plus_loose_tile', () {
    final b = stacked([Slot(0, 0, 0), Slot(0, 0, 1), Slot(0, 0, 2), Slot(6, 0, 0)], [1, 2, 1, 2]);
    final r = continueMove(b, 2);
    expect(r.cleared || b.openPairs() >= 1, isTrue);
  });

  bool noOverhang(Board b) {
    final g = b.geometry;
    for (final i in b.presentTiles) {
      final s = g.slot(i);
      if (s.layer == 0) continue;
      for (final (dc, dr) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
        final c = s.col + dc, r = s.row + dr;
        final ok = b.presentTiles.any((j) {
          final o = g.slot(j);
          return o.layer == s.layer - 1 && c >= o.col && c <= o.col + 1 && r >= o.row && r <= o.row + 1;
        });
        if (!ok) return false;
      }
    }
    return true;
  }

  test('continue_guarantees_open_pair_or_clear_and_no_overhang', () {
    var stuckStates = 0;
    for (var s = 0; s < 400 && stuckStates < 200; s++) {
      final (slots, faces) = spec(s);
      final b = deal(slots: slots, faceIds: faces, seed: s).board;
      final r = Pcg32(s, 11);
      // Play random legal moves until stuck or cleared.
      while (!b.isCleared && b.matchablePairs().isNotEmpty) {
        final options = b.matchablePairs();
        final (a, c) = options[r.nextInt(options.length)];
        b.match(a, c);
      }
      if (b.isCleared) continue;
      stuckStates++;
      final count = b.remainingCount;
      final res = continueMove(b, s);
      expect(res.removed.length, lessThanOrEqualTo(count));
      expect(res.cleared || b.openPairs() >= 1, isTrue, reason: 'seed $s');
      expect(noOverhang(b), isTrue, reason: 'seed $s');
      expect(b.canUndo, isFalse);
      if (!res.cleared) replay(b.copy(), res.solution, 'continue seed $s');
    }
    // ignore: avoid_print
    print('stuck states exercised: $stuckStates');
    expect(stuckStates, greaterThan(20));
  });

  test('continue_removes_at_most_six_on_ordinary_boards', () {
    for (var s = 0; s < 100; s++) {
      final (slots, faces) = spec(s);
      final b = deal(slots: slots, faceIds: faces, seed: s).board;
      if (b.remainingCount < 20) continue;
      expect(continueMove(b, s).removed.length, lessThanOrEqualTo(6), reason: 'seed $s');
    }
  });
}
