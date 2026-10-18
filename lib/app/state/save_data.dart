import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/daily.dart';
import 'settings.dart';

/// Where the save document lives. [PrefsSaveStore] in the app, [MemorySaveStore] in tests.
abstract class SaveStore {
  Future<String?> read();
  Future<void> write(String json);
}

class PrefsSaveStore implements SaveStore {
  static const key = 'save.v1';
  @override
  Future<String?> read() async => (await SharedPreferences.getInstance()).getString(key);
  @override
  Future<void> write(String json) async => (await SharedPreferences.getInstance()).setString(key, json);
}

class MemorySaveStore implements SaveStore {
  String? value;
  MemorySaveStore([this.value]);
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String json) async => value = json;
}

/// One versioned JSON document holding everything the player has (spec §2).
class SaveData {
  static const version = 1;

  final Settings settings;
  int level;
  bool tutorialDone;
  String installId; // random, never tied to a person; buckets experiments
  int? firstOpenUtcMs;
  StreakState streak;
  Map<String, int> bestTimesMs; // key: "tiles:<count>" for levels, "daily", "weekly"
  Map<String, int> dailyTimesMs; // key: YYYY-MM-DD
  Set<String> weeklyDone; // ISO week keys
  Map<String, Object?>? current; // in-progress board snapshot (GameController)
  int wins; // boards won, all modes except the tutorial
  List<int> reviewAsksUtcMs; // when the store rating prompt was requested
  bool reminderAsked; // the daily-reminder offer was shown once
  int? reminderMinutes; // daily reminder time, minutes after local midnight; null = off
  bool premium; // Premium bought (decisions D18); kept here so it works offline, re-checked by Restore

  SaveData({
    required this.settings,
    this.level = 1,
    this.tutorialDone = false,
    required this.installId,
    this.firstOpenUtcMs,
    this.streak = StreakState.initial,
    Map<String, int>? bestTimesMs,
    Map<String, int>? dailyTimesMs,
    Set<String>? weeklyDone,
    this.current,
    this.wins = 0,
    List<int>? reviewAsksUtcMs,
    this.reminderAsked = false,
    this.reminderMinutes,
    this.premium = false,
  })  : bestTimesMs = bestTimesMs ?? {},
        dailyTimesMs = dailyTimesMs ?? {},
        weeklyDone = weeklyDone ?? {},
        reviewAsksUtcMs = reviewAsksUtcMs ?? [];

  static String newInstallId([Random? random]) {
    final r = random ?? Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  factory SaveData.fresh() => SaveData(settings: Settings(), installId: newInstallId());

  Map<String, Object?> toJson() => {
        'version': version,
        'settings': settings.toJson(),
        'level': level,
        'tutorialDone': tutorialDone,
        'installId': installId,
        'firstOpenUtcMs': firstOpenUtcMs,
        'streak': streak.toJson(),
        'bestTimesMs': bestTimesMs,
        'dailyTimesMs': dailyTimesMs,
        'weeklyDone': weeklyDone.toList()..sort(),
        'current': current,
        'wins': wins,
        'reviewAsksUtcMs': reviewAsksUtcMs,
        'reminderAsked': reminderAsked,
        'reminderMinutes': reminderMinutes,
        'premium': premium,
      };

  String encode() => jsonEncode(toJson());

  /// Reads any saved version; unknown or broken documents start fresh rather than crash.
  static SaveData decode(String? source) {
    if (source == null || source.isEmpty) return SaveData.fresh();
    try {
      final j = jsonDecode(source) as Map<String, Object?>;
      final v = j['version'] as int? ?? 0;
      if (v > version) return SaveData.fresh();
      return SaveData(
        settings: Settings.fromJson((j['settings'] as Map?)?.cast<String, Object?>() ?? const {}),
        level: (j['level'] as int?) ?? 1,
        tutorialDone: j['tutorialDone'] as bool? ?? false,
        installId: j['installId'] as String? ?? newInstallId(),
        firstOpenUtcMs: j['firstOpenUtcMs'] as int?,
        streak: j['streak'] == null ? StreakState.initial : StreakState.fromJson((j['streak'] as Map).cast<String, Object?>()),
        bestTimesMs: ((j['bestTimesMs'] as Map?) ?? const {}).cast<String, int>(),
        dailyTimesMs: ((j['dailyTimesMs'] as Map?) ?? const {}).cast<String, int>(),
        weeklyDone: ((j['weeklyDone'] as List?) ?? const []).cast<String>().toSet(),
        current: (j['current'] as Map?)?.cast<String, Object?>(),
        wins: j['wins'] as int? ?? 0,
        reviewAsksUtcMs: ((j['reviewAsksUtcMs'] as List?) ?? const []).cast<int>().toList(),
        reminderAsked: j['reminderAsked'] as bool? ?? false,
        reminderMinutes: j['reminderMinutes'] as int?,
        premium: j['premium'] as bool? ?? false,
      );
    } catch (_) {
      return SaveData.fresh();
    }
  }
}
