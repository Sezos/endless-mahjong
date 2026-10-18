/// When to ask for a store rating and when to offer the daily reminder (1.1). Pure rules, tested; the screens
/// only ask. Both are rare and gentle: never at a loss, never twice in one visit, never on the first day.
library;

const _day = 24 * 60 * 60 * 1000;

/// The store rating prompt: after the third win at the earliest, at most twice a year, never within 120 days of
/// the last ask (Apple shows its sheet at most three times a year anyway; we ask less).
bool reviewDue({required int wins, required List<int> asksUtcMs, required int nowUtcMs, int? firstOpenUtcMs}) {
  if (wins < 3) return false;
  if (firstOpenUtcMs == null || nowUtcMs - firstOpenUtcMs < 20 * 60 * 60 * 1000) return false; // never on the first day
  final lastYear = asksUtcMs.where((t) => nowUtcMs - t < 365 * _day).toList();
  if (lastYear.length >= 2) return false;
  return lastYear.every((t) => nowUtcMs - t >= 120 * _day);
}

/// The daily-reminder offer: once, to a player who came back on a later day and has won at least twice.
bool reminderOfferDue({required bool asked, required int? reminderMinutes, required int wins,
    required int? firstOpenUtcMs, required int nowUtcMs}) {
  if (asked || reminderMinutes != null || wins < 2 || firstOpenUtcMs == null) return false;
  return nowUtcMs - firstOpenUtcMs >= 20 * 60 * 60 * 1000;
}

/// The reminder time offered first: the time the player is playing now, rounded to the next half hour, so the
/// note arrives when they already like to play.
int suggestedReminderMinutes(DateTime localNow) {
  final m = localNow.hour * 60 + localNow.minute;
  return ((m + 29) ~/ 30 * 30) % (24 * 60);
}
