import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/themes.dart';

String formatDuration(int ms) {
  final s = ms ~/ 1000;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// The theme's background, blurred and darkened so tiles always read (art direction rule 1).
class ThemedBackground extends StatelessWidget {
  final GameTheme theme;
  final double darken;
  const ThemedBackground({super.key, required this.theme, this.darken = 0.12});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height * 1.15;
    return Stack(fit: StackFit.expand, children: [
      ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12, tileMode: TileMode.clamp),
        child: Image.asset(wide ? theme.bgWide : theme.bgSquare, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ColoredBox(color: theme.accent)),
      ),
      ColoredBox(color: Colors.black.withValues(alpha: darken)),
    ]);
  }
}

/// A large, labelled helper button: a raised pill with an icon, a label and a chip for free uses or a video mark.
class HelperButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badge;
  final bool showVideo;
  final VoidCallback? onPressed;
  final Color accent;
  final bool compact;
  const HelperButton({super.key, required this.icon, required this.label, this.badge, this.showVideo = false, this.onPressed, required this.accent, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final top = enabled ? Color.lerp(accent, Colors.white, 0.18)! : const Color(0xFF9AA19D);
    final bottom = enabled ? Color.lerp(accent, Colors.black, 0.12)! : const Color(0xFF858C88);
    final ink = enabled ? Colors.white : Colors.white.withValues(alpha: 0.82);
    return Semantics(
      button: true,
      enabled: enabled,
      label: [label, if (badge != null) badge!, if (showVideo) 'needs a short video'].join(', '),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]),
          border: Border.all(color: Colors.white.withValues(alpha: enabled ? 0.35 : 0.2), width: 1.5),
          boxShadow: enabled
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 10, offset: const Offset(0, 4))]
              : const [],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: compact ? 44 : 78, minWidth: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icon, color: ink, size: 28),
                    const SizedBox(height: 2),
                    Text(label, maxLines: 1, style: TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w700, height: 1.1)),
                    if (badge != null || showVideo) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: enabled ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (showVideo) Icon(Icons.play_circle_fill_rounded, color: ink, size: 17),
                          if (showVideo && badge != null) const SizedBox(width: 4),
                          if (badge != null) Text(badge!, maxLines: 1, style: TextStyle(color: ink, fontSize: 17, height: 1.15)),
                        ]),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round, high-contrast icon button for the game header.
class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  const RoundIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          excludeSemantics: true,
          child: Material(
            color: Colors.white.withValues(alpha: 0.92),
            shape: const CircleBorder(),
            elevation: 3,
            shadowColor: Colors.black54,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: SizedBox(width: 52, height: 52, child: Icon(icon, size: 30, color: const Color(0xFF2E3440))),
            ),
          ),
        ),
      );
}

/// A big rounded card button used on Home.
class BigCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  const BigCard({super.key, required this.child, this.onTap, this.color = const Color(0xF2FFFFFF)});

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        borderRadius: BorderRadius.circular(18),
        elevation: 2,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(18), child: child),
        ),
      );
}
