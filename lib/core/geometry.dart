/// Board geometry on a half-tile grid and the single free-tile predicate every rule uses.
///
/// A slot (col, row, layer) covers cols col..col+1 and rows row..row+1 of its layer. Spec §3.1.
class Slot implements Comparable<Slot> {
  final int col, row, layer;
  const Slot(this.col, this.row, this.layer);

  @override
  int compareTo(Slot o) => layer != o.layer ? layer - o.layer : (row != o.row ? row - o.row : col - o.col);

  @override
  bool operator ==(Object other) => other is Slot && other.col == col && other.row == row && other.layer == layer;

  @override
  int get hashCode => Object.hash(col, row, layer);

  @override
  String toString() => 'Slot($col, $row, $layer)';
}

/// Footprints intersect (layers ignored): both axes within one half step.
bool overlaps(Slot a, Slot b) => (a.col - b.col).abs() < 2 && (a.row - b.row).abs() < 2;

/// Slots in a fixed sorted order (layer, row, col) with adjacency precomputed once. Indices are positions in
/// that order, so iteration is deterministic everywhere.
class Geometry {
  final List<Slot> _slots;
  final Map<Slot, int> _index;
  late final List<List<int>> _above; // higher-layer slots overlapping i
  late final List<List<int>> _covers; // lower-layer slots overlapping i
  late final List<List<int>> _left; // same-layer slots touching i on the left
  late final List<List<int>> _right;

  Geometry(Iterable<Slot> slots)
      : _slots = (slots.toList()..sort()),
        _index = {} {
    for (var i = 0; i < _slots.length; i++) {
      if (_index.containsKey(_slots[i])) throw ArgumentError('duplicate slot ${_slots[i]}');
      _index[_slots[i]] = i;
    }
    final n = _slots.length;
    _above = List.generate(n, (_) => <int>[]);
    _covers = List.generate(n, (_) => <int>[]);
    _left = List.generate(n, (_) => <int>[]);
    _right = List.generate(n, (_) => <int>[]);
    for (var i = 0; i < n; i++) {
      final a = _slots[i];
      for (var j = 0; j < n; j++) {
        if (i == j) continue;
        final b = _slots[j];
        if (b.layer > a.layer && overlaps(a, b)) _above[i].add(j);
        if (b.layer < a.layer && overlaps(a, b)) _covers[i].add(j);
        if (b.layer == a.layer && (a.row - b.row).abs() < 2) {
          if (b.col == a.col - 2) _left[i].add(j);
          if (b.col == a.col + 2) _right[i].add(j);
        }
      }
    }
  }

  int get length => _slots.length;
  Slot slot(int i) => _slots[i];
  int indexOf(Slot s) => _index[s] ?? (throw ArgumentError('no slot $s'));
  List<Slot> get slots => List.unmodifiable(_slots);
  List<int> above(int i) => _above[i];
  List<int> covers(int i) => _covers[i];
  List<int> leftOf(int i) => _left[i];
  List<int> rightOf(int i) => _right[i];

  bool isCovered(int i, bool Function(int) present) => _above[i].any(present);

  bool isSideBlocked(int i, bool Function(int) present) => _left[i].any(present) && _right[i].any(present);

  /// The only free-tile rule: nothing present on any higher layer overlaps it, and at least one side is open.
  bool isFree(int i, bool Function(int) present) => !isCovered(i, present) && !isSideBlocked(i, present);
}
