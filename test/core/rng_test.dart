import 'package:endless_mahjong/core/rng.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('golden_sequence_seed_42 matches the PCG32 reference (pcg32_srandom(42, 54))', () {
    final r = Pcg32(42, 54);
    expect([for (var i = 0; i < 6; i++) r.nextUint32()],
        [0xa15c02b7, 0x7b47f409, 0xba1d3330, 0x83d2f293, 0xbfa4784b, 0xcbed606e]);
  });

  test('nextInt_is_unbiased_bounds', () {
    final r = Pcg32(7);
    final buckets = List.filled(7, 0);
    for (var i = 0; i < 70000; i++) {
      final v = r.nextInt(7);
      expect(v, inInclusiveRange(0, 6));
      buckets[v]++;
    }
    for (final b in buckets) {
      expect(b, inInclusiveRange(9000, 11000));
    }
  });

  test('nextDouble_in_unit_interval', () {
    final r = Pcg32(3);
    for (var i = 0; i < 1000; i++) {
      final d = r.nextDouble();
      expect(d >= 0 && d < 1, isTrue);
    }
  });

  test('shuffle_is_deterministic', () {
    final a = List.generate(20, (i) => i);
    final b = List.generate(20, (i) => i);
    Pcg32(99).shuffle(a);
    Pcg32(99).shuffle(b);
    expect(a, b);
    expect(a, isNot(List.generate(20, (i) => i)));
    expect(a.toSet().length, 20);
  });

  test('seedFromString is FNV-1a 32-bit and stable', () {
    expect(seedFromString(''), 0x811c9dc5);
    expect(seedFromString('a'), 0xe40c292c);
    expect(seedFromString('2026-10-18'), seedFromString('2026-10-18'));
    expect(seedFromString('2026-10-18'), isNot(seedFromString('2026-10-19')));
  });
}
