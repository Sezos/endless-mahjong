import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/ad_policy.dart';
import '../core/daily.dart';
import '../core/remote_config.dart';
import '../l10n/gen/app_localizations.dart';
import '../services/ads_service.dart';
import '../services/audio_service.dart';
import '../services/purchase_service.dart';
import '../services/reminder_service.dart';
import '../services/review_service.dart';
import '../services/widget_service.dart';
import 'screenshot_harness.dart';
import 'screens/game_screen.dart';
import 'screens/home_screen.dart';
import 'state/game_controller.dart';
import 'state/save_data.dart';
import 'theme/themes.dart';

/// Everything the screens share. Built once in main().
class AppServices {
  /// One navigator for the life of the app, so a reminder or widget tap can open today's board from anywhere.
  static final navigatorKey = GlobalKey<NavigatorState>();

  final SaveData data;
  final SaveStore store;
  final GameController game;
  final AudioService audio;
  final AdsService ads;
  final InterstitialScheduler interstitials;
  /// Premium removes banners and between-board ads and opens every theme (D18). Gold arrives in 1.2.
  Entitlements get entitlements => Entitlements(adsRemoved: data.premium);
  PurchaseService? purchases;
  /// A theme tried for one board with a short video; used by the next board only.
  String? trialThemeId;
  String get boardThemeId => trialThemeId ?? activeThemeId;

  /// From the daily reminder or the home-screen widget: straight to today's board. Not before the tutorial is
  /// done, and not if today's board is already finished (then the home screen shows it as done).
  void openTodaysBoard() {
    final nav = navigatorKey.currentState;
    if (nav == null || !data.tutorialDone || game.dailyDoneToday) return;
    nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
    nav.push(MaterialPageRoute(builder: (_) => const GameScreen(mode: GameMode.daily)));
  }

  /// The chosen theme if it is still open for this player (Winter after December, say), else the default.
  String get activeThemeId {
    final t = themeById(data.settings.themeId);
    return themeLock(t, dailyBoards: data.dailyTimesMs.length, premium: data.premium, now: game.now()) is ThemeOpen ? t.id : gameThemes.first.id;
  }
  /// The daily reminder and the store rating sheet: set in main() for the real app, null in tests.
  ReminderService? reminder;
  ReviewService? review;
  WidgetService? widget;

  /// Refreshes the next week of reminders (text, and whether today is already done). Safe to call often.
  /// Everything outside the app that shows the day: the reminder schedule and the home-screen widget.
  Future<void> refreshOutside() async {
    final today = dayKey(game.now());
    await widget?.refresh(streak: game.streak.count, doneDay: data.dailyTimesMs.containsKey(today) ? today : null);
    await rescheduleReminder();
  }

  Future<void> rescheduleReminder() async {
    final r = reminder, minutes = data.reminderMinutes;
    if (r == null) return;
    if (minutes == null) return r.cancel();
    final l = lookupAppLocalizations(const Locale('en'));
    final streak = game.streak.count, doneToday = game.dailyDoneToday;
    await r.schedule(
      minutes: minutes,
      doneToday: doneToday,
      title: l.reminderNotifTitle,
      // The streak is only true for the next reminder: today's (not yet played) or, once today is done, tomorrow's.
      bodyFor: (d) => streak >= 2 && (d == 0 || (d == 1 && doneToday)) ? l.reminderNotifBodyStreak(streak) : l.reminderNotifBody,
    );
  }

  AppServices._(this.data, this.store, this.game, this.audio, this.ads, this.interstitials);

  factory AppServices.create(
      {required SaveData data, required SaveStore store, required RemoteConfig config, AdsService? ads, Analytics? analytics, DateTime Function()? now}) {
    final clock = now ?? DateTime.now;
    final adsService = ads ?? FakeAdsService(testBanner: const String.fromEnvironment('EM_ADS') == 'test');
    final isFirstSession = data.firstOpenUtcMs == null;
    data.firstOpenUtcMs ??= clock().toUtc().millisecondsSinceEpoch;
    late AppServices services;
    final scheduler = InterstitialScheduler(
      ads: adsService,
      policy: AdPolicy(config.ads),
      sessionStart: clock(),
      isFirstSession: isFirstSession,
      adsRemoved: () => services.entitlements.adsRemoved || services.entitlements.gold,
      now: clock,
    );
    final game = GameController(
      data: data,
      config: config.forBucket(data.installId),
      persist: () => store.write(data.encode()),
      analytics: analytics ?? NullAnalytics(),
      now: clock,
    );
    services = AppServices._(data, store, game, AudioService(data.settings), adsService, scheduler);
    game.entitlements = () => services.entitlements;
    game.interstitialGate = scheduler.atNextBoard;
    data.settings.addListener(() => store.write(data.encode()));
    return services;
  }

  Future<void> save() => store.write(data.encode());
}

class AppScope extends InheritedWidget {
  final AppServices services;
  const AppScope({super.key, required this.services, required super.child});

  static AppServices of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.services;

  @override
  bool updateShouldNotify(AppScope old) => old.services != services;
}

class MahjongApp extends StatelessWidget {
  final AppServices services;
  final String start; // screenshot harness start; empty in normal runs
  const MahjongApp({super.key, required this.services, this.start = ''});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: ListenableBuilder(
        listenable: services.data.settings,
        builder: (context, _) {
          final theme = themeById(services.activeThemeId);
          return MaterialApp(
            title: 'Endless Mahjong',
            navigatorKey: AppServices.navigatorKey,
            debugShowCheckedModeBanner: false,
            theme: appThemeData(theme.accent),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            // Text follows the system size from 1.0 up to 2.0 (HIG asks for 200%); the game screen caps its own chrome
            // at 1.3 so the board keeps its room (a11y review, 18 Oct).
            // Large screens (iPad) read at arm's length on a stand: text is 1.2x there before the user's own setting.
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              final large = mq.size.shortestSide >= 700;
              final user = mq.textScaler.scale(10) / 10;
              final scale = (user * (large ? 1.2 : 1.0)).clamp(1.0, 2.0);
              return MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(scale)), child: child!);
            },
            home: start.isNotEmpty
                ? ScreenshotHarness.home(start)
                : (!services.data.tutorialDone ? const GameScreen(mode: GameMode.tutorial) : const HomeScreen()),
          );
        },
      ),
    );
  }
}
