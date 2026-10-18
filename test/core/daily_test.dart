import 'package:endless_mahjong/core/daily.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('seeds', () {
    test('same_date_same_seed', () {
      expect(dailySeed(DateTime(2026, 10, 18, 7)), dailySeed(DateTime(2026, 10, 18, 23, 59)));
      expect(dailySeed(DateTime(2026, 10, 18)), isNot(dailySeed(DateTime(2026, 10, 19))));
    });
    test('golden_daily_seed_is_stable', () {
      // Changing this breaks "the same board for everyone" between app versions.
      expect(dailySeed(DateTime(2026, 10, 18)), 0x3c8a07de); // FNV-1a of 'daily:2026-10-18', computed independently
    });
    test('iso_week_boundaries', () {
      expect(isoWeekKey(DateTime(2026, 12, 31)), '2026-W53');
      expect(isoWeekKey(DateTime(2027, 1, 1)), '2026-W53');
      expect(isoWeekKey(DateTime(2027, 1, 4)), '2027-W01');
      expect(isoWeekKey(DateTime(2026, 10, 18)), '2026-W42'); // Sunday
      expect(isoWeekKey(DateTime(2026, 10, 19)), '2026-W43'); // Monday
      expect(weeklySeed(DateTime(2026, 12, 31)), weeklySeed(DateTime(2027, 1, 3)));
    });
    test('dayKey_formats_local_date', () {
      expect(dayKey(DateTime(2026, 3, 7, 23, 30)), '2026-03-07');
    });
  });

  group('streak', () {
    const empty = StreakState.initial;
    test('consecutive_wins_increment', () {
      var s = recordDailyWin(empty, '2026-10-18');
      s = recordDailyWin(s, '2026-10-19');
      expect(s.count, 2);
      expect(s.lastDay, '2026-10-19');
    });
    test('second_win_same_day_does_not_double_count', () {
      var s = recordDailyWin(empty, '2026-10-18');
      s = recordDailyWin(s, '2026-10-18');
      expect(s.count, 1);
    });
    test('missed_day_resets_without_freeze', () {
      var s = recordDailyWin(empty, '2026-10-18');
      s = rollover(s, '2026-10-20');
      expect(s.count, 0);
      s = recordDailyWin(s, '2026-10-20');
      expect(s.count, 1);
    });
    test('freeze_covers_one_missed_day', () {
      var s = recordDailyWin(empty, '2026-10-18').copyWith(freezes: 1);
      s = rollover(s, '2026-10-20');
      expect(s.count, 1);
      expect(s.freezes, 0);
      s = recordDailyWin(s, '2026-10-20');
      expect(s.count, 2);
    });
    test('freeze_does_not_cover_two_missed_days', () {
      var s = recordDailyWin(empty, '2026-10-18').copyWith(freezes: 1);
      s = rollover(s, '2026-10-21');
      expect(s.count, 0);
      expect(s.freezes, 1, reason: 'an unspent freeze is kept');
    });
    test('rollover_same_or_next_day_changes_nothing', () {
      final s = recordDailyWin(empty, '2026-10-18');
      expect(rollover(s, '2026-10-18'), s);
      expect(rollover(s, '2026-10-19'), s);
    });
    test('streak_ignores_clock_moving_backwards', () {
      final s = recordDailyWin(recordDailyWin(empty, '2026-10-18'), '2026-10-19');
      expect(rollover(s, '2026-10-10'), s);
      expect(recordDailyWin(s, '2026-10-10'), s);
    });
    test('freezes_are_capped', () {
      var s = empty;
      for (var i = 0; i < 5; i++) {
        s = addFreeze(s);
      }
      expect(s.freezes, maxFreezes);
    });
    test('json_round_trip', () {
      final s = recordDailyWin(empty, '2026-10-18').copyWith(freezes: 1, best: 4);
      expect(StreakState.fromJson(s.toJson()), s);
    });
  });
}
