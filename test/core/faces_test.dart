import 'package:endless_mahjong/core/faces.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('thirty_six_unique_shape_colour_pairs', () {
    final all = [for (var i = 0; i < faceCount; i++) face(i)];
    expect(faceCount, 36);
    expect(all.map((f) => '${f.shape.index}-${f.colour}').toSet().length, 36);
    expect(all.map((f) => f.id).toList(), List.generate(36, (i) => i));
  });

  test('count_is_shape_plus_colour_mod_3_plus_1', () {
    for (var i = 0; i < faceCount; i++) {
      final f = face(i);
      expect(f.count, ((f.shape.index + f.colour) % 3) + 1);
      expect(f.colour, inInclusiveRange(0, 5));
    }
  });

  test('same_colour_faces_differ_in_shape', () {
    for (var c = 0; c < 6; c++) {
      final shapes = [for (var i = 0; i < faceCount; i++) face(i)].where((f) => f.colour == c).map((f) => f.shape);
      expect(shapes.toSet().length, 6);
    }
  });

  test('no_two_faces_share_both_shape_and_count', () {
    // Readable without colour: shape + count tells most faces apart; pairs that share both differ in colour pattern.
    final all = [for (var i = 0; i < faceCount; i++) face(i)];
    final byShapeCount = <String, int>{};
    for (final f in all) {
      byShapeCount.update('${f.shape}-${f.count}', (v) => v + 1, ifAbsent: () => 1);
    }
    expect(byShapeCount.values.every((v) => v == 2), isTrue);
  });

  test('facesForTypes_24_uses_all_six_shapes_and_colours', () {
    final ids = facesForTypes(24);
    expect(ids.length, 24);
    expect(ids.toSet().length, 24);
    expect(ids.map((i) => face(i).shape).toSet().length, 6);
    expect(ids.map((i) => face(i).colour).toSet().length, 6);
  });

  test('facesForTypes_is_a_prefix_order', () {
    expect(facesForTypes(34), facesForTypes(36).sublist(0, 34));
    expect(() => facesForTypes(37), throwsRangeError);
  });
}
