import 'layouts.dart';
import 'remote_config.dart';
import 'rng.dart';

/// What board a level gets (spec §3.5). Reads only the level, the screen footprint (orientation, device class,
/// tile-size setting) and the curve. Nothing about the player.
class LevelSpec {
  final int level, seed, tileTypes, tileCount;
  final TemplateId template;
  const LevelSpec({required this.level, required this.seed, required this.tileTypes, required this.tileCount, required this.template});
  @override
  String toString() => 'LevelSpec(L$level, $template, $tileCount tiles, $tileTypes types)';
}

/// Daily and weekly sizes are fixed in code (never in remote config) so a date always gives the same board.
const int dailyTiles = 96, dailyTypes = 26, weeklyTiles = 120, weeklyTypes = 32;

const List<TemplateId> _gentleOrder = [TemplateId.pyramid, TemplateId.bridge, TemplateId.gardenRows, TemplateId.bridge];

List<TemplateId> _rawBlock(int block) {
  final order = List.of(TemplateId.values);
  Pcg32(seedFromString('templates:$block')).shuffle(order);
  return order;
}

/// Block [block]'s order (levels 5+12·block .. 16+12·block). If its first template equals the previous
/// block's last, it swaps with the next one; positions 1-11 are otherwise untouched, so each block's last
/// template is its raw last and the rule needs no recursion.
List<TemplateId> _blockOrder(int block) {
  final order = _rawBlock(block);
  final previousLast = block == 0 ? _gentleOrder.last : _rawBlock(block - 1).last;
  if (order[0] == previousLast) {
    final t = order[0];
    order[0] = order[1];
    order[1] = t;
  }
  return order;
}

/// Template for [level]: gentle shapes for 1-4, then a seeded order of all twelve per block of twelve levels.
/// Closed form; never the same template on consecutive levels.
TemplateId templateFor(int level) {
  if (level < 1) throw ArgumentError('level starts at 1');
  if (level <= 4) return _gentleOrder[level - 1];
  return _blockOrder((level - 5) ~/ 12)[(level - 5) % 12];
}

(int, int) _curveAt(List<CurvePoint> curve, int level) {
  if (level <= curve.first.level) return (curve.first.types, curve.first.tiles);
  for (var k = 1; k < curve.length; k++) {
    final a = curve[k - 1], b = curve[k];
    if (level <= b.level) {
      final span = b.level - a.level, at = level - a.level;
      final types = a.types + ((b.types - a.types) * at / span).round();
      var tiles = a.tiles + ((b.tiles - a.tiles) * at / span).round();
      tiles -= tiles % 2;
      return (types, tiles);
    }
  }
  return (curve.last.types, curve.last.tiles);
}

LevelSpec levelSpec(int level, Footprint f, RemoteConfig c) {
  if (level < 1) throw ArgumentError('level starts at 1');
  final curveLevel = level % c.bandEvery == 0 ? level + c.bandEvery : level;
  var (types, tiles) = _curveAt(c.curve, curveLevel);
  var template = templateFor(level);
  if (capacity(template, f) < tiles) {
    // Another template that holds the count, in this block's order; else the roomiest template, fewer tiles.
    final block = level <= 4 ? _gentleOrder : _blockOrder((level - 5) ~/ 12);
    final fits = [for (final t in block) if (capacity(t, f) >= tiles && t != templateFor(level > 1 ? level - 1 : 1)) t];
    if (fits.isNotEmpty) {
      template = fits.first;
    } else {
      var best = TemplateId.values.first;
      for (final t in TemplateId.values) {
        if (capacity(t, f) > capacity(best, f)) best = t;
      }
      template = best;
      tiles = capacity(best, f);
    }
  }
  final pairs = tiles ~/ 2;
  if (types > pairs) types = pairs;
  return LevelSpec(level: level, seed: seedFromString('level:$level'), tileTypes: types, tileCount: tiles, template: template);
}

/// Daily board template: one that holds [dailyTiles] in the square footprint, chosen by the date's seed.
TemplateId dailyTemplate(int dailySeed) => _seeded(dailySeed, dailyTiles);
TemplateId weeklyTemplate(int weeklySeed) => _seeded(weeklySeed, weeklyTiles);

TemplateId _seeded(int seed, int tiles) {
  final fits = [for (final t in TemplateId.values) if (capacity(t, squareFootprint) >= tiles) t];
  return fits[Pcg32(seed, 9).nextInt(fits.length)];
}
