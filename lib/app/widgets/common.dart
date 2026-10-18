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
  const ThemedBackground({super.key, required this.theme, this.darken = 0.32});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height * 1.15;
    return Stack(fit: StackFit.expand, children: [
      ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7, tileMode: TileMode.clamp),
        child: Image.asset(wide ? theme.bgWide : theme.bgSquare, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ColoredBox(color: theme.accent)),
      ),
      ColoredBox(color: Colors.black.withValues(alpha: darken)),
    ]);
  }
}

/// A large, labelled helper button with a badge for free uses or a video mark.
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
    return Semantics(
      button: true,
      enabled: enabled,
      label: [label, if (badge != null) badge!, if (showVideo) 'needs a short video'].join(', '),
      excludeSemantics: true,
      child: Material(
        color: enabled ? accent : accent.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 44 : 76, minWidth: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, color: Colors.white, size: 26),
                  if (showVideo) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 20)),
                ]),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                ),
                if (badge != null)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(badge!, maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 17)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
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
