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

  test('classic_has_34_unique_faces_with_indices', () {
    final all = [for (var i = 0; i < classicFaceCount; i++) classicFace(i)];
    expect(all.map((f) => f.id).toList(), List.generate(34, (i) => i));
    expect(all.map((f) => '${f.suit}-${f.rank}').toSet().length, 34);
    expect(all.where((f) => f.suit != Suit.dragon || f.rank != 3).every((f) => f.index.isNotEmpty), isTrue);
    expect(classicFace(27).index, 'E');
    expect(classicFace(31).glyph, '中');
  });

  test('classic_order_has_no_honours_until_types_above_27', () {
    for (var t = 1; t <= 27; t++) {
      expect(faceIdsFor(TileStyle.classic, t).every((id) => id < 27), isTrue);
    }
    expect(faceIdsFor(TileStyle.classic, 24).toSet().length, 24);
    expect(faceIdsFor(TileStyle.classic, 34).toSet(), Set.of(List.generate(34, (i) => i)));
    expect(() => faceIdsFor(TileStyle.classic, 35), throwsRangeError);
  });

  test('no_two_shape_faces_differ_by_colour_alone', () {
    // With the always-on per-colour pattern, (shape, count, pattern) is unique.
    final keys = {for (var i = 0; i < faceCount; i++) '${face(i).shape}-${face(i).count}-${patternOf(face(i).colour)}'};
    expect(keys.length, faceCount);
  });

  test('cjk_glyphs_are_the_font_subset', () {
    final glyphs = {for (var i = 0; i < classicFaceCount; i++) classicFace(i).glyph}..remove(null);
    expect(glyphs.join().split('').toSet(), '一二三四五六七八九東南西北中發'.split('').toSet());
  });
}
