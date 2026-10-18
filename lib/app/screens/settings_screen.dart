import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/faces.dart';
import '../../l10n/gen/app_localizations.dart';
import '../app.dart';
import '../theme/themes.dart';
import '../widgets/common.dart';

const siteBase = 'https://mahjong.badral.dev';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final st = s.data.settings;
    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        );
    Widget toggle(String label, bool value, ValueChanged<bool> on) => SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(label),
          value: value,
          onChanged: on,
        );
    Widget link(String label, IconData icon, VoidCallback on) => ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: Icon(icon, size: 30),
          title: Text(label),
          trailing: const Icon(Icons.chevron_right_rounded, size: 30),
          onTap: on,
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.settings), toolbarHeight: 64),
      body: ListenableBuilder(
        listenable: st,
        builder: (context, _) => ListView(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), children: [
          section(l.settingsTileSize),
          SegmentedButton<double>(
            segments: [
              ButtonSegment(value: 1.0, label: Text(l.sizeStandard)),
              ButtonSegment(value: 1.2, label: Text(l.sizeLarge)),
              ButtonSegment(value: 1.4, label: Text(l.sizeLargest)),
            ],
            selected: {st.tileScale},
            showSelectedIcon: false,
            onSelectionChanged: (v) => st.tileScale = v.first,
          ),
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.settingsTileSizeNote)),
          section(l.settingsTileStyle),
          SegmentedButton<TileStyle>(
            segments: [
              ButtonSegment(value: TileStyle.classic, label: Text(l.styleClassic)),
              ButtonSegment(value: TileStyle.shapes, label: Text(l.styleShapes)),
            ],
            selected: {st.style},
            showSelectedIcon: false,
            onSelectionChanged: (v) => st.style = v.first,
          ),
          const SizedBox(height: 12),
          toggle(l.settingsHighlightFree, st.highlightFree, (v) => st.highlightFree = v),
          toggle(l.settingsHighContrast, st.highContrast, (v) => st.highContrast = v),
          toggle(l.settingsLeftHanded, st.leftHanded, (v) => st.leftHanded = v),
          toggle(l.settingsMusic, st.music, (v) {
            st.music = v;
            v ? s.audio.playMusic(themeById(st.themeId).music) : s.audio.stopMusic();
          }),
          toggle(l.settingsSounds, st.sfx, (v) => st.sfx = v),
          toggle(l.settingsHaptics, st.haptics, (v) => st.haptics = v),
          toggle(l.settingsAutoFinish, st.autoFinish, (v) => st.autoFinish = v),
          const Divider(height: 32),
          link(l.themes, Icons.palette_rounded, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ThemesScreen()))),
          link(l.settingsHowItWorks, Icons.info_outline_rounded,
              () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HowItWorksScreen()))),
          link(l.settingsSupport, Icons.help_outline_rounded, () => launchUrl(Uri.parse('$siteBase/support.html'))),
          link(l.settingsPrivacy, Icons.privacy_tip_outlined, () => launchUrl(Uri.parse('$siteBase/privacy.html'))),
          link(l.settingsTerms, Icons.description_outlined, () => launchUrl(Uri.parse('$siteBase/terms.html'))),
          const SizedBox(height: 32),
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
    return Scaffold(
      appBar: AppBar(title: Text(l.themes), toolbarHeight: 64),
      body: ListenableBuilder(
        listenable: st,
        builder: (context, _) => GridView.extent(
          maxCrossAxisExtent: 360,
          padding: const EdgeInsets.all(16),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.15,
          children: [
            for (final t in gameThemes)
              Builder(builder: (context) {
                final open = themeUnlocked(t, level: s.data.level, gold: s.entitlements.gold, now: DateTime.now());
                final chosen = st.themeId == t.id;
                return Semantics(
                  button: true,
                  selected: chosen,
                  enabled: open,
                  label: open ? t.name : '${t.name}, opens at level ${t.unlockLevel}',
                  child: GestureDetector(
                    onTap: open
                        ? () {
                            st.themeId = t.id;
                            s.audio.playMusic(t.music);
                          }
                        : null,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Stack(fit: StackFit.expand, children: [
                        Image.asset(t.bgSquare, fit: BoxFit.cover, cacheWidth: 480),
                        Container(color: Colors.black.withValues(alpha: open ? 0.15 : 0.55)),
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 12,
                          child: Text(t.name, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700, shadows: [Shadow(blurRadius: 6)])),
                        ),
                        if (!open)
                          Center(
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.lock_rounded, color: Colors.white, size: 40),
                              Text(l.levelN(t.unlockLevel), style: const TextStyle(color: Colors.white, fontSize: 20)),
                            ]),
                          ),
                        if (chosen)
                          Container(decoration: BoxDecoration(border: Border.all(color: t.accent, width: 6), borderRadius: BorderRadius.circular(18))),
                      ]),
                    ),
                  ),
                );
              }),
          ],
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
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsHowItWorks), toolbarHeight: 64),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        BigCard(child: Text(l.howItWorksBody, style: const TextStyle(fontSize: 21, height: 1.45))),
      ]),
    );
  }
}
