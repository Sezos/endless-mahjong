import 'geometry.dart';

/// Board state: which slots hold which face, move history for undo, and the open-pairs count. Spec §3.1-3.2.
class Board {
  final Geometry geometry;
  final List<int> _faces; // per slot index; -1 = empty
  final List<(int, int, int)> _history = []; // (a, b, face) per match
  int _barrier = 0; // undo never goes below this history length

  Board(this.geometry, List<int> faces) : _faces = faces {
    if (faces.length != geometry.length) throw ArgumentError('faces must have one entry per slot');
  }

  bool isPresent(int i) => _faces[i] >= 0;
  int faceAt(int i) => _faces[i];
  bool isFree(int i) => isPresent(i) && geometry.isFree(i, isPresent);
  List<int> freeTiles() => [for (var i = 0; i < _faces.length; i++) if (isFree(i)) i];
  int get remainingCount => _faces.where((f) => f >= 0).length;
  bool get isCleared => remainingCount == 0;
  List<int> get presentTiles => [for (var i = 0; i < _faces.length; i++) if (_faces[i] >= 0) i];

  /// Matches the player could make right now with no tile used twice: Σ⌊k/2⌋ over faces of free tiles.
  int openPairs() {
    final counts = <int, int>{};
    for (final i in freeTiles()) {
      counts.update(_faces[i], (v) => v + 1, ifAbsent: () => 1);
    }
    return counts.values.fold(0, (sum, k) => sum + k ~/ 2);
  }

  List<(int, int)> matchablePairs() {
    final free = freeTiles();
    return [
      for (var x = 0; x < free.length; x++)
        for (var y = x + 1; y < free.length; y++)
          if (_faces[free[x]] == _faces[free[y]]) (free[x], free[y]),
    ];
  }

  bool canMatch(int a, int b) => a != b && isFree(a) && isFree(b) && _faces[a] == _faces[b];

  void match(int a, int b) {
    if (!canMatch(a, b)) throw StateError('tiles $a and $b cannot be matched');
    _history.add((a, b, _faces[a]));
    _faces[a] = -1;
    _faces[b] = -1;
  }

  bool get canUndo => _history.length > _barrier;

  void undo() {
    if (!canUndo) return;
    final (a, b, face) = _history.removeLast();
    _faces[a] = face;
    _faces[b] = face;
  }

  /// Shuffle and Continue call this: earlier matches can no longer be undone.
  void barrier() => _barrier = _history.length;

  /// Used by shuffle and Continue to re-deal faces of tiles that are still on the board.
  void setFaces(Map<int, int> faces) {
    for (final e in faces.entries) {
      if (!isPresent(e.key)) throw StateError('slot ${e.key} is empty');
      if (e.value < 0) throw ArgumentError('face must be >= 0');
    }
    faces.forEach((i, f) => _faces[i] = f);
  }

  /// Used by Continue to take tiles off without recording a match.
  void removeTiles(Iterable<int> slots) {
    for (final i in slots) {
      if (!isPresent(i)) throw StateError('slot $i is empty');
      _faces[i] = -1;
    }
  }

  Board copy() {
    final c = Board(geometry, List.of(_faces));
    c._history.addAll(_history);
    c._barrier = _barrier;
    return c;
  }

  Map<String, Object?> toJson() => {
        'faces': List.of(_faces),
        'history': [for (final (a, b, f) in _history) [a, b, f]],
        'barrier': _barrier,
      };

  static Board fromJson(Map<String, Object?> j, Geometry g) {
    final b = Board(g, (j['faces'] as List).cast<int>().toList());
    for (final m in (j['history'] as List)) {
      final l = (m as List).cast<int>();
      b._history.add((l[0], l[1], l[2]));
    }
    b._barrier = j['barrier'] as int;
    return b;
  }
}
