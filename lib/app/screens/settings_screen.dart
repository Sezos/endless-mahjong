import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/faces.dart';
import '../../l10n/gen/app_localizations.dart';
import '../app.dart';
import '../../services/app_icon_service.dart';
import '../state/game_controller.dart';
import '../widgets/ads_ui.dart';
import 'shop_screen.dart';
import 'game_screen.dart';
import '../state/engagement.dart';
import '../theme/design.dart';
import '../theme/themes.dart';
import '../widgets/common.dart';

const siteBase = 'https://mahjong.badral.dev';
const supportEmail = 'mahjong@badral.dev';

/// A mailto link with spaces as %20 (some mail apps show "+" for the form encoding Uri uses by default).
Uri mailto(String to, String subject, String body) =>
    Uri.parse('mailto:$to?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}');

/// Paper page with a round Back button and a title: the frame for Settings, Themes and How it works.
class PaperPage extends StatelessWidget {
  final String title;
  final Widget child;
  final double maxWidth;
  const PaperPage({super.key, required this.title, required this.child, this.maxWidth = 640});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Palette.paper,
      body: SafeArea(
        // Header and content share one centred column, so the title lines up with the cards on wide screens.
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(children: [
                  RoundIconButton(icon: Icons.arrow_back_rounded, tooltip: l.back, onPressed: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 16),
                  Expanded(child: Semantics(header: true, child: Text(title, style: Type.display.copyWith(fontSize: 30)))),
                ]),
              ),
              Expanded(child: child),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section(this.title, this.children);

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(6, 22, 6, 10), child: Semantics(header: true, child: Text(title, style: Type.title.copyWith(fontSize: 22)))),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, c) in children.indexed) ...[if (i > 0) const Divider(height: 1, color: Palette.line), c],
          ]),
        ),
      ]);
}

/// A row with a label and an adaptive switch in the accent colour; the whole row toggles.
class _Toggle extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _Toggle(this.label, this.value, this.onChanged);

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: InkWell(
          onTap: () => onChanged(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Row(children: [
              Expanded(child: Text(label, style: Type.body)),
              const SizedBox(width: 12),
              Switch.adaptive(value: value, onChanged: onChanged, activeTrackColor: accentOf(context)),
            ]),
          ),
        ),
      );
}

/// Large pill choices (tile size, tile style): selected is accent-filled with a check.
class _Choice<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;
  const _Choice({required this.options, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final accent = accentOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        for (final (i, (value, label)) in options.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              button: true,
              selected: value == selected,
              label: label,
              excludeSemantics: true,
              child: Material(
                color: value == selected ? accent : Palette.paper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.control),
                  side: BorderSide(color: value == selected ? accent : Palette.line, width: 1.5),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(Radii.control),
                  onTap: () => onSelected(value),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 64),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (value == selected) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.check_rounded, color: Colors.white, size: 24)),
                          Text(label, maxLines: 1, style: Type.button.copyWith(fontSize: 20, color: value == selected ? Colors.white : Palette.ink)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

class _Link extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _Link(this.label, this.icon, this.onTap);

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Row(children: [
              Icon(icon, size: 28, color: accentOf(context)),
              const SizedBox(width: 14),
              Expanded(child: Text(label, style: Type.body)),
              const Icon(Icons.chevron_right_rounded, size: 30, color: Palette.inkMuted),
            ]),
          ),
        ),
      );
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final st = s.data.settings;
    return PaperPage(
      title: l.settings,
      child: ListenableBuilder(
        listenable: st,
        builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
          _Section(l.sectionTiles, [
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.settingsTileSize, style: Type.body.copyWith(fontWeight: FontWeight.w700)),
                _Choice<double>(
                  options: [(1.0, l.sizeStandard), (1.2, l.sizeLarge), (1.4, l.sizeLargest)],
                  selected: st.tileScale,
                  onSelected: (v) => st.tileScale = v,
                ),
                Text(l.settingsTileSizeNote, style: Type.caption),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.settingsTileStyle, style: Type.body.copyWith(fontWeight: FontWeight.w700)),
                _Choice<TileStyle>(
                  options: [(TileStyle.classic, l.styleClassic), (TileStyle.numbers, l.styleNumbers), (TileStyle.shapes, l.styleShapes)],
                  selected: st.style,
                  onSelected: (v) => st.style = v,
                ),
              ]),
            ),
            _Toggle(l.settingsHighlightFree, st.highlightFree, (v) => st.highlightFree = v),
            _Toggle(l.settingsHighContrast, st.highContrast, (v) => st.highContrast = v),
          ]),
          _Section(l.sectionPlay, [
            _Toggle(l.settingsLeftHanded, st.leftHanded, (v) => st.leftHanded = v),
            _Toggle(l.settingsAutoFinish, st.autoFinish, (v) => st.autoFinish = v),
            _Toggle(l.settingsShowTimes, st.showTimes, (v) => st.showTimes = v),
            _Link(l.themes, Icons.palette_rounded, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ThemesScreen()))),
            _Link(l.settingsPremium, Icons.workspace_premium_rounded, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShopScreen()))),
            if (AppIconService.supported) const _AppIconRow(),
          ]),
          _Section(l.sectionSound, [
            _Toggle(l.settingsMusic, st.music, (v) {
              st.music = v;
              v ? s.audio.playMusic(themeById(st.themeId).music) : s.audio.stopMusic();
            }),
            _Toggle(l.settingsSounds, st.sfx, (v) => st.sfx = v),
            _Toggle(l.settingsHaptics, st.haptics, (v) => st.haptics = v),
            if (s.reminder != null) const _ReminderRow(),
          ]),
          _Section(l.sectionHelp, [
            _Link(l.settingsHowItWorks, Icons.info_outline_rounded,
                () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HowItWorksScreen()))),
            _Link(l.settingsSupport, Icons.help_outline_rounded, () => launchUrl(Uri.parse('$siteBase/support.html'))),
            _Link(l.settingsReportAd, Icons.flag_outlined, () {
              final ads = s.ads.recentAds();
              launchUrl(mailto(supportEmail, l.reportAdSubject, l.reportAdBody(ads.isEmpty ? '-' : ads.join('\n'))));
            }),
            _Link(l.settingsPrivacy, Icons.privacy_tip_outlined, () => launchUrl(Uri.parse('$siteBase/privacy.html'))),
            _Link(l.settingsTerms, Icons.description_outlined, () => launchUrl(Uri.parse('$siteBase/terms.html'))),
            if (s.ads.privacyChoicesRequired)
              _Link(l.settingsPrivacyChoices, Icons.tune_rounded, () => s.ads.showPrivacyChoices()),
            // US state laws name this link; it opens the same Google form, which shows the US opt-out there.
            if (s.ads.privacyChoicesRequired && s.ads.usPrivacyRegion)
              _Link(l.settingsDoNotSell, Icons.privacy_tip_rounded, () => s.ads.showPrivacyChoices()),
          ]),
        ]),
      ),
    );
  }
}

class ThemesScreen extends StatelessWidget {
  const ThemesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final st = s.data.settings;
    return PaperPage(
      title: l.chooseTheme,
      maxWidth: 960,
      child: ListenableBuilder(
        listenable: st,
        builder: (context, _) => LayoutBuilder(builder: (context, box) {
          final columns = box.maxWidth >= 640 ? 2 : 1;
          return GridView.count(
            crossAxisCount: columns,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            mainAxisSpacing: 18,
            crossAxisSpacing: 18,
            childAspectRatio: 1.32,
            children: [
              for (final t in gameThemes)
                Builder(builder: (context) {
                  final lock = themeLock(t, dailyBoards: s.data.dailyTimesMs.length, premium: s.entitlements.adsRemoved, now: DateTime.now());
                  return _ThemeCard(
                    theme: t,
                    open: lock is ThemeOpen,
                    chosen: st.themeId == t.id,
                    onChoose: () {
                      st.themeId = t.id;
                      s.audio.playMusic(t.music);
                    },
                    onLocked: () => showThemeLocked(context, t, lock),
                    lockedText: switch (lock) {
                      ThemeEarn(:final remaining) => l.themeEarnDaily(remaining),
                      _ => l.themePremium,
                    },
                    inUseText: l.inUse,
                  );
                }),
            ],
          );
        }),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final GameTheme theme;
  final bool open, chosen;
  final VoidCallback onChoose, onLocked;
  final String lockedText, inUseText;
  const _ThemeCard(
      {required this.theme, required this.open, required this.chosen, required this.onChoose, required this.onLocked, required this.lockedText, required this.inUseText});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: chosen,
      label: open ? (chosen ? '${theme.name}, $inUseText' : theme.name) : '${theme.name}, $lockedText',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card),
          boxShadow: Shadows.card,
          border: Border.all(color: chosen ? theme.accent : Colors.transparent, width: 4),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.card - 4),
          child: Material(
            color: Palette.card,
            child: InkWell(
              onTap: open ? onChoose : onLocked,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: Stack(fit: StackFit.expand, children: [
                    Image.asset(theme.bgWide, fit: BoxFit.cover, cacheWidth: 720),
                    if (!open)
                      Container(
                        color: Colors.black.withValues(alpha: 0.55),
                        alignment: Alignment.center,
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.lock_rounded, color: Colors.white, size: 40),
                          const SizedBox(height: 4),
                          Text(lockedText, style: Type.body.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    if (chosen)
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(20), boxShadow: Shadows.card),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.check_circle_rounded, color: theme.accent, size: 22),
                            const SizedBox(width: 6),
                            Text(inUseText, style: Type.caption.copyWith(color: Palette.ink, fontWeight: FontWeight.w700)),
                          ]),
                        ),
                      ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(children: [
                    Container(width: 22, height: 22, decoration: BoxDecoration(color: theme.accent, shape: BoxShape.circle)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(theme.name, style: Type.title.copyWith(fontSize: 22))),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PaperPage(
      title: l.settingsHowItWorks,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        AppCard(child: Text(l.howItWorksBody, style: Type.body.copyWith(fontSize: 21, height: 1.5))),
      ]),
    );
  }
}

/// Daily reminder: a switch, and the time below it (tap to change). Asking the system for permission happens
/// only when the player turns it on.
class _ReminderRow extends StatefulWidget {
  const _ReminderRow();
  @override
  State<_ReminderRow> createState() => _ReminderRowState();
}

class _ReminderRowState extends State<_ReminderRow> {
  String? _note;

  Future<void> _set(int? minutes) async {
    final s = AppScope.of(context);
    s.data.reminderAsked = true;
    s.data.reminderMinutes = minutes;
    await s.save();
    await s.rescheduleReminder();
    if (mounted) setState(() {});
  }

  Future<void> _toggle(bool on) async {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    if (!on) return _set(null);
    if (!await s.reminder!.requestPermission()) {
      if (mounted) setState(() => _note = l.settingsReminderDenied);
      return;
    }
    _note = null;
    await _set(s.data.reminderMinutes ?? suggestedReminderMinutes(DateTime.now()));
  }

  Future<void> _pickTime() async {
    final s = AppScope.of(context);
    final m = s.data.reminderMinutes ?? 9 * 60;
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (picked != null) await _set(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final minutes = s.data.reminderMinutes;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Toggle(l.settingsReminder, minutes != null, _toggle),
      if (minutes != null)
        InkWell(
          onTap: _pickTime,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(children: [
              Expanded(child: Text(l.settingsReminderAt(formatMinutes(context, minutes)), style: Type.caption)),
              Icon(Icons.schedule_rounded, color: accentOf(context)),
            ]),
          ),
        ),
      if (_note != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_note!, style: Type.caption)),
    ]);
  }
}

/// A locked theme: earned ones say how many daily boards remain; Premium ones offer a one-board try (a short
/// video, asked first) or the Premium page. Offers live here and in Settings only, never as pop-ups (D7).
Future<void> showThemeLocked(BuildContext context, GameTheme t, ThemeLock lock) async {
  final s = AppScope.of(context);
  final l = AppLocalizations.of(context);
  if (lock is ThemeEarn) {
    await showAppSheet<void>(context,
        title: l.themeEarnTitle(t.name),
        body: l.themeEarnBody(lock.remaining),
        icon: Icons.wb_sunny_rounded,
        actions: (context) => [AppButton(l.ok, onPressed: () => Navigator.pop(context))]);
    return;
  }
  final choice = await showAppSheet<String>(context,
      title: l.themeLockedTitle(t.name),
      body: l.themeLockedBody,
      icon: Icons.palette_rounded,
      actions: (context) => [
            AppButton(l.themeTryOneBoard, key: const Key('tryTheme'), icon: Icons.play_circle_fill_rounded, onPressed: () => Navigator.pop(context, 'try')),
            AppButton.secondary(l.themeSeePremium, key: const Key('seePremium'), onPressed: () => Navigator.pop(context, 'shop')),
          ]);
  if (!context.mounted) return;
  if (choice == 'shop') {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShopScreen()));
  } else if (choice == 'try' && await confirmAndWatch(context, RewardedPlacement.themeTrial)) {
    s.trialThemeId = t.id;
    if (context.mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GameScreen(mode: GameMode.level)));
  }
}

/// App icon choice (iPhone and iPad): the default is for everyone; the others come with Premium (D26).
class _AppIconRow extends StatefulWidget {
  const _AppIconRow();
  @override
  State<_AppIconRow> createState() => _AppIconRowState();
}

class _AppIconRowState extends State<_AppIconRow> {
  final _service = AppIconService();
  String? _current;

  @override
  void initState() {
    super.initState();
    _service.current().then((v) {
      if (mounted) setState(() => _current = v);
    });
  }

  Future<void> _choose(String? name) async {
    final s = AppScope.of(context);
    if (name != null && !s.data.premium) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShopScreen()));
      return;
    }
    await _service.set(name);
    final now = await _service.current(); // what iOS actually shows, whatever the reply said
    if (mounted) setState(() => _current = now);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final labels = [l.iconBlue, l.iconSage, l.iconRed, l.iconNight];
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.settingsAppIcon, style: Type.body.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(spacing: 14, runSpacing: 12, children: [
          for (var i = 0; i < AppIconService.icons.length; i++)
            Builder(builder: (context) {
              final (name, preview) = AppIconService.icons[i];
              final chosen = _current == name;
              final locked = name != null && !s.data.premium;
              return Semantics(
                button: true,
                selected: chosen,
                label: locked ? '${labels[i]}, ${l.themePremium}' : labels[i],
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _choose(name),
                  child: Column(children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: chosen ? accentOf(context) : Colors.transparent, width: 3),
                      ),
                      child: Stack(alignment: Alignment.center, children: [
                        ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.asset(preview, width: 64, height: 64)),
                        if (locked)
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(14)),
                            child: const Icon(Icons.lock_rounded, color: Colors.white, size: 26),
                          ),
                      ]),
                    ),
                    const SizedBox(height: 4),
                    Text(labels[i], style: Type.caption),
                  ]),
                ),
              );
            }),
        ]),
      ]),
    );
  }
}
