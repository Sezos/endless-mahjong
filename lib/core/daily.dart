import 'rng.dart';

/// Local calendar day as `YYYY-MM-DD`.
String dayKey(DateTime local) =>
    '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';

/// Same seed for the same local calendar date on every device. Never change the prefix: it would change
/// every past and future daily board.
int dailySeed(DateTime local) => seedFromString('daily:${dayKey(local)}');

/// ISO-8601 week key such as `2026-W42` (weeks start Monday; week 1 contains the first Thursday).
String isoWeekKey(DateTime local) {
  final date = DateTime.utc(local.year, local.month, local.day);
  final thursday = date.add(Duration(days: 4 - date.weekday));
  final firstThursday = DateTime.utc(thursday.year, 1, 1);
  final week = 1 + thursday.difference(firstThursday).inDays ~/ 7;
  return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
}

int weeklySeed(DateTime local) => seedFromString('weekly:${isoWeekKey(local)}');

const int maxFreezes = 2;

/// Daily streak: consecutive days with a cleared daily board (spec §3.8). Local days decide what "today" is;
/// the UTC instant of the last win guards against travel and clock changes:
/// - a day counts as missed only if the local-day gap is at least 2 and at least 48 h have really passed;
/// - a second win less than 20 h after the last one never counts (westward flights, same day);
/// - if the clock is now behind the last win (it was moved forward, then back), the streak re-anchors to now
///   without counting, so normal days resume the next day.
class StreakState {
  final int count;
  final String? lastDay;
  final int? lastWinUtcMs;
  final int freezes;
  final int best;

  const StreakState({required this.count, required this.lastDay, this.lastWinUtcMs, required this.freezes, required this.best});

  static const initial = StreakState(count: 0, lastDay: null, freezes: 0, best: 0);

  StreakState copyWith({int? count, String? lastDay, int? lastWinUtcMs, int? freezes, int? best}) => StreakState(
      count: count ?? this.count,
      lastDay: lastDay ?? this.lastDay,
      lastWinUtcMs: lastWinUtcMs ?? this.lastWinUtcMs,
      freezes: freezes ?? this.freezes,
      best: best ?? this.best);

  Map<String, Object?> toJson() => {'count': count, 'lastDay': lastDay, 'lastWinUtcMs': lastWinUtcMs, 'freezes': freezes, 'best': best};

  factory StreakState.fromJson(Map<String, Object?> j) => StreakState(
      count: (j['count'] as int?) ?? 0,
      lastDay: j['lastDay'] as String?,
      lastWinUtcMs: j['lastWinUtcMs'] as int?,
      freezes: (j['freezes'] as int?) ?? 0,
      best: (j['best'] as int?) ?? 0);

  @override
  bool operator ==(Object other) =>
      other is StreakState &&
      other.count == count &&
      other.lastDay == lastDay &&
      other.lastWinUtcMs == lastWinUtcMs &&
      other.freezes == freezes &&
      other.best == best;

  @override
  int get hashCode => Object.hash(count, lastDay, lastWinUtcMs, freezes, best);

  @override
  String toString() => 'StreakState($count, $lastDay, freezes $freezes, best $best)';
}

DateTime _day(String s) => DateTime.utc(int.parse(s.substring(0, 4)), int.parse(s.substring(5, 7)), int.parse(s.substring(8, 10)));
int _daysBetween(String from, String to) => _day(to).difference(_day(from)).inDays;
const _hour = 3600 * 1000;

/// Call on app start and before showing the streak. Spends a freeze on exactly one missed day, else resets.
StreakState rollover(StreakState s, String today, DateTime nowUtc) {
  final last = s.lastDay;
  if (last == null) return s;
  final localGap = _daysBetween(last, today);
  final realGapMs = s.lastWinUtcMs == null ? localGap * 24 * _hour : nowUtc.millisecondsSinceEpoch - s.lastWinUtcMs!;
  if (localGap < 2 || realGapMs < 48 * _hour) return s;
  if (s.freezes > 0 && realGapMs < 72 * _hour) {
    final yesterday = dayKey(_day(today).subtract(const Duration(days: 1)));
    return s.copyWith(lastDay: yesterday, lastWinUtcMs: nowUtc.millisecondsSinceEpoch - 24 * _hour, freezes: s.freezes - 1);
  }
  return StreakState(count: 0, lastDay: null, lastWinUtcMs: null, freezes: s.freezes, best: s.best);
}

/// Records today's cleared daily board.
StreakState recordDailyWin(StreakState s, String today, DateTime nowUtc) {
  final now = nowUtc.millisecondsSinceEpoch;
  if (s.lastWinUtcMs != null && now < s.lastWinUtcMs!) {
    // The clock is behind the last win: re-anchor without counting.
    return s.copyWith(lastDay: today, lastWinUtcMs: now);
  }
  if (s.lastDay == today) return s;
  if (s.lastDay != null && _daysBetween(s.lastDay!, today) < 0) return s;
  if (s.lastWinUtcMs != null && now - s.lastWinUtcMs! < 20 * _hour) return s;
  final rolled = rollover(s, today, nowUtc);
  final count = rolled.count + 1;
  return rolled.copyWith(count: count, lastDay: today, lastWinUtcMs: now, best: count > rolled.best ? count : rolled.best);
}

StreakState addFreeze(StreakState s) => s.copyWith(freezes: s.freezes >= maxFreezes ? maxFreezes : s.freezes + 1);
