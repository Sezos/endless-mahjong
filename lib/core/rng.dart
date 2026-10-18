/// Seeded random numbers that are identical on every device and Dart version.
///
/// PCG32 (XSH-RR, 64-bit state) as in the reference `pcg32_srandom_r`. Native Dart ints are 64-bit and
/// wrap on overflow, and `>>>` is the unsigned shift, so the state arithmetic matches the C reference
/// exactly. Daily and weekly boards depend on this: everyone must get the same board for a date.
class Pcg32 {
  static const int _multiplier = 6364136223846793005;
  int _state = 0;
  final int _inc;

  Pcg32(int seed, [int stream = 54]) : _inc = (stream << 1) | 1 {
    nextUint32();
    _state += seed;
    nextUint32();
  }

  int nextUint32() {
    final old = _state;
    _state = old * _multiplier + _inc;
    final xorShifted = (((old >>> 18) ^ old) >>> 27) & 0xffffffff;
    final rot = old >>> 59;
    return ((xorShifted >>> rot) | (xorShifted << ((-rot) & 31))) & 0xffffffff;
  }

  /// Uniform in 0..maxExclusive-1 without modulo bias (rejection sampling).
  int nextInt(int maxExclusive) {
    if (maxExclusive <= 0 || maxExclusive > 0x100000000) {
      throw RangeError.range(maxExclusive, 1, 0x100000000, 'maxExclusive');
    }
    final threshold = (0x100000000 - maxExclusive) % maxExclusive;
    while (true) {
      final r = nextUint32();
      if (r >= threshold) return r % maxExclusive;
    }
  }

  /// Uniform in [0, 1) with 32 bits of precision.
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Fisher-Yates, in place.
  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final t = list[i];
      list[i] = list[j];
      list[j] = t;
    }
  }
}

/// FNV-1a 32-bit hash of the UTF-16 code units; used to turn dates and names into seeds.
int seedFromString(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h;
}
