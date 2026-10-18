import 'package:endless_mahjong/app/app.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/services/ads_service.dart';
import 'package:endless_mahjong/services/reminder_service.dart';
import 'package:endless_mahjong/services/review_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeReminder implements ReminderService {
  int? scheduledMinutes;
  bool permission = true;
  @override
  Future<void> init() async {}
  @override
  Future<bool> requestPermission() async => permission;
  @override
  Future<void> schedule({required int minutes, required bool doneToday, required String title, required String Function(int day) bodyFor}) async =>
      scheduledMinutes = minutes;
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
}
