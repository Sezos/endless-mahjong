import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../state/game_controller.dart';
import '../theme/design.dart';
import '../widgets/common.dart';

/// "Watch a short video for a hint?" Every rewarded video starts here (spec §4.4), and says what it costs and gives.
Future<bool> showRewardedConfirm(BuildContext context, RewardedPlacement p) async {
  final l = AppLocalizations.of(context);
  final (String title, String body, IconData icon) = switch (p) {
    RewardedPlacement.hint => (l.watchTitleHint, l.watchBodyHint, Icons.lightbulb_rounded),
    RewardedPlacement.shuffle => (l.watchTitleShuffle, l.watchBodyShuffle, Icons.shuffle_rounded),
    RewardedPlacement.undo => (l.watchTitleUndo, l.watchBodyUndo, Icons.undo_rounded),
    RewardedPlacement.continueBoard => (l.watchTitleContinue, l.watchBodyContinue, Icons.layers_clear_rounded),
    RewardedPlacement.streakFreeze => (l.watchTitleFreeze, l.watchBodyFreeze, Icons.ac_unit_rounded),
    RewardedPlacement.themeTrial => (l.watchTitleTheme, l.watchBodyTheme, Icons.palette_rounded),
  };
  final yes = await showAppSheet<bool>(
    context,
    title: title,
    body: body,
    icon: icon,
    actions: (context) => [
      AppButton(l.watchVideo, key: const Key('watch'), icon: Icons.play_circle_fill_rounded, onPressed: () => Navigator.pop(context, true)),
      AppButton.secondary(l.noThanks, key: const Key('noThanks'), onPressed: () => Navigator.pop(context, false)),
    ],
  );
  return yes ?? false;
}

enum StuckChoice { shuffle, continueBoard, restart }

/// No open pairs: one recommended way forward and always a free one (spec §3.4). Not dismissible by a stray tap.
Future<StuckChoice?> showStuckSheet(BuildContext context, {required bool shufflePossible, required bool continueAvailable}) {
  final l = AppLocalizations.of(context);
  return showAppSheet<StuckChoice>(
    context,
    title: l.stuckTitle,
    body: shufflePossible ? l.stuckBody : '${l.stuckBody}\n\n${l.stuckShuffleImpossible}',
    icon: Icons.grid_view_rounded,
    dismissible: false,
    actions: (context) => [
      if (shufflePossible)
        AppButton(l.stuckShuffle, key: const Key('stuckShuffle'), icon: Icons.shuffle_rounded, onPressed: () => Navigator.pop(context, StuckChoice.shuffle)),
      if (continueAvailable && shufflePossible)
        AppButton.secondary(l.stuckContinue,
            key: const Key('stuckContinue'), icon: Icons.layers_clear_rounded, onPressed: () => Navigator.pop(context, StuckChoice.continueBoard))
      else if (continueAvailable)
        AppButton(l.stuckContinue,
            key: const Key('stuckContinue'), icon: Icons.layers_clear_rounded, onPressed: () => Navigator.pop(context, StuckChoice.continueBoard)),
      AppButton.tertiary(l.stuckRestart, key: const Key('stuckRestart'), icon: Icons.replay_rounded, onPressed: () => Navigator.pop(context, StuckChoice.restart)),
    ],
  );
}

/// Board cleared: a calm moment with the numbers that matter. Returns true for "Next board".
/// Wins worth a word: the first, then round numbers. Quiet: one line on the win sheet, nothing more.
bool isMilestone(int wins) => wins == 1 || wins == 10 || wins == 25 || wins == 50 || (wins >= 100 && wins % 100 == 0);

Future<bool> showWinSheet(BuildContext context, WinSummary w, GameMode mode, {int? nextLevel, int? wins, bool showTimes = true}) async {
  final l = AppLocalizations.of(context);
  final milestone = mode != GameMode.tutorial && wins != null && isMilestone(wins)
      ? (wins == 1 ? l.winMilestoneFirst : l.winMilestone(wins))
      : null;
  Widget stat(String value, String label) => Expanded(
        child: Column(children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: Type.number)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: Type.caption),
        ]),
      );
  final stats = mode == GameMode.tutorial
      ? null
      : Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(Radii.control), boxShadow: Shadows.card),
          child: Row(children: [
            stat('${w.score}', l.statScore),
            if (showTimes) stat(formatDuration(w.timeMs), l.statTime),
            if (showTimes && w.newBest)
              stat('★', l.statNewBest) // new best, never a 'you did worse'
            else if (nextLevel != null)
              stat('$nextLevel', l.statNext)
          ]),
        );
  final next = await showAppSheet<bool>(
    context,
    title: l.winTitle,
    body: milestone,
    icon: Icons.spa_rounded,
    content: stats,
    dismissible: false,
    // A light, warm veil so the bloom over the cleared board stays visible behind the sheet.
    barrierColor: const Color(0x332B2418),
    actions: (context) => [
      if (mode == GameMode.level || mode == GameMode.tutorial) ...[
        AppButton(l.nextBoard, key: const Key('nextBoard'), icon: Icons.arrow_forward_rounded, onPressed: () => Navigator.pop(context, true)),
        if (mode == GameMode.level) AppButton.tertiary(l.home, key: const Key('winHome'), icon: Icons.home_rounded, onPressed: () => Navigator.pop(context, false)),
      ] else
        AppButton(l.backHome, key: const Key('backHome'), icon: Icons.home_rounded, onPressed: () => Navigator.pop(context, false)),
    ],
  );
  return next ?? false;
}

/// "A gentle reminder?" Shown once, after a win on a later day (engagement.dart). Returns true for yes.
Future<bool> showReminderOffer(BuildContext context, String time) async {
  final l = AppLocalizations.of(context);
  final yes = await showAppSheet<bool>(
    context,
    title: l.reminderOfferTitle,
    body: l.reminderOfferBody(time),
    icon: Icons.notifications_active_rounded,
    actions: (context) => [
      AppButton(l.reminderYes, key: const Key('reminderYes'), icon: Icons.check_rounded, onPressed: () => Navigator.pop(context, true)),
      AppButton.secondary(l.noThanks, key: const Key('reminderNo'), onPressed: () => Navigator.pop(context, false)),
    ],
  );
  return yes ?? false;
}
