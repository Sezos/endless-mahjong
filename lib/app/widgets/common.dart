import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/themes.dart';

String formatDuration(int ms) {
  final s = ms ~/ 1000;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// The theme's photo, blurred, under a warm scrim (never flat black), with a stronger band at the top so header
/// text always clears contrast, and a soft top-left morning light.
class ThemedBackground extends StatelessWidget {
  final GameTheme theme;
  final double darken;
  const ThemedBackground({super.key, required this.theme, this.darken = 0.18});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height * 1.15;
    const warm = Color(0xFF2B2418);
    return Stack(fit: StackFit.expand, children: [
      ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12, tileMode: TileMode.clamp),
        child: Image.asset(wide ? theme.bgWide : theme.bgSquare, fit: BoxFit.cover, errorBuilder: (_, _, _) => ColoredBox(color: theme.accent)),
      ),
      ColoredBox(color: warm.withValues(alpha: darken)),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x8C2B2418), Color(0x002B2418)],
            stops: [0, 0.3],
          ),
        ),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(center: Alignment(-0.9, -1.0), radius: 1.2, colors: [Color(0x26FFF6E0), Color(0x00FFF6E0)]),
        ),
      ),
    ]);
  }
}

/// A time of day from minutes after midnight, in the device's own style (9:30 AM or 09:30).
String formatMinutes(BuildContext context, int minutes) =>
    MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
