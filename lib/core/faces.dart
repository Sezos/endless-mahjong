/// The glyph face set: 6 shapes × 6 colours, each shape-colour pair used once, plus 1-3 marks.
///
/// Count = ((shape + colour) mod 3) + 1, so two faces that share a colour always differ in shape, and two
/// faces that share shape and count differ in colour (and, in colour-blind mode, in the mark's pattern).
enum Shape { circle, square, triangle, diamond, star, flower }

class FaceSpec {
  final int id;
  final Shape shape;
  final int colour; // 0..5, index into the active palette
  final int count; // 1..3 marks

  const FaceSpec._(this.id, this.shape, this.colour, this.count);
}

const int faceCount = 36;

final List<FaceSpec> _faces = List.unmodifiable([
  for (var id = 0; id < faceCount; id++)
    FaceSpec._(id, Shape.values[id ~/ 6], id % 6, ((id ~/ 6 + id % 6) % 3) + 1),
]);

FaceSpec face(int id) => _faces[id];

/// Face ids in an order where every block of six covers all six shapes and all six colours, so any level's
/// first `types` faces are as varied as possible. Level 1 uses 24, level 60 uses 34.
final List<int> _spreadOrder = List.unmodifiable([
  for (var k = 0; k < faceCount; k++) (k % 6) * 6 + (k % 6 + k ~/ 6) % 6,
]);

List<int> facesForTypes(int types) {
  if (types < 1 || types > faceCount) throw RangeError.range(types, 1, faceCount, 'types');
  return _spreadOrder.sublist(0, types);
}

/// Which drawing the player sees. Classic is the default (spec §3.7); shapes is the "Simple shapes" option.
/// classic: drawn traditional tiles; shapes: six shapes; numbers: one large digit per tile (same faces as classic).
enum TileStyle { classic, shapes, numbers }

enum Suit { dots, bamboo, characters, wind, dragon }

/// Classic face: our own vector drawing of a traditional tile, plus a large corner index so it reads without
/// knowing the characters. Ids 0-8 dots 1-9, 9-17 bamboo 1-9, 18-26 characters 1-9, 27-30 winds E S W N,
/// 31-33 dragons red, green, white.
class ClassicFace {
  final int id;
  final Suit suit;
  final int rank; // 1-9 for numbered suits; 1-4 winds (E S W N); 1-3 dragons (red, green, white)
  final String index; // corner label
  final String? glyph; // CJK character drawn on characters, winds and red/green dragons

  const ClassicFace._(this.id, this.suit, this.rank, this.index, this.glyph);
}

const int classicFaceCount = 34;
const _numerals = ['一', '二', '三', '四', '五', '六', '七', '八', '九'];

final List<ClassicFace> _classic = List.unmodifiable([
  for (var r = 1; r <= 9; r++) ClassicFace._(r - 1, Suit.dots, r, '$r', null),
  for (var r = 1; r <= 9; r++) ClassicFace._(8 + r, Suit.bamboo, r, '$r', null),
  for (var r = 1; r <= 9; r++) ClassicFace._(17 + r, Suit.characters, r, '$r', _numerals[r - 1]),
  ClassicFace._(27, Suit.wind, 1, 'E', '東'),
  ClassicFace._(28, Suit.wind, 2, 'S', '南'),
  ClassicFace._(29, Suit.wind, 3, 'W', '西'),
  ClassicFace._(30, Suit.wind, 4, 'N', '北'),
  ClassicFace._(31, Suit.dragon, 1, 'R', '中'),
  ClassicFace._(32, Suit.dragon, 2, 'G', '發'),
  ClassicFace._(33, Suit.dragon, 3, '', null),
]);

ClassicFace classicFace(int id) => _classic[id];

/// Classic order: ranks interleaved across the three numbered suits (dots 1, bamboo 1, characters 1, dots 2, …),
/// then winds, then dragons, so early levels use only numbered tiles.
final List<int> _classicOrder = List.unmodifiable([
  for (var r = 0; r < 9; r++) ...[r, 9 + r, 18 + r],
  27, 28, 29, 30, 31, 32, 33,
]);

/// Face ids for [types] distinct faces in [style]. Shapes allow up to 36, classic up to 34.
List<int> faceIdsFor(TileStyle style, int types) {
  if (style == TileStyle.shapes) return facesForTypes(types);
  if (types < 1 || types > classicFaceCount) throw RangeError.range(types, 1, classicFaceCount, 'types');
  return _classicOrder.sublist(0, types);
}

/// Pattern inside shape marks, always on: one per colour, so no two shape faces differ by colour alone.
int patternOf(int colour) => colour;
