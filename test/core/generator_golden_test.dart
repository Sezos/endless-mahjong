import 'package:endless_mahjong/core/generator.dart';
import 'package:endless_mahjong/core/layouts.dart';
import 'package:endless_mahjong/core/rng.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hash of a dealt board for template [t] at the daily size. If this test fails, a code change altered dealt
/// boards: daily and weekly boards would differ between app versions. Never update these values to make the
/// test pass; restore the old behaviour or add a new template instead.
String boardHash(TemplateId t, int seed) {
  final d = deal(slots: buildLayout(t, 96, squareFootprint), faceIds: List.generate(26, (i) => i), seed: seed);
  final text = [
    for (var i = 0; i < d.board.geometry.length; i++) '${d.board.geometry.slot(i)}=${d.board.faceAt(i)}',
  ].join(';');
  return seedFromString(text).toRadixString(16).padLeft(8, '0');
}

const golden = <String>['21373eae', 'b545b828', '0e1de6b6', '49fc8a9e', '0af0c179', 'af7e9d9a', '06e89108', 'aadadb36', '77493484', 'bbdcd622', '4330e607', '9207ec36'];

void main() {
  test('golden_board_hashes', () {
    final now = [for (final t in TemplateId.values) boardHash(t, 20261018 + t.index)];
    // ignore: avoid_print
    if (golden.isEmpty) print(now.map((h) => "'$h'").join(', '));
    expect(now, golden);
  });
}
