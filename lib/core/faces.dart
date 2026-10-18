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
