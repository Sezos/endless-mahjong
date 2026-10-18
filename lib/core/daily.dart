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

/// Daily streak: consecutive local days with a cleared daily board.
class StreakState {
  final int count;
  final String? lastDay; // last day a daily board was cleared, or covered by a freeze
  final int freezes;
  final int best;

  const StreakState({required this.count, required this.lastDay, required this.freezes, required this.best});

  static const initial = StreakState(count: 0, lastDay: null, freezes: 0, best: 0);

  StreakState copyWith({int? count, String? lastDay, int? freezes, int? best}) => StreakState(
      count: count ?? this.count, lastDay: lastDay ?? this.lastDay, freezes: freezes ?? this.freezes, best: best ?? this.best);

  Map<String, Object?> toJson() => {'count': count, 'lastDay': lastDay, 'freezes': freezes, 'best': best};

  factory StreakState.fromJson(Map<String, Object?> j) => StreakState(
      count: (j['count'] as int?) ?? 0,
      lastDay: j['lastDay'] as String?,
      freezes: (j['freezes'] as int?) ?? 0,
      best: (j['best'] as int?) ?? 0);

  @override
  bool operator ==(Object other) =>
      other is StreakState && other.count == count && other.lastDay == lastDay && other.freezes == freezes && other.best == best;

  @override
  int get hashCode => Object.hash(count, lastDay, freezes, best);

  @override
  String toString() => 'StreakState($count, $lastDay, freezes $freezes, best $best)';
}

int _daysBetween(String from, String to) {
  DateTime parse(String s) => DateTime.utc(int.parse(s.substring(0, 4)), int.parse(s.substring(5, 7)), int.parse(s.substring(8, 10)));
  return parse(to).difference(parse(from)).inDays;
}

/// Call on app start and before showing the streak. A clock that moved backwards changes nothing.
StreakState rollover(StreakState s, String today) {
  final last = s.lastDay;
  if (last == null) return s;
  final gap = _daysBetween(last, today);
  if (gap <= 1) return s;
  if (gap == 2 && s.freezes > 0) {
    // Exactly one missed day: a freeze covers it; the streak continues from yesterday.
    final yesterday = dayKey(DateTime.utc(int.parse(today.substring(0, 4)), int.parse(today.substring(5, 7)), int.parse(today.substring(8, 10)))
        .subtract(const Duration(days: 1)));
    return s.copyWith(lastDay: yesterday, freezes: s.freezes - 1);
  }
  return StreakState(count: 0, lastDay: null, freezes: s.freezes, best: s.best);
}

/// Records today's cleared daily board. A second win the same day, or a date before the last one, is ignored.
StreakState recordDailyWin(StreakState s, String today) {
  final rolled = rollover(s, today);
  final last = rolled.lastDay;
  if (last != null && _daysBetween(last, today) <= 0) return s;
  final count = rolled.count + 1;
  return rolled.copyWith(count: count, lastDay: today, best: count > rolled.best ? count : rolled.best);
}

StreakState addFreeze(StreakState s) => s.copyWith(freezes: s.freezes >= maxFreezes ? maxFreezes : s.freezes + 1);
