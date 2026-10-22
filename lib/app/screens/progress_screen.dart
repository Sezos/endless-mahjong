import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../app.dart';
import '../theme/design.dart';
import '../theme/themes.dart';
import '../widgets/common.dart';
import 'settings_screen.dart';

/// "Your progress" (1.1): a quiet record of what the player has done. Big numbers, no rankings, no pressure.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  /// Boards won. The counter started in 1.1, so earlier play is estimated from levels, dailies and weeklies.
  static int boardsWon(AppServices s) {
    final d = s.data;
    final before = (d.level - 1) + d.dailyTimesMs.length + d.weeklyDone.length;
    return d.wins > before ? d.wins : before;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final d = s.data;
    final accent = accentOf(context);
    final sizes = d.bestTimesMs.keys.where((k) => k.startsWith('tiles:')).map((k) => int.parse(k.substring(6))).toList()..sort();
    final lake = themeById('lake');
    final lakeLock = themeLock(lake, dailyBoards: d.dailyTimesMs.length, premium: false, now: DateTime.now());

    Widget stat(String label, String value, IconData icon) => MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Icon(icon, color: accent, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: Type.body)),
            Text(value, style: Type.title.copyWith(fontSize: 26)),
          ]),
        ));

    Widget time(String label, int? ms) => ms == null
        ? const SizedBox.shrink()
        : MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(child: Text(label, style: Type.body)),
                Text(formatDuration(ms), style: Type.body.copyWith(fontWeight: FontWeight.w700)),
              ]),
            ),
          );

    final hasTimes = d.bestTimesMs.isNotEmpty;
    return PaperPage(
      title: l.progressTitle,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        AppCard(
          child: Column(children: [
            stat(l.progressWon, '${boardsWon(s)}', Icons.emoji_events_rounded),
            stat(l.progressLevel, '${d.level}', Icons.layers_rounded),
            stat(l.progressDaily, '${d.dailyTimesMs.length}', Icons.wb_sunny_rounded),
            stat(l.progressWeekly, '${d.weeklyDone.length}', Icons.calendar_month_rounded),
          ]),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(children: [
            stat(l.progressStreak, '${s.game.streak.count}', Icons.spa_rounded),
            stat(l.progressBestStreak, '${d.streak.best > d.streak.count ? d.streak.best : d.streak.count}', Icons.local_florist_rounded),
          ]),
        ),
        if (d.settings.showTimes) ...[
          const SizedBox(height: 16),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.progressBestTimes, style: Type.title.copyWith(fontSize: 22)),
              const SizedBox(height: 6),
              if (!hasTimes) Text(l.progressNoTimes, style: Type.caption),
              time(l.progressBestDaily, d.bestTimesMs['daily']),
              time(l.progressBestWeekly, d.bestTimesMs['weekly']),
              for (final n in sizes) time(l.progressBestTiles(n), d.bestTimesMs['tiles:$n']),
            ]),
          ),
        ],
        if (lakeLock is ThemeEarn) ...[
          const SizedBox(height: 16),
          AppCard(
            child: Row(children: [
              Icon(Icons.landscape_rounded, color: accent, size: 28),
              const SizedBox(width: 12),
              Expanded(child: Text(l.progressNextTheme(lake.name, lakeLock.remaining), style: Type.body)),
            ]),
          ),
        ],
      ]),
    );
  }
}
