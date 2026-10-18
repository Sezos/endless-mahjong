import 'package:endless_mahjong/app/app.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/core/daily.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/services/ads_service.dart';
import 'package:endless_mahjong/services/reminder_service.dart';
import 'package:endless_mahjong/services/review_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeReminder implements ReminderService {
  int? scheduledMinutes;
  List<String> bodies = [];
  bool permission = true;
  @override
  Future<void> init() async {}
  @override
  bool get ready => true;
  @override
  void Function()? onTap;
  @override
  Future<bool> launchedFromNotification() async => false;
  @override
  Future<bool> requestPermission() async => permission;
  @override
  Future<void> schedule({required int minutes, required bool doneToday, required String title, required String Function(int day) bodyFor}) async {
    scheduledMinutes = minutes;
    bodies = [for (var d = 0; d < 7; d++) bodyFor(d)];
  }
  @override
  Future<void> cancel() async => scheduledMinutes = null;
}

class FakeReview implements ReviewService {
  int asked = 0;
  @override
  Future<void> request() async => asked++;
}

Future<(AppServices, FakeReminder, FakeReview)> winOnce(WidgetTester t, SaveData data) async {
  t.view.physicalSize = const Size(402, 874) * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = AppServices.create(data: data, store: MemorySaveStore(), config: RemoteConfig.defaults(), ads: FakeAdsService());
  final reminder = FakeReminder(), review = FakeReview();
  s.reminder = reminder;
  s.review = review;
  await t.pumpWidget(MahjongApp(services: s, start: 'win'));
  for (var i = 0; i < 20; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
  await t.tap(find.byKey(const Key('nextBoard')));
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
  return (s, reminder, review);
}

SaveData returning({int wins = 1}) => SaveData.fresh()
  ..tutorialDone = true
  ..level = 5
  ..wins = wins
  ..firstOpenUtcMs = DateTime.now().toUtc().subtract(const Duration(days: 2)).millisecondsSinceEpoch;

void main() {
  testWidgets('returning_winner_is_offered_a_reminder_once_and_yes_schedules_it', (t) async {
    final (s, reminder, review) = await winOnce(t, returning());
    expect(find.text('A gentle reminder?'), findsOneWidget);
    await t.tap(find.byKey(const Key('reminderYes')));
    await t.pump(const Duration(milliseconds: 400));
    expect(s.data.reminderAsked, isTrue);
    expect(s.data.reminderMinutes, isNotNull);
    expect(reminder.scheduledMinutes, s.data.reminderMinutes);
    expect(review.asked, 0, reason: 'one ask per win');
  });

  testWidgets('third_win_asks_for_a_rating_when_the_reminder_was_already_offered', (t) async {
    final (s, _, review) = await winOnce(t, returning(wins: 2)..reminderAsked = true);
    expect(find.text('A gentle reminder?'), findsNothing);
    expect(review.asked, 1);
    expect(s.data.reviewAsksUtcMs, hasLength(1));
  });

  test('reminder_mentions_the_streak_only_on_the_next_reminder', () async {
    final today = DateTime(2026, 11, 4, 9);
    String key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final data = SaveData.fresh()
      ..reminderMinutes = 600
      ..streak = StreakState(count: 5, lastDay: key(today.subtract(const Duration(days: 1))), freezes: 0, best: 5);
    final s = AppServices.create(data: data, store: MemorySaveStore(), config: RemoteConfig.defaults(), now: () => today);
    final r = FakeReminder();
    s.reminder = r;
    await s.rescheduleReminder();
    expect(r.bodies.first, contains('5-day streak'));
    expect(r.bodies.skip(1).every((b) => !b.contains('streak')), isTrue, reason: 'later days would be untrue if today is missed');
  });

  test('a_theme_that_closes_again_falls_back_to_the_default', () {
    AppServices make(DateTime now) => AppServices.create(
        data: SaveData.fresh()..settings.themeId = 'winter', store: MemorySaveStore(), config: RemoteConfig.defaults(), now: () => now);
    expect(make(DateTime(2026, 12, 20)).activeThemeId, 'winter', reason: 'free for everyone in December');
    expect(make(DateTime(2027, 1, 3)).activeThemeId, 'garden', reason: 'Premium again after December');
  });
}
