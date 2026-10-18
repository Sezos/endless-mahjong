import 'package:endless_mahjong/core/daily.dart';
import 'package:flutter_test/flutter_test.dart';

/// UTC noon on that local day, a stand-in for "now" when the test does not care about real elapsed time.
DateTime noon(String day) => DateTime.parse('${day}T12:00:00Z');
StreakState win(StreakState s, String day, [DateTime? now]) => recordDailyWin(s, day, now ?? noon(day));
StreakState roll(StreakState s, String day, [DateTime? now]) => rollover(s, day, now ?? noon(day));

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
      var s = win(empty, '2026-10-18');
      s = win(s, '2026-10-19');
      expect(s.count, 2);
      expect(s.lastDay, '2026-10-19');
    });
    test('second_win_same_day_does_not_double_count', () {
      var s = win(empty, '2026-10-18');
      s = win(s, '2026-10-18');
      expect(s.count, 1);
    });
    test('missed_day_resets_without_freeze', () {
      var s = win(empty, '2026-10-18');
      s = roll(s, '2026-10-20');
      expect(s.count, 0);
      s = win(s, '2026-10-20');
      expect(s.count, 1);
    });
    test('freeze_covers_one_missed_day', () {
      var s = win(empty, '2026-10-18').copyWith(freezes: 1);
      s = roll(s, '2026-10-20');
      expect(s.count, 1);
      expect(s.freezes, 0);
      s = win(s, '2026-10-20');
      expect(s.count, 2);
    });
    test('freeze_does_not_cover_two_missed_days', () {
      var s = win(empty, '2026-10-18').copyWith(freezes: 1);
      s = roll(s, '2026-10-21');
      expect(s.count, 0);
      expect(s.freezes, 1, reason: 'an unspent freeze is kept');
    });
    test('rollover_same_or_next_day_changes_nothing', () {
      final s = win(empty, '2026-10-18');
      expect(roll(s, '2026-10-18'), s);
      expect(roll(s, '2026-10-19'), s);
    });
    test('streak_ignores_clock_moving_backwards', () {
      final s = win(win(empty, '2026-10-18'), '2026-10-19');
      expect(roll(s, '2026-10-10'), s);
      expect(win(s, '2026-10-10').count, s.count);
    });
    test('freezes_are_capped', () {
      var s = empty;
      for (var i = 0; i < 5; i++) {
        s = addFreeze(s);
      }
      expect(s.freezes, maxFreezes);
    });
    test('streak_survives_eastward_flight', () {
      // Won on the 18th at 20:00 UTC in Los Angeles, flew to Asia and lost a calendar day: next local day is
      // the 20th but only 30 hours have passed.
      var s = win(empty, '2026-10-18', DateTime.utc(2026, 10, 18, 20));
      s = roll(s, '2026-10-20', DateTime.utc(2026, 10, 20, 2));
      expect(s.count, 1);
      s = win(s, '2026-10-20', DateTime.utc(2026, 10, 20, 2));
      expect(s.count, 2);
    });
    test('missed_day_needs_48h', () {
      var s = win(empty, '2026-10-18', DateTime.utc(2026, 10, 18, 20));
      expect(roll(s, '2026-10-20', DateTime.utc(2026, 10, 20, 12)).count, 1, reason: '40 h');
      expect(roll(s, '2026-10-20', DateTime.utc(2026, 10, 20, 21)).count, 0, reason: '49 h');
    });
    test('westward_flight_does_not_double_count', () {
      // Won on the 19th in Tokyo, flew to Los Angeles: the local date is the 19th again, then the 20th
      // only 10 hours after the win.
      var s = win(empty, '2026-10-19', DateTime.utc(2026, 10, 19, 1));
      s = win(s, '2026-10-20', DateTime.utc(2026, 10, 19, 11));
      expect(s.count, 1, reason: 'less than 20 h of real time');
    });
    test('forward_clock_jump_then_revert', () {
      var s = win(empty, '2026-10-18', DateTime.utc(2026, 10, 18, 9));
      // Clock moved forward a week, daily played, clock put back.
      s = win(s, '2026-10-25', DateTime.utc(2026, 10, 25, 9));
      // Real next day: the win counts because real time moved on from the real previous win.
      s = win(s, '2026-10-19', DateTime.utc(2026, 10, 19, 9));
      expect(s.lastDay, '2026-10-19');
      expect(s.count, greaterThanOrEqualTo(1));
      s = win(s, '2026-10-20', DateTime.utc(2026, 10, 20, 9));
      expect(s.count, greaterThanOrEqualTo(2));
    });

    test('json_round_trip', () {
      final s = win(empty, '2026-10-18').copyWith(freezes: 1, best: 4);
      expect(StreakState.fromJson(s.toJson()), s);
    });
  });
}
