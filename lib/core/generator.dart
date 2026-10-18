import 'board.dart';
import 'geometry.dart';
import 'rng.dart';

/// Reverse dealing, the honest shuffle and Continue (spec §3.3-3.4).
///
/// Every board is dealt by repeatedly taking two tiles that are free *at the same time* off the full layout,
/// recording the pair. Faces are then assigned per recorded pair, so the recorded order replays to an empty
/// board: solvable as dealt. Shuffle and Continue re-deal the tiles still on the board the same way.
/// Determinism: integer weights, sorted slot order, no hash-ordered iteration. Same inputs, same board.
const int restartCap = 200;

class DealFailed implements Exception {
  final String message;
  DealFailed(this.message);
  @override
  String toString() => 'DealFailed: $message';
}

class Deal {
  final Board board;
  final List<(int, int)> solution;
  final int restarts;
  Deal(this.board, this.solution, this.restarts);
}

/// Integer weight for picking slot [i]: favour high layers and tiles that sit on others, so deals rarely end
/// with a lone stack.
int _weight(Geometry g, int i, List<bool> present) {
  var covering = 0;
  for (final j in g.covers(i)) {
    if (present[j]) covering++;
  }
  return 1 + 3 * g.slot(i).layer + covering;
}

int _pick(Pcg32 rng, Geometry g, List<int> candidates, List<bool> present) {
  var total = 0;
  for (final i in candidates) {
    total += _weight(g, i, present);
  }
  var r = rng.nextInt(total);
  for (final i in candidates) {
    r -= _weight(g, i, present);
    if (r < 0) return i;
  }
  return candidates.last;
}

/// Pairs that take every slot in [occupied] off [g] two free tiles at a time, or null if none was found within
/// [cap] restarts. Both tiles of a pair come from the same free set, computed before either is removed.
List<(int, int)>? redeal(Geometry g, List<int> occupied, Pcg32 rng, {int cap = restartCap, List<int>? restartsOut}) {
  final sorted = List.of(occupied)..sort();
  for (var attempt = 0; attempt <= cap; attempt++) {
    final present = List.filled(g.length, false);
    for (final i in sorted) {
      present[i] = true;
    }
    var remaining = sorted.length;
    final pairs = <(int, int)>[];
    while (remaining > 0) {
      final free = [for (final i in sorted) if (present[i] && g.isFree(i, (j) => present[j])) i];
      if (free.length < 2) break;
      final a = _pick(rng, g, free, present);
      final b = _pick(rng, g, [for (final i in free) if (i != a) i], present);
      pairs.add((a, b));
      present[a] = false;
      present[b] = false;
      remaining -= 2;
    }
    if (remaining == 0) {
      restartsOut?.add(attempt);
      return pairs;
    }
  }
  return null;
}

/// One face per recorded pair: [faceIds] spread as evenly as possible (each face 1-3 pairs), then shuffled.
List<int> _facesForPairs(int pairCount, List<int> faceIds, Pcg32 rng) {
  if (faceIds.isEmpty) throw ArgumentError('faceIds is empty');
  final used = faceIds.length > pairCount ? faceIds.sublist(0, pairCount) : faceIds;
  if (pairCount > 3 * used.length) throw ArgumentError('$pairCount pairs need at least ${(pairCount + 2) ~/ 3} face types');
  final out = [for (var k = 0; k < pairCount; k++) used[k % used.length]];
  rng.shuffle(out);
  return out;
}

/// Deals [slots] with [faceIds]. Tries [seed], then a derived fallback seed; throws [DealFailed] if both fail
/// (the caller then uses the Pyramid template, which CI proves always deals).
Deal deal({required List<Slot> slots, required List<int> faceIds, required int seed}) {
  if (slots.length.isOdd) throw ArgumentError('slot count must be even');
  final g = Geometry(slots);
  final all = List.generate(g.length, (i) => i);
  for (final s in [seed, seedFromString('fallback:$seed')]) {
    final rng = Pcg32(s);
    final restarts = <int>[];
    final pairs = redeal(g, all, rng, restartsOut: restarts);
    if (pairs == null) continue;
    final faces = List.filled(g.length, -1);
    final perPair = _facesForPairs(pairs.length, faceIds, rng);
    for (var k = 0; k < pairs.length; k++) {
      faces[pairs[k].$1] = perPair[k];
      faces[pairs[k].$2] = perPair[k];
    }
    return Deal(Board(g, faces), pairs, restarts.single);
  }
  throw DealFailed('no deal for ${slots.length} slots within $restartCap restarts (seed $seed)');
}

class ShuffleResult {
  final bool possible;
  final List<(int, int)>? solution;
  ShuffleResult(this.possible, this.solution);
}

/// Face pairs on the board: one entry per pair of identical tiles still present, sorted.
List<int> _facePairs(Board b) {
  final counts = <int, int>{};
  for (final i in b.presentTiles) {
    counts.update(b.faceAt(i), (v) => v + 1, ifAbsent: () => 1);
  }
  final faces = counts.keys.toList()..sort();
  return [for (final f in faces) for (var k = 0; k < counts[f]! ~/ 2; k++) f];
}

void _applyFaces(Board b, List<(int, int)> pairs, List<int> facePairs) {
  final assign = <int, int>{};
  for (var k = 0; k < pairs.length; k++) {
    assign[pairs[k].$1] = facePairs[k];
    assign[pairs[k].$2] = facePairs[k];
  }
  b.setFaces(assign);
}

/// Whether [shuffle] with the same seed would succeed. Pure: does not change [b].
bool canShuffle(Board b, int seed) => redeal(b.geometry, b.presentTiles, Pcg32(seed)) != null;

/// Honest shuffle: same faces, same slots, re-dealt so the board is solvable again. Changes [b] only when
/// possible, and then sets an undo barrier.
ShuffleResult shuffle(Board b, int seed) {
  final rng = Pcg32(seed);
  final pairs = redeal(b.geometry, b.presentTiles, rng);
  if (pairs == null) return ShuffleResult(false, null);
  final facePairs = _facePairs(b);
  rng.shuffle(facePairs);
  _applyFaces(b, pairs, facePairs);
  b.barrier();
  return ShuffleResult(true, pairs);
}

class ContinueResult {
  final List<int> removed; // in removal order, each uncovered when taken
  final bool cleared;
  final List<(int, int)> solution; // for what is left
  ContinueResult(this.removed, this.cleared, this.solution);
}

/// Continue: take up to 6 tiles off top-down (tallest stacks first), then re-deal what is left. If the rest
/// cannot be re-dealt, other choices of 6 are tried, and only if none works are 2 more tiles taken, so the
/// result always has an open pair or is cleared, and no tile is ever left over a gap.
ContinueResult continueMove(Board b, int seed) {
  final g = b.geometry;
  final rng = Pcg32(seed);
  final start = b.presentTiles;
  for (var take = 6;; take += 2) {
    final n = take > start.length ? start.length : take;
    for (var variant = 0; variant < 40; variant++) {
      final present = List.filled(g.length, false);
      for (final i in start) {
        present[i] = true;
      }
      final removed = <int>[];
      for (var k = 0; k < n; k++) {
        final uncovered = [for (final i in start) if (present[i] && !g.isCovered(i, (j) => present[j])) i];
        // Variant 0 is the plain rule (highest layer, then slot order); later variants break ties at random.
        uncovered.sort((x, y) {
          final d = g.slot(y).layer - g.slot(x).layer;
          return d != 0 ? d : x - y;
        });
        final top = g.slot(uncovered.first).layer;
        final tied = [for (final i in uncovered) if (g.slot(i).layer == top) i];
        final pick = variant == 0 ? tied.first : tied[rng.nextInt(tied.length)];
        removed.add(pick);
        present[pick] = false;
      }
      final rest = [for (final i in start) if (present[i]) i];
      if (rest.isEmpty) {
        b.removeTiles(removed);
        b.barrier();
        return ContinueResult(removed, true, const []);
      }
      final pairs = redeal(g, rest, Pcg32(seedFromString('continue:$seed:$take:$variant')), cap: 50);
      if (pairs == null) continue;
      // Keep the face mix: drop the most common face pairs for the tiles taken away.
      final facePairs = _facePairs(b);
      final dropCount = n ~/ 2;
      final counts = <int, int>{};
      for (final f in facePairs) {
        counts.update(f, (v) => v + 1, ifAbsent: () => 1);
      }
      for (var k = 0; k < dropCount; k++) {
        final most = counts.keys.reduce((x, y) => counts[x]! > counts[y]! || (counts[x] == counts[y] && x < y) ? x : y);
        counts[most] = counts[most]! - 1;
        if (counts[most] == 0) counts.remove(most);
      }
      final kept = [for (final f in (counts.keys.toList()..sort())) for (var k = 0; k < counts[f]!; k++) f];
      rng.shuffle(kept);
      b.removeTiles(removed);
      _applyFaces(b, pairs, kept);
      b.barrier();
      return ContinueResult(removed, false, pairs);
    }
    // Taking every tile always succeeds (rest is empty), so this only guards against a logic error.
    if (n == start.length) throw StateError('unreachable: taking every tile always succeeds');
  }
}
