import 'package:endless_mahjong/app/widgets/board_view.dart';
import 'package:endless_mahjong/core/layouts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty_or_unbounded_area_gives_default', () {
    expect(footprintFor(area: Size.zero, isTablet: false, sizeStep: 0), const Footprint(7, 8, 4));
    expect(footprintFor(area: const Size(double.infinity, 500), isTablet: false, sizeStep: 1), const Footprint(6, 8, 4));
  });

  test('portrait_phone_columns_drop_with_size_step', () {
    for (final step in [0, 1, 2]) {
      expect(footprintFor(area: const Size(390, 560), isTablet: false, sizeStep: step).maxCols, 7 - step);
    }
  });

  test('landscape_phone_is_short_and_wide', () {
    final f = footprintFor(area: const Size(620, 300), isTablet: false, sizeStep: 0);
    expect(f.maxRows, 5);
    expect(f.maxCols, greaterThanOrEqualTo(8));
  });

  test('tablet_portrait_has_more_columns', () {
    expect(footprintFor(area: const Size(1000, 1100), isTablet: true, sizeStep: 0).maxCols, 9);
  });
}
