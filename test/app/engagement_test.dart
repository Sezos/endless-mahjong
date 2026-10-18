import 'package:endless_mahjong/app/state/engagement.dart';
import 'package:endless_mahjong/app/screens/settings_screen.dart';
import 'package:endless_mahjong/app/screens/sheets.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:flutter_test/flutter_test.dart';

const day = 24 * 60 * 60 * 1000;

void main() {
  final now = DateTime.utc(2026, 11, 1).millisecondsSinceEpoch;

  test('review_waits_for_the_third_win_and_never_on_the_first_day', () {
    expect(reviewDue(wins: 2, asksUtcMs: [], nowUtcMs: now, firstOpenUtcMs: now - 2 * day), isFalse);
    expect(reviewDue(wins: 3, asksUtcMs: [], nowUtcMs: now, firstOpenUtcMs: now - 2 * day), isTrue);
    expect(reviewDue(wins: 5, asksUtcMs: [], nowUtcMs: now, firstOpenUtcMs: now - 3 * 60 * 60 * 1000), isFalse);
  });

  test('review_never_within_120_days_and_at_most_twice_a_year', () {
    expect(reviewDue(wins: 9, asksUtcMs: [now - 100 * day], nowUtcMs: now, firstOpenUtcMs: 0), isFalse);
    expect(reviewDue(wins: 9, asksUtcMs: [now - 130 * day], nowUtcMs: now, firstOpenUtcMs: 0), isTrue);
    expect(reviewDue(wins: 9, asksUtcMs: [now - 300 * day, now - 150 * day], nowUtcMs: now, firstOpenUtcMs: 0), isFalse);
    expect(reviewDue(wins: 9, asksUtcMs: [now - 400 * day, now - 150 * day], nowUtcMs: now, firstOpenUtcMs: 0), isTrue);
  });

  test('reminder_offer_once_to_a_returning_player', () {
    bool due({bool asked = false, int? minutes, int wins = 2, int? first}) =>
        reminderOfferDue(asked: asked, reminderMinutes: minutes, wins: wins, firstOpenUtcMs: first ?? now - day, nowUtcMs: now);
    expect(due(), isTrue);
    expect(due(first: now - 60 * 60 * 1000), isFalse, reason: 'not on the first day');
    expect(due(wins: 1), isFalse);
    expect(due(asked: true), isFalse, reason: 'asked once, never again');
    expect(due(minutes: 9 * 60), isFalse, reason: 'already on');
  });

  test('suggested_time_is_the_next_half_hour', () {
    expect(suggestedReminderMinutes(DateTime(2026, 11, 1, 9, 5)), 9 * 60 + 30);
    expect(suggestedReminderMinutes(DateTime(2026, 11, 1, 9, 30)), 9 * 60 + 30);
    expect(suggestedReminderMinutes(DateTime(2026, 11, 1, 23, 50)), 0);
  });

  test('new_fields_survive_a_round_trip_and_old_saves_still_load', () {
    final d = SaveData.fresh()
      ..wins = 7
      ..reviewAsksUtcMs.add(now)
      ..reminderAsked = true
      ..reminderMinutes = 570;
    final back = SaveData.decode(d.encode());
    expect([back.wins, back.reviewAsksUtcMs, back.reminderAsked, back.reminderMinutes], [7, [now], true, 570]);
    final old = SaveData.decode('{"version":1,"level":4,"installId":"ab"}');
    expect([old.level, old.wins, old.reviewAsksUtcMs, old.reminderAsked, old.reminderMinutes], [4, 0, <int>[], false, null]);
  });

  test('report_an_ad_mail_keeps_spaces_and_new_lines', () {
    final u = mailto('mahjong@badral.dev', 'Report an ad', 'Recent ads:\n2026 banner AdMob');
    expect(u.toString(), 'mailto:mahjong@badral.dev?subject=Report%20an%20ad&body=Recent%20ads%3A%0A2026%20banner%20AdMob');
  });

  test('milestones_are_few_and_round', () {
    expect([for (var w = 1; w <= 300; w++) if (isMilestone(w)) w], [1, 10, 25, 50, 100, 200, 300]);
  });
}
