import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../state/game_controller.dart';
import '../widgets/common.dart';

Future<T?> _sheet<T>(BuildContext context, Widget Function(BuildContext) body, {bool dismissible = true}) => showModalBottomSheet<T>(
      context: context,
      isDismissible: dismissible,
      enableDrag: dismissible,
      isScrollControlled: true,
      showDragHandle: dismissible,
      backgroundColor: const Color(0xFFFDFBF7),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), child: body(context)),
      ),
    );

/// "Watch a short video for a hint?" — every rewarded video starts here (spec §4.4).
Future<bool> showRewardedConfirm(BuildContext context, RewardedPlacement p) async {
  final l = AppLocalizations.of(context);
  final title = switch (p) {
    RewardedPlacement.hint => l.watchTitleHint,
    RewardedPlacement.shuffle => l.watchTitleShuffle,
    RewardedPlacement.undo => l.watchTitleUndo,
    RewardedPlacement.continueBoard => l.watchTitleContinue,
    RewardedPlacement.streakFreeze => l.watchTitleFreeze,
  };
  final yes = await _sheet<bool>(
    context,
    (context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 20),
      FilledButton.icon(
        key: const Key('watch'),
        icon: const Icon(Icons.play_circle_fill_rounded, size: 28),
        onPressed: () => Navigator.pop(context, true),
        label: Text(l.watchVideo),
      ),
      const SizedBox(height: 12),
      OutlinedButton(key: const Key('noThanks'), onPressed: () => Navigator.pop(context, false), child: Text(l.noThanks)),
    ]),
  );
  return yes ?? false;
}

enum StuckChoice { shuffle, continueBoard, restart }

/// No open pairs: always a free way forward (spec §3.4).
Future<StuckChoice?> showStuckSheet(BuildContext context, {required bool shufflePossible, required bool continueAvailable}) {
  final l = AppLocalizations.of(context);
  return _sheet<StuckChoice>(
    context,
    (context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.stuckTitle, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Text(l.stuckBody),
      const SizedBox(height: 20),
      if (shufflePossible)
        FilledButton.icon(
          key: const Key('stuckShuffle'),
          icon: const Icon(Icons.shuffle_rounded),
          onPressed: () => Navigator.pop(context, StuckChoice.shuffle),
          label: Text(l.stuckShuffle),
        )
      else
        Text(l.stuckShuffleImpossible, style: const TextStyle(fontStyle: FontStyle.italic)),
      if (continueAvailable) ...[
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('stuckContinue'),
          icon: const Icon(Icons.layers_clear_rounded),
          onPressed: () => Navigator.pop(context, StuckChoice.continueBoard),
          label: Text(l.stuckContinue),
        ),
      ],
      const SizedBox(height: 12),
      OutlinedButton.icon(
        key: const Key('stuckRestart'),
        icon: const Icon(Icons.replay_rounded),
        onPressed: () => Navigator.pop(context, StuckChoice.restart),
        label: Text(l.stuckRestart),
      ),
    ]),
  );
}

/// Board cleared: score, time, best, next. Returns true for "Next board".
Future<bool> showWinSheet(BuildContext context, WinSummary w, GameMode mode) async {
  final l = AppLocalizations.of(context);
  final next = await _sheet<bool>(
    context,
    dismissible: false,
    (context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // A calm bloom, not fireworks; skipped under Reduce Motion.
      TweenAnimationBuilder<double>(
        tween: Tween(begin: (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ? 1 : 0.4, end: 1),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutBack,
        builder: (context, v, child) => Opacity(opacity: v.clamp(0.0, 1.0), child: Transform.scale(scale: v, child: child)),
        child: const Icon(Icons.spa_rounded, size: 64, color: Color(0xFF4F7F6A)),
      ),
      const SizedBox(height: 8),
      Text(l.winTitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 16),
      if (mode != GameMode.tutorial) ...[
        Text(l.winScore(w.score), textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(l.winTime(formatDuration(w.timeMs)), textAlign: TextAlign.center),
        if (w.newBest)
          Text(l.winNewBest, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))
        else if (w.bestMs != null)
          Text(l.winBest(formatDuration(w.bestMs!)), textAlign: TextAlign.center),
        const SizedBox(height: 20),
      ],
      if (mode == GameMode.level || mode == GameMode.tutorial)
        FilledButton(key: const Key('nextBoard'), onPressed: () => Navigator.pop(context, true), child: Text(l.nextBoard))
      else
        FilledButton(key: const Key('backHome'), onPressed: () => Navigator.pop(context, false), child: Text(l.backHome)),
    ]),
  );
  return next ?? false;
}
