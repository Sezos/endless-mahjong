import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/ad_policy.dart';
import '../../core/layouts.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/ads_service.dart';
import '../../services/audio_service.dart';
import '../app.dart';
import '../state/game_controller.dart';
import '../theme/themes.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'sheets.dart';

class GameScreen extends StatefulWidget {
  final GameMode mode;
  const GameScreen({super.key, required this.mode});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late AppServices s;
  bool _hasServices = false;
  GameController get c => s.game;
  Footprint? _footprint;
  bool _started = false;
  int _tutorialStep = 0;
  bool _sheetOpen = false;
  int? _stuckShownAt;
  int _lastRemaining = -1;
  Timer? _blockedTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AppScope.of(context);
    if (_hasServices && !identical(next, s)) {
      // A different app instance (tests re-pump; never in the shipped app): forget the old board.
      s.game.removeListener(_onGame);
      _started = false;
    }
    s = next;
    _hasServices = true;
    c.rewardedGate = _confirmAndWatch;
    c.removeListener(_onGame);
    c.addListener(_onGame);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    c.removeListener(_onGame);
    _blockedTimer?.cancel();
    c.pauseClock();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      c.resumeClock();
      s.audio.resumeMusic();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      c.pauseClock();
      s.audio.pauseMusic();
      s.save();
    }
  }

  void _ensureStarted(Footprint f) {
    _footprint = f;
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!(c.hasBoard && c.mode == widget.mode && c.win == null)) c.start(widget.mode, f);
      c.resumeClock();
      s.audio.playMusic(themeById(s.data.settings.themeId).music);
    });
  }

  Future<bool> _confirmAndWatch(RewardedPlacement p) async {
    final yes = await showRewardedConfirm(context, p);
    if (!yes) return false;
    s.audio.pauseMusic();
    final r = await rewardedWithTimeout(() => s.ads.showRewarded(p.name));
    s.audio.resumeMusic();
    return r != RewardResult.cancelled;
  }

  void _onGame() {
    if (!mounted) return;
    final b = c.board;
    if (b != null && b.remainingCount != _lastRemaining) {
      if (_lastRemaining != -1 && b.remainingCount < _lastRemaining) {
        s.audio.play(Sfx.match);
        s.audio.haptic();
      }
      _lastRemaining = b.remainingCount;
    }
    if (c.blocked != null) {
      s.audio.play(Sfx.error);
      _blockedTimer?.cancel();
      _blockedTimer = Timer(const Duration(seconds: 2), c.clearBlocked);
    }
    if (_sheetOpen) return;
    if (c.win != null) {
      _sheetOpen = true;
      s.audio.play(Sfx.win);
      WidgetsBinding.instance.addPostFrameCallback((_) => _showWin());
    } else if (c.stuck && _stuckShownAt != c.version) {
      _stuckShownAt = c.version;
      _sheetOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _showStuck());
    }
  }

  Future<void> _showWin() async {
    final mode = c.mode!;
    final next = await showWinSheet(context, c.win!, mode);
    _sheetOpen = false;
    if (!mounted) return;
    if (mode == GameMode.level || mode == GameMode.tutorial) {
      if (next) {
        if (mode == GameMode.tutorial) {
          // First win: the game is understood. Ads and measurement may start from the next board (spec §6).
          await s.ads.start();
          c.start(GameMode.level, _footprint!);
          if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const GameScreen(mode: GameMode.level)));
          return;
        }
        await c.nextBoard(_footprint!);
        return;
      }
    }
    c.closeBoard();
    _goHome();
  }

  Future<void> _showStuck() async {
    final choice = await showStuckSheet(context, shufflePossible: c.shufflePossible, continueAvailable: c.continueAvailable);
    _sheetOpen = false;
    if (!mounted) return;
    switch (choice) {
      case StuckChoice.shuffle:
        await c.requestShuffle();
        s.audio.play(Sfx.shuffle);
      case StuckChoice.continueBoard:
        await c.requestContinue();
      case StuckChoice.restart:
        c.restartBoard();
      case null:
        break;
    }
  }

  void _goHome() {
    s.save();
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = s.data.settings;
    final theme = themeById(settings.themeId);
    final palette = TilePalette.forTheme(theme, highContrast: settings.highContrast);
    final media = MediaQuery.of(context);
    final isTablet = media.size.shortestSide >= 600;
    final landscape = media.size.width > media.size.height;
    // The slot exists only while a real banner is showing: an empty reserved strip looks unfinished.
    final showBanner = widget.mode != GameMode.tutorial && !(s.entitlements.adsRemoved || s.entitlements.gold) && s.ads.bannerAvailable;
    final bannerHeight = isTablet ? 90.0 : 50.0;

    Widget board = LayoutBuilder(builder: (context, box) {
      _ensureStarted(widget.mode == GameMode.daily || widget.mode == GameMode.weekly
          ? squareFootprint
          : footprintFor(area: box.biggest, isTablet: isTablet, sizeStep: settings.sizeStep));
      return Padding(
        padding: const EdgeInsets.all(8),
        child: BoardView(
          controller: c,
          style: settings.style,
          palette: palette,
          accent: theme.accent,
          highlightFree: settings.highlightFree && widget.mode != GameMode.tutorial,
          onTap: (i) {
            s.audio.play(Sfx.click);
            c.tap(i);
          },
        ),
      );
    });

    final helpers = ListenableBuilder(
      listenable: c,
      builder: (context, _) => _HelperBar(c: c, s: s, accent: theme.accent, vertical: landscape, leftHanded: settings.leftHanded),
    );

    final topBar = ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final title = switch (widget.mode) {
          GameMode.daily => l.daily,
          GameMode.weekly => l.weekly,
          GameMode.tutorial => l.appTitle,
          GameMode.level => l.levelN(c.setup?.level ?? s.data.level),
        };
        const shadow = [Shadow(color: Color(0x99000000), blurRadius: 8, offset: Offset(0, 1))];
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
          child: Row(children: [
            if (widget.mode != GameMode.tutorial)
              RoundIconButton(icon: Icons.home_rounded, tooltip: l.home, onPressed: _goHome)
            else
              const SizedBox(width: 52),
            Expanded(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, shadows: shadow)),
                const SizedBox(height: 4),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(20)),
                    child: Text(l.openPairs(c.openPairs), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ),
            if (widget.mode != GameMode.tutorial)
              RoundIconButton(
                icon: Icons.settings_rounded,
                tooltip: l.settings,
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
              )
            else
              const SizedBox(width: 52),
          ]),
        );
      },
    );

    final blockedNote = ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final b = c.blocked;
        if (b == null) return const SizedBox.shrink();
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(12)),
            child: Text(b.$2 == BlockReason.covered ? l.blockedCovered : l.blockedSides,
                style: const TextStyle(color: Colors.white, fontSize: 20)),
          ),
        );
      },
    );

    final tutorial = widget.mode == GameMode.tutorial && _tutorialStep < 3
        ? _TutorialCard(
            step: _tutorialStep,
            onNext: () => setState(() => _tutorialStep++),
          )
        : const SizedBox.shrink();

    final boardArea = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      tutorial,
      Expanded(child: Stack(fit: StackFit.expand, children: [Positioned.fill(child: board), blockedNote])),
    ]);

    final banner = showBanner
        ? Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            SizedBox(height: bannerHeight, width: double.infinity), // MAX banner sits here (Task 15)
          ])
        : const SizedBox(height: 8);

    if (landscape) {
      final rail = SizedBox(
        width: isTablet ? 240 : 200,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ListenableBuilder(
              listenable: c,
              builder: (context, _) => FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(l.openPairs(c.openPairs), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(child: helpers),
            if (widget.mode != GameMode.tutorial)
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                IconButton(iconSize: 32, tooltip: l.home, color: Colors.white, icon: const Icon(Icons.home_rounded), onPressed: _goHome),
                IconButton(
                  iconSize: 32,
                  tooltip: l.settings,
                  color: Colors.white,
                  icon: const Icon(Icons.settings_rounded),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                ),
              ]),
          ]),
        ),
      );
      return Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          Positioned.fill(child: ThemedBackground(theme: theme)),
          SafeArea(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (settings.leftHanded) rail,
              Expanded(child: Column(children: [Expanded(child: boardArea), banner])),
              if (!settings.leftHanded) rail,
            ]),
          ),
        ]),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(child: ThemedBackground(theme: theme)),
        SafeArea(
          child: Column(children: [
            topBar,
            Expanded(child: Column(children: [
              Expanded(child: boardArea),
              Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 0), child: helpers),
            ])),
            banner,
          ]),
        ),
      ]),
    );
  }
}

class _HelperBar extends StatelessWidget {
  final GameController c;
  final AppServices s;
  final Color accent;
  final bool vertical, leftHanded;
  const _HelperBar({required this.c, required this.s, required this.accent, required this.vertical, required this.leftHanded});

  String? _badge(AppLocalizations l, Cost cost, int free) => switch (cost) {
        Cost.free => l.freeCount(free),
        Cost.rewarded => l.video,
        Cost.none => l.noneLeft,
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final gold = s.entitlements.gold;
    final a = c.allowances;
    final hintCost = c.hintCost(), undoCost = c.undoCost(), shuffleCost = c.shuffleCost();
    final playing = c.hasBoard && c.win == null && !c.busy;
    final buttons = [
      HelperButton(
        icon: Icons.undo_rounded,
        label: l.undo,
        badge: undoCost == Cost.free && !gold ? l.freeCount(a.freeUndos) : (undoCost == Cost.rewarded ? null : null),
        showVideo: undoCost == Cost.rewarded,
        accent: accent,
        compact: vertical,
        onPressed: playing && c.canUndo ? c.requestUndo : null,
      ),
      HelperButton(
        icon: Icons.lightbulb_rounded,
        label: l.hint,
        badge: gold ? null : (hintCost == Cost.none ? l.noneLeft : (hintCost == Cost.free ? _badge(l, hintCost, a.freeHints) : null)),
        showVideo: hintCost == Cost.rewarded,
        accent: accent,
        compact: vertical,
        onPressed: playing && hintCost != Cost.none && c.openPairs > 0 ? c.requestHint : null,
      ),
      HelperButton(
        icon: Icons.shuffle_rounded,
        label: l.shuffle,
        badge: shuffleCost == Cost.free && !gold ? l.freeCount(a.freeShuffles) : null,
        showVideo: shuffleCost == Cost.rewarded,
        accent: accent,
        compact: vertical,
        onPressed: playing && c.shufflePossible
            ? () async {
                await c.requestShuffle();
                s.audio.play(Sfx.shuffle);
              }
            : null,
      ),
    ];
    final ordered = leftHanded && !vertical ? buttons.reversed.toList() : buttons;
    if (vertical) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final b in ordered) Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: b)),
      ]);
    }
    return Row(children: [
      for (final b in ordered) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: b)),
    ]);
  }
}

class _TutorialCard extends StatelessWidget {
  final int step;
  final VoidCallback onNext;
  const _TutorialCard({required this.step, required this.onNext});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = [l.tutorial1, l.tutorial2, l.tutorial3][step];
    return Padding(
      padding: const EdgeInsets.all(12),
      child: BigCard(
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF1F2328)))),
          const SizedBox(width: 12),
          FilledButton(onPressed: onNext, child: Text(step < 2 ? l.tutorialNext : l.tutorialGotIt)),
        ]),
      ),
    );
  }
}
