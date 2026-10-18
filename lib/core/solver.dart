import 'board.dart';

/// Bounded solver (spec §3.4 hint ranking). Depth-first search over matches with a memo of dead positions;
/// "safe" moves first (a face whose every remaining tile is free can be cleared without regret).
/// The app runs it off the UI isolate with a time cap; it never decides anything the player sees except which
/// real open pair a hint points at.
enum Solvability { solvable, unsolvable, unknown }

class _Key {
  final int a, b, c; // presence bits for slots 0-47, 48-95, 96-143
  const _Key(this.a, this.b, this.c);
  @override
  bool operator ==(Object o) => o is _Key && o.a == a && o.b == b && o.c == c;
  @override
  int get hashCode => Object.hash(a, b, c);
}

class _Search {
  final Board board;
  final List<bool> present;
  final Set<_Key> dead = {};
  int budget;
  _Search(this.board, this.budget) : present = List.generate(board.geometry.length, board.isPresent);

  _Key key() {
    var a = 0, b = 0, c = 0;
    for (var i = 0; i < present.length; i++) {
      if (!present[i]) continue;
      if (i < 48) {
        a |= 1 << i;
      } else if (i < 96) {
        b |= 1 << (i - 48);
      } else {
        c |= 1 << (i - 96);
      }
    }
    return _Key(a, b, c);
  }

  bool free(int i) => present[i] && board.geometry.isFree(i, (j) => present[j]);

  List<(int, int)> moves() {
    final byFace = <int, List<int>>{};
    final remainingByFace = <int, int>{};
    for (var i = 0; i < present.length; i++) {
      if (!present[i]) continue;
      final f = board.faceAt(i);
      remainingByFace.update(f, (v) => v + 1, ifAbsent: () => 1);
      if (free(i)) (byFace[f] ??= []).add(i);
    }
    final safe = <(int, int)>[], other = <(int, int)>[];
    final faces = byFace.keys.toList()..sort();
    for (final f in faces) {
      final tiles = byFace[f]!;
      final allFree = tiles.length == remainingByFace[f];
      for (var x = 0; x < tiles.length; x++) {
        for (var y = x + 1; y < tiles.length; y++) {
          (allFree ? safe : other).add((tiles[x], tiles[y]));
        }
      }
      if (allFree && tiles.length >= 2) return [(tiles[0], tiles[1])]; // one safe move is enough
    }
    return [...safe, ...other];
  }

  /// true = solvable, false = unsolvable, null = budget ran out.
  bool? solve() {
    if (!present.contains(true)) return true;
    if (budget-- <= 0) return null;
    final k = key();
    if (dead.contains(k)) return false;
    var sawUnknown = false;
    for (final (x, y) in moves()) {
      present[x] = false;
      present[y] = false;
      final r = solve();
      present[x] = true;
      present[y] = true;
      if (r == true) return true;
      if (r == null) sawUnknown = true;
      if (budget <= 0) return null;
    }
    if (sawUnknown) return null;
    dead.add(k);
    return false;
  }
}

Solvability solve(Board b, {int nodeBudget = 20000}) {
  if (b.geometry.length > 144) throw ArgumentError('solver supports up to 144 slots');
  final r = _Search(b, nodeBudget).solve();
  return r == null ? Solvability.unknown : (r ? Solvability.solvable : Solvability.unsolvable);
}

/// A real open pair, preferring one after which the board is still solvable within the shared budget.
(int, int)? bestHint(Board b, {int totalBudget = 20000}) {
  final pairs = b.matchablePairs();
  if (pairs.isEmpty) return null;
  final search = _Search(b, totalBudget);
  (int, int)? firstUnknown;
  for (final (x, y) in pairs) {
    search.present[x] = false;
    search.present[y] = false;
    final r = search.solve();
    search.present[x] = true;
    search.present[y] = true;
    if (r == true) return (x, y);
    if (r == null) firstUnknown ??= (x, y);
    if (search.budget <= 0) break;
  }
  return firstUnknown ?? pairs.first;
}
