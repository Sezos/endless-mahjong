import 'package:flutter/material.dart';

import '../../core/daily.dart';
import '../../l10n/gen/app_localizations.dart';
import '../app.dart';
import '../state/game_controller.dart';
import '../theme/design.dart';
import '../theme/themes.dart';
import '../widgets/ads_ui.dart';
import '../widgets/common.dart';
import '../widgets/preview.dart';
import 'game_screen.dart';
import 'progress_screen.dart';
import 'settings_screen.dart';

/// Home: brand lockup, the next board as the hero, then today's board with the week's streak, the weekly board
/// and themes. One column on phones, two on large screens (design review, 18 Oct).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final theme = themeById(s.activeThemeId);
    void open(GameMode m) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => GameScreen(mode: m)));

    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: ThemedBackground(theme: theme)),
        SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([s.game, s.data.settings]),
            builder: (context, _) {
              final settings = s.data.settings;
              final palette = TilePalette.forTheme(theme, highContrast: settings.highContrast || MediaQuery.highContrastOf(context));
              final wideLayout = MediaQuery.sizeOf(context).width >= 760;
              final header = Row(children: [
                // The lockup keeps its natural width, shrinking only if the screen is too narrow.
                Expanded(
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: _Lockup(accent: theme.accent, subtitle: l.brandBigTiles, markSize: wideLayout ? 72 : 56))),
                const SizedBox(width: 12),
                RoundIconButton(
                  icon: Icons.settings_rounded,
                  tooltip: l.settings,
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                ),
              ]);
              final hero = AppCard(
                padding: EdgeInsets.all(wideLayout ? 28 : 20),
                onTap: () => open(GameMode.level),
                semanticsLabel: '${l.play}, ${l.levelN(s.data.level)}',
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(l.nextBoardLabel, style: Type.caption),
                  const SizedBox(height: 4),
                  Text(l.levelN(s.data.level), style: Type.title),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: wideLayout ? (MediaQuery.sizeOf(context).height * 0.42).clamp(180.0, 440.0) : 240,
                    child: BoardPreview(
                        level: s.data.level,
                        style: settings.style,
                        palette: palette,
                        accent: theme.accent,
                        config: s.game.config,
                        tablet: MediaQuery.sizeOf(context).shortestSide >= 600,
                        landscape: MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height),
                  ),
                  const SizedBox(height: 16),
                  AppButton(l.play, key: const Key('play'), icon: Icons.play_arrow_rounded, height: 72, onPressed: () => open(GameMode.level)),
                ]),
              );
              final side = [
                _DailyCard(onOpen: () => open(GameMode.daily)),
                const SizedBox(height: 16),
                _WeeklyCard(onOpen: () => open(GameMode.weekly)),
                const SizedBox(height: 16),
                _ThemesCard(theme: theme),
                const SizedBox(height: 16),
                const _ProgressCard(),
              ];
              return LayoutBuilder(builder: (context, box) {
                final wide = box.maxWidth >= 760;
                final content = wide
                    ? ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          header,
                          const SizedBox(height: 28),
                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(flex: 11, child: hero),
                            const SizedBox(width: 24),
                            Expanded(flex: 9, child: Column(children: side)),
                          ]),
                        ]),
                      )
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [header, const SizedBox(height: 18), hero, const SizedBox(height: 16), ...side]),
                      );
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight - 36),
                    child: Center(child: content),
                  ),
                );
              });
            },
          ),
        ),
      ]),
    );
  }
}

class _Lockup extends StatelessWidget {
  final Color accent;
  final String subtitle;
  final double markSize;
  const _Lockup({required this.accent, required this.subtitle, this.markSize = 56});

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        label: 'Endless Mahjong, $subtitle',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 18, 8),
          decoration: BoxDecoration(color: Palette.card.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(Radii.card), boxShadow: Shadows.card),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            BrandMark(size: markSize, accent: accent),
            const SizedBox(width: 10),
            Flexible(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                const FittedBox(fit: BoxFit.scaleDown, child: Text('Endless Mahjong', maxLines: 1, style: Type.title)),
                Text(subtitle, maxLines: 1, style: Type.body.copyWith(color: Color.lerp(accent, Palette.ink, 0.25), fontWeight: FontWeight.w700)),
              ]),
            ),
          ]),
        ),
      );
}

class _DailyCard extends StatelessWidget {
  final VoidCallback onOpen;
  const _DailyCard({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final g = s.game;
    final accent = accentOf(context);
    final streak = g.streak;
    final done = g.dailyDoneToday;
    final previous = g.previousDailyMs;
    return AppCard(
      onTap: done ? null : onOpen,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.wb_sunny_rounded, color: accent, size: 32),
          const SizedBox(width: 10),
          Expanded(child: Text(l.todaysBoard, style: Type.title.copyWith(fontSize: 22))),
          if (done) Pill(l.dailyDone, icon: Icons.check_rounded) else Icon(Icons.chevron_right_rounded, size: 32, color: accent),
        ]),
        const SizedBox(height: 6),
        Text(previous != null && !done && s.data.settings.showTimes ? l.yourTimeYesterday(formatDuration(previous)) : l.dailyNew,
            style: Type.caption),
        const SizedBox(height: 14),
        _StreakWeek(today: g.now(), doneDays: s.data.dailyTimesMs.keys.toSet(), accent: accent),
        const SizedBox(height: 10),
        Text(streak.count == 0 ? l.streakDays(0) : l.inARow(streak.count), style: Type.body.copyWith(fontWeight: FontWeight.w700)),
        // Streak freeze: shown once there is a streak worth protecting; one optional video per freeze.
        if (streak.count >= 2) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (streak.freezes > 0) Pill(l.freezeReady(streak.freezes), icon: Icons.ac_unit_rounded),
            if (streak.freezes < 2)
              AppButton.tertiary(l.protectStreak,
                  icon: Icons.ac_unit_rounded, height: 48, onPressed: () => g.earnStreakFreeze((p) => confirmAndWatch(context, p))),
          ]),
        ],
      ]),
    );
  }
}

/// This week, Monday to Sunday: done days filled with a sprout, today ringed, days still to come light.
class _StreakWeek extends StatelessWidget {
  final DateTime today;
  final Set<String> doneDays;
  final Color accent;
  const _StreakWeek({required this.today, required this.doneDays, required this.accent});

  @override
  Widget build(BuildContext context) {
    final letters = AppLocalizations.of(context).weekdayLetters.split('');
    final monday = DateTime(today.year, today.month, today.day).subtract(Duration(days: today.weekday - 1));
    final todayKey = dayKey(today);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      for (var i = 0; i < 7; i++)
        Builder(builder: (context) {
          final day = monday.add(Duration(days: i));
          final key = dayKey(day);
          final done = doneDays.contains(key);
          final isToday = key == todayKey;
          final future = day.isAfter(today);
          return Semantics(
            label: '${letters[i]}, ${done ? 'played' : (future ? 'still to come' : 'not played')}',
            excludeSemantics: true,
            child: Column(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? accent : (future ? const Color(0xFFF1ECE2) : const Color(0xFFE3DDD1)),
                  border: isToday ? Border.all(color: accent, width: 2.5) : null,
                ),
                child: done ? const Icon(Icons.spa_rounded, color: Colors.white, size: 20) : null,
              ),
              const SizedBox(height: 4),
              Text(letters[i], style: Type.caption.copyWith(fontWeight: isToday ? FontWeight.w700 : FontWeight.w400)),
            ]),
          );
        }),
    ]);
  }
}

class _WeeklyCard extends StatelessWidget {
  final VoidCallback onOpen;
  const _WeeklyCard({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final accent = accentOf(context);
    final done = s.game.weeklyDoneThisWeek;
    final daysLeft = 8 - s.game.now().weekday;
    return AppCard(
      onTap: done ? null : onOpen,
      child: Row(children: [
        Icon(Icons.calendar_month_rounded, color: accent, size: 32),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.weekly, style: Type.title.copyWith(fontSize: 22)),
            Text(done ? l.weeklyDone : l.weeklyDaysLeft(daysLeft), style: Type.caption),
          ]),
        ),
        if (done) Pill(l.weeklyDone, icon: Icons.check_rounded) else Icon(Icons.chevron_right_rounded, size: 32, color: accent),
      ]),
    );
  }
}

class _ThemesCard extends StatelessWidget {
  final GameTheme theme;
  const _ThemesCard({required this.theme});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ThemesScreen())),
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(theme.bgSquare, width: 64, height: 64, fit: BoxFit.cover, cacheWidth: 192),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.themes, style: Type.title.copyWith(fontSize: 22)),
            Text(theme.name, style: Type.caption),
          ]),
        ),
        Icon(Icons.chevron_right_rounded, size: 32, color: accentOf(context)),
      ]),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = AppScope.of(context);
    final accent = accentOf(context);
    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProgressScreen())),
      child: Row(children: [
        Icon(Icons.emoji_events_rounded, color: accent, size: 32),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.progressTitle, style: Type.title.copyWith(fontSize: 22)),
            Text(l.progressCardBody, style: Type.caption),
          ]),
        ),
        Pill('${ProgressScreen.boardsWon(s)}', icon: Icons.check_rounded),
        const SizedBox(width: 6),
        Icon(Icons.chevron_right_rounded, size: 32, color: accent),
      ]),
    );
  }
}
