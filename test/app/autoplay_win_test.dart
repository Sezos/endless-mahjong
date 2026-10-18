import 'package:endless_mahjong/app/state/game_controller.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/core/layouts.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/core/solver.dart';
import 'package:flutter_test/flutter_test.dart';

/// Plays early levels with the solver's moves through the same tap API the screen uses, and expects a win:
/// a match that is shown as open must always be accepted, down to the very last pair.
void main() {
  for (final fp in const [Footprint(6, 8), Footprint(7, 8), Footprint(6, 9), Footprint(8, 6), Footprint(10, 7)]) {
    for (var level = 1; level <= 6; level++) {
      test('level_${level}_on_${fp.maxCols}x${fp.maxRows}_plays_to_a_win', () {
        final d = SaveData.fresh()..level = level..tutorialDone = true;
        final c = GameController(data: d, config: RemoteConfig.defaults(), persist: () async {}, now: () => DateTime(2026, 11, 4, 9))
          ..start(GameMode.level, fp);
        for (var k = 0; k < 200 && c.win == null; k++) {
          final b = c.board!;
          final p = bestHint(b, totalBudget: 50000);
          expect(p, isNotNull, reason: 'no move with ${b.remainingCount} tiles left, open pairs ${c.openPairs}');
          expect(c.tap(p!.$1), TapOutcome.selected);
          final second = c.tap(p.$2);
          expect(second, TapOutcome.matched, reason: 'pair refused with ${b.remainingCount} tiles left');
        }
        expect(c.win, isNotNull);
      });
    }
  }
}
