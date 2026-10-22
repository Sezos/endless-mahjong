import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../services/ads_service.dart';
import '../app.dart';
import '../screens/sheets.dart';
import '../state/game_controller.dart';
import '../theme/design.dart';

/// Asks first, then plays the rewarded video; a missing ad still grants the reward after 5 s (spec §6).
Future<bool> confirmAndWatch(BuildContext context, RewardedPlacement p) async {
  final s = AppScope.of(context);
  final yes = await showRewardedConfirm(context, p);
  if (!yes) return false;
  s.audio.pauseMusic();
  final r = await rewardedWithTimeout((ticket) => s.ads.showRewarded(p.name, ticket));
  s.audio.resumeMusic();
  return r != RewardResult.cancelled;
}

/// The banner's own shelf at the bottom of the game: separated from the helper buttons by a gap and a
/// hairline, on a quiet paper strip, so it is clearly not part of the game and never an accidental tap
/// (AdMob placement policy; Apple 2.5.18). 50 pt on phones, 90 pt on tablets.
/// [clearance] is the distance from whatever sits above the shelf to the ad itself (phase-2 brief 3D): 48 pt
/// below the Undo, Hint and Shuffle buttons in portrait, 24 pt below the board in landscape.
class BannerShelf extends StatelessWidget {
  static const belowHelpers = 48.0, belowTiles = 24.0;
  static const _inset = 6.0, _hairline = 1.0;

  final Widget banner;
  final bool tablet;
  final double clearance;
  const BannerShelf({super.key, required this.banner, required this.tablet, this.clearance = belowHelpers});

  @override
  Widget build(BuildContext context) {
    final height = tablet ? 90.0 : 50.0;
    final width = tablet ? 728.0 : 320.0;
    return Padding(
      padding: EdgeInsets.only(top: clearance - _inset - _hairline),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Palette.paper.withValues(alpha: 0.94),
          border: const Border(top: BorderSide(color: Palette.line, width: _hairline)),
        ),
        padding: const EdgeInsets.symmetric(vertical: _inset),
        alignment: Alignment.center,
        child: SizedBox(key: const Key('bannerAd'), width: width, height: height, child: banner),
      ),
    );
  }
}

/// The calm card before a between-board ad: the player always knows an ad is coming and why
/// (never an unexpected interstitial). Shows for a moment, then runs [show], then fades into the next board.
Future<void> showAdBreak(BuildContext context, Future<void> Function() show, {bool hold = false}) async {
  final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  final nav = Navigator.of(context);
  nav.push(PageRouteBuilder<void>(
    opaque: true,
    transitionDuration: Duration(milliseconds: reduce ? 0 : 280),
    reverseTransitionDuration: Duration(milliseconds: reduce ? 0 : 280),
    pageBuilder: (context, _, _) => const _AdBreakCard(),
    transitionsBuilder: (context, a, _, child) => FadeTransition(opacity: a, child: child),
  ));
  if (hold) return;
  await Future<void>.delayed(const Duration(milliseconds: 1400));
  await show();
  if (nav.mounted) nav.pop();
}

class _AdBreakCard extends StatelessWidget {
  const _AdBreakCard();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final accent = accentOf(context);
    return Scaffold(
      backgroundColor: Palette.paper,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Semantics(
            liveRegion: true,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(Icons.spa_rounded, size: 52, color: accent),
              ),
              const SizedBox(height: 22),
              Text(l.adBreakTitle, textAlign: TextAlign.center, style: Type.title),
              const SizedBox(height: 10),
              Text(l.adBreakBody, textAlign: TextAlign.center, style: Type.body.copyWith(color: Palette.inkMuted)),
              const SizedBox(height: 26),
              SizedBox(width: 44, height: 44, child: CircularProgressIndicator(strokeWidth: 3, color: accent)),
            ]),
          ),
        ),
      ),
    );
  }
}
