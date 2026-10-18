import 'package:endless_mahjong/app/theme/themes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final oct = DateTime(2026, 10, 20), dec = DateTime(2026, 12, 5);
  ThemeLock lock(String id, {int daily = 0, bool premium = false, DateTime? now}) =>
      themeLock(themeById(id), dailyBoards: daily, premium: premium, now: now ?? oct);

  test('garden_and_beach_are_free', () {
    expect(lock('garden'), isA<ThemeOpen>());
    expect(lock('beach'), isA<ThemeOpen>());
  });

  test('lake_is_earned_by_seven_daily_boards_on_any_days', () {
    expect((lock('lake', daily: 3) as ThemeEarn).remaining, 4);
    expect(lock('lake', daily: 7), isA<ThemeOpen>());
  });

  test('autumn_and_winter_are_premium_and_winter_is_free_in_december', () {
    expect(lock('autumn'), isA<ThemePremium>());
    expect(lock('winter'), isA<ThemePremium>());
    expect(lock('winter', now: dec), isA<ThemeOpen>());
    expect(lock('autumn', now: dec), isA<ThemePremium>());
  });

  test('premium_opens_everything', () {
    for (final t in gameThemes) {
      expect(lock(t.id, premium: true), isA<ThemeOpen>(), reason: t.id);
    }
  });

  test('legibility_is_never_sold_the_default_theme_is_free', () {
    expect(gameThemes.first.access, ThemeAccess.free);
  });
}
