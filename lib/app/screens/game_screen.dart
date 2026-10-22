import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/ad_policy.dart';
import '../../core/layouts.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/audio_service.dart';
import '../../services/screen_awake.dart';
import '../app.dart';
import '../state/engagement.dart';
import '../state/game_controller.dart';
import '../theme/design.dart';
import '../theme/themes.dart';
import '../widgets/ads_ui.dart';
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
  /// The banner steps aside for the win celebration and everything up to the next board, the stuck sheet, and
  /// any page opened over the board, such as Settings and the shop (phase-2 brief 3D). One flag per reason, so a
  /// flow that hands over to another (a restart during the celebration that leaves the board stuck) never
  /// brings the banner back early.
  bool _asideForWin = false, _asideForStuck = false, _asideForPage = false;
  bool get _bannerAside => _asideForWin || _asideForStuck || _asideForPage;
  int? _stuckShownAt;
  int _lastRemaining = -1;
  Timer? _blockedTimer;
  (int, BlockReason)? _lastBlocked;

  final _awake = ScreenAwake();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _awake.touch();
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
    c.rewardedGate = (p) => confirmAndWatch(context, p);
    c.interstitialGate = _adBreak;
    c.removeListener(_onGame);
    c.addListener(_onGame);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _awake.release();
    s.trialThemeId = null; // a tried theme lasts one board
    c.removeListener(_onGame);
    _blockedTimer?.cancel();
    c.pauseClock();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _awake.touch();
      c.resumeClock();
      s.audio.resumeMusic();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      c.pauseClock();
      _awake.release();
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
      if (widget.mode == GameMode.tutorial) c.guideHint();
      c.resumeClock();
      s.audio.playMusic(themeById(s.boardThemeId).music);
    });
  }

  void _aside({bool? win, bool? stuck, bool? page}) {
    if (!mounted) return;
    setState(() {
      _asideForWin = win ?? _asideForWin;
      _asideForStuck = stuck ?? _asideForStuck;
      _asideForPage = page ?? _asideForPage;
    });
  }

  Future<void> _openSettings() async {
    _aside(page: true);
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    _aside(page: false);
  }

  /// "Next board" after a level win: if the policy allows an interstitial, the ad-break card first.
  Future<void> _adBreak(int level) async {
    if (!mounted || !s.interstitials.due(level)) return;
    s.audio.pauseMusic();
    await showAdBreak(context, () => s.interstitials.show());
    s.audio.resumeMusic();
  }

  void _onGame() {
    if (!mounted) return;
    final b = c.board;
    if (b != null && b.remainingCount != _lastRemaining) {
      if (_lastRemaining != -1 && b.remainingCount < _lastRemaining) {
        s.audio.play(Sfx.match);
        s.audio.haptic(Haptic.match);
        announce(context, AppLocalizations.of(context).openPairs(c.openPairs));
        // The tutorial's first lesson ends with the first match.
        if (widget.mode == GameMode.tutorial && _tutorialStep == 0) setState(() => _tutorialStep = 1);
      }
      _lastRemaining = b.remainingCount;
    }
    final blocked = c.blocked;
    if (blocked != null && blocked != _lastBlocked) {
      s.audio.play(Sfx.error);
      s.audio.haptic(Haptic.blocked);
      final l = AppLocalizations.of(context);
      announce(context, blocked.$2 == BlockReason.covered ? l.blockedCovered : l.blockedSides);
      _blockedTimer?.cancel();
      _blockedTimer = Timer(const Duration(seconds: 5), c.clearBlocked);
    }
    _lastBlocked = blocked;
    if (_sheetOpen) return;
    if (c.win != null) {
      _sheetOpen = true;
      _aside(win: true);
      s.refreshOutside(); // today's reminder and the widget, even if the app is closed on the win sheet
      s.audio.play(Sfx.win);
      s.audio.haptic(Haptic.win);
      // Let the last pair float away and the bloom rise before the sheet (a moment, not a pop-up).
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      Future<void>.delayed(Duration(milliseconds: reduce ? 150 : 800), () {
        if (mounted) _showWin();
      });
    } else if (c.stuck && _stuckShownAt != c.version) {
      _stuckShownAt = c.version;
      _sheetOpen = true;
      _aside(stuck: true);
      WidgetsBinding.instance.addPostFrameCallback((_) => _showStuck());
      // A still screen (nothing animating) may never draw another frame on its own: ask for one.
      WidgetsBinding.instance.scheduleFrame();
    }
  }

  Future<void> _showWin() async {
    try {
      await _winFlow();
    } finally {
      _aside(win: false); // back with the next board (after any ad break)
    }
  }

  Future<void> _winFlow() async {
    final win = c.win, mode = c.mode;
    if (win == null || mode == null) {
      // The state moved on before the sheet could open (e.g. a restart): never leave the screen wedged.
      _sheetOpen = false;
      _onGame();
      return;
    }
    final next = await showWinSheet(context, win, mode,
        nextLevel: mode == GameMode.level ? s.data.level : null, wins: s.data.wins, showTimes: s.data.settings.showTimes);
    _sheetOpen = false;
    if (!mounted) return;
    if (s.trialThemeId != null) setState(() => s.trialThemeId = null); // a tried theme lasts one board
    if (mode != GameMode.tutorial) await _afterWinPrompts(nextLevel: next && mode == GameMode.level ? s.data.level : null);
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

  /// At most one gentle ask after a win: the daily-reminder offer (once, to a returning player) or the store
  /// rating sheet (rarely). Never right before a between-board ad.
  Future<void> _afterWinPrompts({int? nextLevel}) async {
    final d = s.data;
    final nowUtc = DateTime.now().toUtc().millisecondsSinceEpoch;
    if (s.reminder != null &&
        reminderOfferDue(asked: d.reminderAsked, reminderMinutes: d.reminderMinutes, wins: d.wins, firstOpenUtcMs: d.firstOpenUtcMs, nowUtcMs: nowUtc)) {
      d.reminderAsked = true;
      await s.save();
      final minutes = suggestedReminderMinutes(DateTime.now());
      if (!mounted) return;
      final yes = await showReminderOffer(context, formatMinutes(context, minutes));
      if (yes && await s.reminder!.requestPermission()) {
        d.reminderMinutes = minutes;
        await s.save();
        await s.rescheduleReminder();
      }
      return;
    }
    final adNext = nextLevel != null && s.interstitials.due(nextLevel);
    if (s.review != null && !adNext && reviewDue(wins: d.wins, asksUtcMs: d.reviewAsksUtcMs, nowUtcMs: nowUtc, firstOpenUtcMs: d.firstOpenUtcMs)) {
      d.reviewAsksUtcMs.add(nowUtc);
      await s.save();
      await s.review!.request();
    }
  }

  Future<void> _showStuck() async {
    try {
      await _stuckFlow();
    } finally {
      _aside(stuck: false);
    }
  }

  Future<void> _stuckFlow() async {
    if (!c.stuck) {
      _sheetOpen = false;
      _onGame();
      return;
    }
    final choice = await showStuckSheet(context, shufflePossible: c.shufflePossible, continueAvailable: c.continueAvailable);
    _sheetOpen = false;
    if (!mounted) return;
    switch (choice) {
      case StuckChoice.shuffle:
        await c.requestShuffle();
        s.audio.play(Sfx.shuffle);
        s.audio.haptic(Haptic.shuffle);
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
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      // The ads service notifies when a banner loads or goes, so the shelf appears only with a real banner.
      child: ListenableBuilder(listenable: s.ads, builder: (context, _) => _build(context)));

  Widget _build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = s.data.settings;
    final theme = themeById(s.boardThemeId);
    final palette = TilePalette.forTheme(theme, highContrast: settings.highContrast || MediaQuery.highContrastOf(context));
    final media = MediaQuery.of(context);
    final isTablet = media.size.shortestSide >= 600;
    final landscape = media.size.width > media.size.height;
    // The slot exists only while a real banner is showing: an empty reserved strip looks unfinished.
    final showBanner = widget.mode != GameMode.tutorial && !(s.entitlements.adsRemoved || s.entitlements.gold) && s.ads.bannerAvailable && !_bannerAside;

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
            // One sound per tap: a click to pick up or put down a tile; a match or a blocked tile plays its own
            // sound from the state change instead.
            _awake.touch();
            final outcome = c.tap(i);
            if (outcome == TapOutcome.selected || outcome == TapOutcome.deselected) {
              s.audio.play(Sfx.click);
              s.audio.haptic(Haptic.select);
            }
          },
        ),
      );
    });

    final helpers = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) => _HelperBar(c: c, s: s, vertical: landscape, leftHanded: settings.leftHanded),
      ),
    );

    final title = switch (widget.mode) {
      GameMode.daily => l.daily,
      GameMode.weekly => l.weekly,
      GameMode.tutorial => l.howToPlay,
      GameMode.level => l.levelN(c.setup?.level ?? s.data.level),
    };
    final pairsChip = ListenableBuilder(
      listenable: c,
      builder: (context, _) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          decoration: BoxDecoration(color: Palette.card.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(20), boxShadow: Shadows.card),
          child: Text(l.openPairs(c.openPairs), style: Type.caption.copyWith(color: Palette.ink, fontWeight: FontWeight.w700, fontSize: 19)),
        ),
      ),
    );
    final topBar = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
        child: Row(children: [
          if (widget.mode != GameMode.tutorial)
            RoundIconButton(icon: Icons.home_rounded, tooltip: l.home, onPressed: _goHome)
          else
            const SizedBox(width: 60),
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Semantics(
                header: true,
                child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                    style: Type.title.copyWith(color: Colors.white, fontSize: 28)),
              ),
              const SizedBox(height: 6),
              pairsChip,
            ]),
          ),
          if (widget.mode != GameMode.tutorial)
            RoundIconButton(
              icon: Icons.settings_rounded,
              tooltip: l.settings,
              onPressed: _openSettings,
            )
          else
            const SizedBox(width: 60),
        ]),
      ),
    );

    final blockedNote = ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final b = c.blocked;
        if (b == null) return const SizedBox.shrink();
        return Align(
          alignment: Alignment.bottomCenter,
          child: Semantics(
            liveRegion: true,
            child: Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(color: Palette.ink.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(Radii.control)),
              child: Text(b.$2 == BlockReason.covered ? l.blockedCovered : l.blockedSides, style: Type.body.copyWith(color: Colors.white)),
            ),
          ),
        );
      },
    );

    final tutorial = widget.mode == GameMode.tutorial && _tutorialStep < 3
        ? _TutorialCard(
            step: _tutorialStep,
            onNext: () => setState(() => _tutorialStep++),
            onSkip: () => setState(() => _tutorialStep = 3),
          )
        : const SizedBox.shrink();

    final boardArea = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      tutorial,
      Expanded(child: Stack(fit: StackFit.expand, children: [Positioned.fill(child: board), blockedNote])),
    ]);

    final bannerView = showBanner ? s.ads.bannerWidget(context) : null;
    final banner = bannerView != null
        ? BannerShelf(banner: bannerView, tablet: isTablet, clearance: landscape ? BannerShelf.belowTiles : BannerShelf.belowHelpers)
        : const SizedBox(height: 8);

    if (landscape) {
      final rail = SizedBox(
        width: isTablet ? 240 : 210,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // The level and open pairs on a white card, so the title reads over any photo.
            ListenableBuilder(
              listenable: c,
              builder: (context, _) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: Palette.card.withValues(alpha: 0.95), borderRadius: BorderRadius.circular(Radii.control), boxShadow: Shadows.card),
                child: Column(children: [
                  Semantics(
                    header: true,
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(title, maxLines: 1, style: Type.title.copyWith(fontSize: 24))),
                  ),
                  Text(l.openPairs(c.openPairs), style: Type.caption.copyWith(color: Palette.ink, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(child: helpers),
            if (widget.mode != GameMode.tutorial)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  RoundIconButton(icon: Icons.home_rounded, tooltip: l.home, onPressed: _goHome),
                  RoundIconButton(
                    icon: Icons.settings_rounded,
                    tooltip: l.settings,
                    onPressed: _openSettings,
                  ),
                ]),
              ),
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
            // (portrait) header, board with the lesson card, tools, banner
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
  final bool vertical, leftHanded;
  const _HelperBar({required this.c, required this.s, required this.vertical, required this.leftHanded});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final gold = s.entitlements.gold;
    final a = c.allowances;
    final hintCost = c.hintCost(), undoCost = c.undoCost(), shuffleCost = c.shuffleCost();
    final playing = c.hasBoard && c.win == null && !c.busy;
    final canUndo = playing && c.canUndo;
    final buttons = [
      ToolButton(
        icon: Icons.undo_rounded,
        label: l.undo,
        chip: !canUndo ? l.nothingYet : (undoCost == Cost.free && !gold ? l.freeCount(a.freeUndos) : null),
        showVideo: canUndo && undoCost == Cost.rewarded,
        compact: vertical,
        onPressed: canUndo ? c.requestUndo : null,
      ),
      ToolButton(
        icon: Icons.lightbulb_rounded,
        label: l.hint,
        chip: gold ? null : (hintCost == Cost.none ? l.noneLeft : (hintCost == Cost.free ? l.freeCount(a.freeHints) : null)),
        showVideo: hintCost == Cost.rewarded,
        compact: vertical,
        onPressed: playing && hintCost != Cost.none && c.openPairs > 0 ? c.requestHint : null,
      ),
      ToolButton(
        icon: Icons.shuffle_rounded,
        label: l.shuffle,
        chip: shuffleCost == Cost.free && !gold ? l.freeCount(a.freeShuffles) : null,
        showVideo: shuffleCost == Cost.rewarded,
        compact: vertical,
        onPressed: playing && c.shufflePossible
            ? () async {
                await c.requestShuffle();
                s.audio.play(Sfx.shuffle);
                s.audio.haptic(Haptic.shuffle);
              }
            : null,
      ),
    ];
    final ordered = leftHanded && !vertical ? buttons.reversed.toList() : buttons;
    if (vertical) {
      // Share the rail's height, but never stretch into tall empty slabs (iPad landscape).
      return Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final b in ordered)
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 136),
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: SizedBox(height: double.infinity, child: b)),
            ),
          ),
      ]);
    }
    return Row(children: [
      for (final b in ordered) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: b)),
    ]);
  }
}

/// The three-step lesson: step 1 ends when the player makes their first match (a real pair glows);
/// steps 2 and 3 are read and dismissed. "Skip" is always there.
class _TutorialCard extends StatelessWidget {
  final int step;
  final VoidCallback onNext, onSkip;
  const _TutorialCard({required this.step, required this.onNext, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final accent = accentOf(context);
    final text = [l.tutorial1, l.tutorial2, l.tutorial3][step];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(18, 14, 12, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            for (var i = 0; i < 3; i++)
              Container(
                margin: const EdgeInsets.only(right: 6),
                width: i == step ? 22 : 10,
                height: 10,
                decoration: BoxDecoration(color: i <= step ? accent : Palette.line, borderRadius: BorderRadius.circular(5)),
              ),
            const Spacer(),
            AppButton.tertiary(l.skip, height: 44, onPressed: onSkip),
          ]),
          const SizedBox(height: 4),
          Text(text, style: Type.body.copyWith(fontWeight: FontWeight.w700)),
          if (step > 0) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton(step < 2 ? l.tutorialNext : l.tutorialGotIt, height: 56, onPressed: onNext),
            ),
          ],
        ]),
      ),
    );
  }
}
