import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../app.dart';
import '../state/game_controller.dart';
import '../theme/themes.dart';
import '../widgets/common.dart';
import 'game_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final theme = themeById(s.data.settings.themeId);
    void open(GameMode m) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => GameScreen(mode: m)));

    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: ThemedBackground(theme: theme, darken: 0.2)),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListenableBuilder(
                listenable: s.game,
                builder: (context, _) {
                  final g = s.game;
                  final streak = g.streak;
                  final previous = g.previousDailyMs;
                  return ListView(padding: const EdgeInsets.all(20), children: [
                    const SizedBox(height: 12),
                    Text(l.appTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: Colors.white, shadows: [Shadow(blurRadius: 8)])),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 84,
                      child: FilledButton(
                        key: const Key('play'),
                        onPressed: () => open(GameMode.level),
                        child: Text('${l.play} — ${l.levelN(s.data.level)}', style: const TextStyle(fontSize: 26)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    BigCard(
                      onTap: g.dailyDoneToday ? null : () => open(GameMode.daily),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Icon(Icons.wb_sunny_rounded, color: theme.accent, size: 32),
                          const SizedBox(width: 10),
                          Expanded(child: Text(l.daily, style: Theme.of(context).textTheme.titleMedium)),
                          if (g.dailyDoneToday) Icon(Icons.check_circle_rounded, color: theme.accent, size: 32),
                        ]),
                        const SizedBox(height: 8),
                        Text(g.dailyDoneToday ? l.dailyDone : (previous != null ? l.dailyBeat(formatDuration(previous)) : l.dailyNew)),
                        const SizedBox(height: 10),
                        _Shells(count: streak.count, accent: theme.accent),
                        Text(l.streakDays(streak.count)),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    BigCard(
                      onTap: g.weeklyDoneThisWeek ? null : () => open(GameMode.weekly),
                      child: Row(children: [
                        Icon(Icons.calendar_month_rounded, color: theme.accent, size: 32),
                        const SizedBox(width: 10),
                        Expanded(child: Text(l.weekly, style: Theme.of(context).textTheme.titleMedium)),
                        if (g.weeklyDoneThisWeek) Text(l.weeklyDone),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: BigCard(
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ThemesScreen())),
                          child: Column(children: [Icon(Icons.palette_rounded, color: theme.accent, size: 32), Text(l.themes)]),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: BigCard(
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                          child: Column(children: [Icon(Icons.settings_rounded, color: theme.accent, size: 32), Text(l.settings)]),
                        ),
                      ),
                    ]),
                  ]);
                },
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// The streak shown as shells: one per day, up to seven, then a number (spec §3.8).
class _Shells extends StatelessWidget {
  final int count;
  final Color accent;
  const _Shells({required this.count, required this.accent});

  @override
  Widget build(BuildContext context) {
    final shown = count.clamp(0, 7);
    return ExcludeSemantics(
      child: Wrap(spacing: 6, children: [
        for (var i = 0; i < 7; i++)
          Icon(i < shown ? Icons.spa_rounded : Icons.spa_outlined, size: 30, color: i < shown ? accent : Colors.black26),
      ]),
    );
  }
}
