import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The opt-in daily reminder (1.1). One quiet note a day at the player's chosen time, never on a day the daily
/// board is already done, and nothing at all until the player says yes. The next 7 days are scheduled one by one,
/// and rescheduled whenever the app opens or a board is won, so the text and the skipped days stay right.
class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  /// Called when the player taps a reminder while the app is running (set before init).
  void Function()? onTap;
  static const _channel = AndroidNotificationDetails('daily_board', 'Daily board',
      channelDescription: "One gentle note a day when the new board is ready", importance: Importance.defaultImportance);

  Future<void>? _initFuture;

  /// One shared start-up: the app and the launch check may both ask at once.
  Future<void> init() => _initFuture ??= _init();

  Future<void> _init() async {
    try {
      tzdata.initializeTimeZones();
      try {
        final local = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(local.identifier));
      } catch (e) {
        debugPrint('reminder: unknown time zone, using UTC: $e'); // better a reminder an hour off than none
        tz.setLocalLocation(tz.UTC);
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
        onDidReceiveNotificationResponse: (_) => onTap?.call(),
      );
      _ready = true;
    } catch (e) {
      debugPrint('reminder: init failed: $e');
    }
  }

  /// Asks the system for permission (only after the player said yes in our own sheet).
  Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false; // nothing could be scheduled anyway
    try {
      if (Platform.isIOS) {
        return await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
                ?.requestPermissions(alert: true, sound: true) ??
            false;
      }
      return await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    } catch (e) {
      debugPrint('reminder: permission failed: $e');
      return false;
    }
  }

  /// Schedules the next 7 reminders at [minutes] after local midnight; today is skipped when [doneToday].
  Future<void> schedule({required int minutes, required bool doneToday, required String title,
      required String Function(int day) bodyFor}) async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      await _scheduleWeek(minutes, doneToday, title, bodyFor);
    } catch (e) {
      debugPrint('reminder: scheduling failed: $e');
    }
  }

  Future<void> _scheduleWeek(int minutes, bool doneToday, String title, String Function(int day) bodyFor) async {
    final now = tz.TZDateTime.now(tz.local);
    for (var d = 0; d < 7; d++) {
      final at = tz.TZDateTime(tz.local, now.year, now.month, now.day + d, minutes ~/ 60, minutes % 60);
      if (!at.isAfter(now) || (d == 0 && doneToday)) continue;
      await _plugin.zonedSchedule(
        id: d,
        title: title,
        body: bodyFor(d),
        scheduledDate: at,
        notificationDetails: const NotificationDetails(android: _channel, iOS: DarwinNotificationDetails(presentSound: true)),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> cancel() async {
    await init();
    try {
      if (_ready) await _plugin.cancelAll();
    } catch (e) {
      debugPrint('reminder: cancel failed: $e');
    }
  }

  /// Whether the app was opened by tapping a reminder.
  Future<bool> launchedFromNotification() async {
    await init();
    try {
      return (await _plugin.getNotificationAppLaunchDetails())?.didNotificationLaunchApp ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Whether reminders can actually be scheduled on this device (Settings uses it before showing "on").
  bool get ready => _ready;
}
