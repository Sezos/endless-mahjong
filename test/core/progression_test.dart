import 'package:endless_mahjong/core/layouts.dart';
import 'package:endless_mahjong/core/progression.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final c = RemoteConfig.defaults();
  const phone = Footprint(7, 8), largest = Footprint(5, 6), tablet = Footprint(9, 11);

  test('level_1_is_24_types_60_tiles_gentle', () {
    final s = levelSpec(1, phone, c);
    expect((s.tileTypes, s.tileCount), (24, 60));
    expect(gentleTemplates.contains(s.template), isTrue);
    for (var l = 1; l <= 4; l++) {
      expect(gentleTemplates.contains(levelSpec(l, phone, c).template), isTrue);
    }
  });

  test('level_61_is_34_types_144_tiles_on_tablet', () {
    final s = levelSpec(61, tablet, c);
    expect((s.tileTypes, s.tileCount), (34, 144));
  });

  test('every_5th_level_uses_next_band', () {
    expect(levelSpec(10, tablet, c).tileCount, greaterThan(levelSpec(11, tablet, c).tileCount));
    expect(levelSpec(10, tablet, c).tileCount, greaterThanOrEqualTo(levelSpec(14, tablet, c).tileCount));
  });

  test('template_never_repeats_consecutively_for_levels_1_to_2000', () {
    for (var l = 2; l <= 2000; l++) {
      expect(templateFor(l), isNot(templateFor(l - 1)), reason: 'level $l');
    }
  });

  test('each_block_of_12_uses_every_template', () {
    for (var b = 0; b < 20; b++) {
      expect({for (var k = 0; k < 12; k++) templateFor(5 + 12 * b + k)}.length, 12);
    }
  });

  test('templateFor_is_closed_form', () {
    final sw = Stopwatch()..start();
    templateFor(1000000);
    expect(sw.elapsedMilliseconds, lessThan(5));
  });

  test('tile_count_always_even_and_types_fit', () {
    for (final f in [phone, largest, tablet, const Footprint(11, 5)]) {
      for (var l = 1; l <= 300; l++) {
        final s = levelSpec(l, f, c);
        expect(s.tileCount.isEven, isTrue);
        expect(s.tileCount, lessThanOrEqualTo(capacity(s.template, f)), reason: 'L$l $f');
        final pairs = s.tileCount ~/ 2;
        expect(s.tileTypes <= pairs && pairs <= 3 * s.tileTypes, isTrue, reason: 'L$l $f ${s.tileTypes} types, $pairs pairs');
      }
    }
  });

  test('capacity_lowers_tile_count_at_largest_size', () {
    expect(levelSpec(80, largest, c).tileCount, lessThan(levelSpec(80, tablet, c).tileCount));
  });

  test('level_seed_is_stable', () {
    expect(levelSpec(7, phone, c).seed, levelSpec(7, tablet, c).seed);
  });

  test('daily_and_weekly_templates_hold_their_boards', () {
    for (var s = 0; s < 500; s++) {
      expect(capacity(dailyTemplate(s), squareFootprint), greaterThanOrEqualTo(dailyTiles));
      expect(capacity(weeklyTemplate(s), squareFootprint), greaterThanOrEqualTo(weeklyTiles));
    }
    expect(dailyTiles ~/ 2 <= 3 * dailyTypes && dailyTypes <= dailyTiles ~/ 2, isTrue);
    expect(weeklyTiles ~/ 2 <= 3 * weeklyTypes && weeklyTypes <= weeklyTiles ~/ 2, isTrue);
  });
}
