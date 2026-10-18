import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// The design system (review pass, 18 Oct): "a well-made paper puzzle book on a sunlit table".
/// Paper, card and ink do most of the work; the theme accent is for actions and tile edges only.
class Palette {
  static const paper = Color(0xFFF6F2EA);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1F2328);
  static const inkMuted = Color(0xFF4A5250); // 7.9:1 on card, 7.2:1 on paper
  static const line = Color(0xFFE3DDD1);
  static const tray = Color(0xFFE9E2D3);
  static const warmShadow = Color(0xFF2B2418);
  static const highlight = Color(0xFFFFE08A);
  static const disabledFill = Color(0xFFEDEFED);
}

/// Four type steps. Bold only for titles, buttons and numbers.
class Type {
  static const display = TextStyle(fontSize: 34, fontWeight: FontWeight.w700, height: 1.15, color: Palette.ink);
  static const title = TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.2, color: Palette.ink);
  static const body = TextStyle(fontSize: 20, fontWeight: FontWeight.w400, height: 1.35, color: Palette.ink);
  static const button = TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.15);
  static const caption = TextStyle(fontSize: 18, fontWeight: FontWeight.w400, height: 1.3, color: Palette.inkMuted);
  static const number = TextStyle(fontSize: 30, fontWeight: FontWeight.w700, height: 1.1, color: Palette.ink, fontFeatures: [FontFeature.tabularFigures()]);
}

class Radii {
  static const control = 16.0;
  static const card = 24.0;
}

class Shadows {
  static final card = [BoxShadow(color: Palette.warmShadow.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 2))];
  static final floating = [BoxShadow(color: Palette.warmShadow.withValues(alpha: 0.18), blurRadius: 20, offset: const Offset(0, 6))];
}

/// Accent of the active theme, from the app's colour scheme (never hard-coded).
Color accentOf(BuildContext context) => Theme.of(context).colorScheme.primary;

/// iPad and other large screens get a slightly larger type scale.
double typeScaleOf(BuildContext context) => MediaQuery.sizeOf(context).shortestSide >= 700 ? 1.15 : 1.0;

void announce(BuildContext context, String message) =>
    SemanticsService.sendAnnouncement(View.of(context), message, Directionality.of(context));

// ------------------------------------------------------------------------------------------------- buttons

enum ButtonTier { primary, secondary, tertiary }

/// The three-tier button system: primary (solid accent), secondary (white with accent text), tertiary (text).
class AppButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final ButtonTier tier;
  final double height;
  const AppButton(this.label, {super.key, this.icon, this.onPressed, this.tier = ButtonTier.primary, this.height = 64});
  const AppButton.secondary(this.label, {super.key, this.icon, this.onPressed, this.height = 64}) : tier = ButtonTier.secondary;
  const AppButton.tertiary(this.label, {super.key, this.icon, this.onPressed, this.height = 56}) : tier = ButtonTier.tertiary;

  @override
  Widget build(BuildContext context) {
    final accent = accentOf(context);
    final enabled = onPressed != null;
    final (Color fill, Color fg, BorderSide? side, List<BoxShadow>? shadow) = switch (tier) {
      ButtonTier.primary => (enabled ? accent : Palette.disabledFill, enabled ? Colors.white : Palette.inkMuted, null, enabled ? Shadows.card : null),
      ButtonTier.secondary => (
          Palette.card,
          enabled ? Color.lerp(accent, Palette.ink, 0.25)! : Palette.inkMuted,
          BorderSide(color: accent.withValues(alpha: 0.35), width: 1.5),
          null
        ),
      ButtonTier.tertiary => (Colors.transparent, enabled ? Color.lerp(accent, Palette.ink, 0.35)! : Palette.inkMuted, null, null),
    };
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(boxShadow: shadow, borderRadius: BorderRadius.circular(Radii.control)),
        child: Material(
          color: fill,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control), side: side ?? BorderSide.none),
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.control),
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: height),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (icon != null) ...[Icon(icon, size: 28, color: fg), const SizedBox(width: 10)],
                  Flexible(child: Text(label, textAlign: TextAlign.center, style: Type.button.copyWith(color: fg))),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A helper on the game screen (Undo, Hint, Shuffle): white tool surface, accent icon, ink label, a chip with the
/// free count or a video mark. Disabled tools stay readable and say why.
class ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? chip;
  final bool showVideo;
  final VoidCallback? onPressed;
  final bool compact;
  const ToolButton({super.key, required this.icon, required this.label, this.chip, this.showVideo = false, this.onPressed, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final accent = accentOf(context);
    final enabled = onPressed != null;
    final fg = enabled ? Palette.ink : Palette.inkMuted;
    return Semantics(
      button: true,
      enabled: enabled,
      label: [label, ?chip, if (showVideo) 'needs a short video'].join(', '),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: enabled ? Palette.card : Palette.disabledFill,
          borderRadius: BorderRadius.circular(Radii.control),
          border: Border.all(color: enabled ? accent.withValues(alpha: 0.35) : Palette.line, width: 1.5),
          boxShadow: enabled ? Shadows.card : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.control),
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: compact ? 56 : 80, minWidth: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icon, color: enabled ? accent : Palette.inkMuted, size: 30),
                      if (showVideo) Padding(padding: const EdgeInsets.only(left: 4), child: Icon(Icons.play_circle_fill_rounded, color: accent, size: 20)),
                    ]),
                    const SizedBox(height: 2),
                    Text(label, maxLines: 1, style: Type.button.copyWith(color: fg)),
                    if (chip != null) Text(chip!, maxLines: 1, style: Type.caption.copyWith(color: Palette.inkMuted)),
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

/// A round, high-contrast icon button (60 pt): header Home, Settings and Back.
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
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: Shadows.card),
            child: Material(
              color: Palette.card,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPressed,
                child: SizedBox(width: 60, height: 60, child: Icon(icon, size: 30, color: Palette.ink)),
              ),
            ),
          ),
        ),
      );
}

// --------------------------------------------------------------------------------------------------- cards

/// The one card: white, radius 24, warm shadow. A tappable card is announced as one button.
class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final String? semanticsLabel;
  const AppCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(20), this.semanticsLabel});

  @override
  Widget build(BuildContext context) {
    Widget card = DecoratedBox(
      decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(Radii.card), boxShadow: Shadows.card),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.card),
          onTap: onTap,
          child: Padding(padding: padding, child: DefaultTextStyle.merge(style: Type.body, child: child)),
        ),
      ),
    );
    if (onTap != null || semanticsLabel != null) {
      card = Semantics(button: onTap != null, enabled: onTap != null, label: semanticsLabel, child: MergeSemantics(child: card));
    }
    return card;
  }
}

/// A small pill chip (status, "In use", counts).
class Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? color;
  const Pill(this.text, {super.key, this.icon, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? accentOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 20, color: Color.lerp(c, Palette.ink, 0.3)), const SizedBox(width: 6)],
        Flexible(child: Text(text, style: Type.caption.copyWith(color: Color.lerp(c, Palette.ink, 0.45), fontWeight: FontWeight.w700))),
      ]),
    );
  }
}

// -------------------------------------------------------------------------------------------------- sheets

/// One sheet template: optional accent mark, centred title, body, then a primary / secondary / tertiary stack.
/// Phones get a bottom sheet; large screens a centred dialog (so it never docks between the helper buttons).
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  IconData? icon,
  String? body,
  Widget? content,
  required List<Widget> Function(BuildContext) actions,
  bool dismissible = true,
  Color? barrierColor,
}) {
  Widget build(BuildContext context) {
    final accent = accentOf(context);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (icon != null) ...[
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, size: 40, color: accent),
          ),
        ),
        const SizedBox(height: 14),
      ],
      Text(title, textAlign: TextAlign.center, style: Type.title),
      if (body != null) ...[const SizedBox(height: 10), Text(body, textAlign: TextAlign.center, style: Type.body.copyWith(color: Palette.inkMuted))],
      if (content != null) ...[const SizedBox(height: 18), content],
      const SizedBox(height: 22),
      for (final (i, a) in actions(context).indexed) ...[if (i > 0) const SizedBox(height: 10), a],
    ]);
  }

  final large = MediaQuery.sizeOf(context).shortestSide >= 600;
  if (large) {
    return showDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      barrierColor: barrierColor ?? Colors.black54,
      builder: (context) => Dialog(
        backgroundColor: Palette.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(28, 28, 28, 24), child: Builder(builder: build)),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    barrierColor: barrierColor,
    isDismissible: dismissible,
    enableDrag: dismissible,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Palette.paper,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card))),
    builder: (context) => SafeArea(
      child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 26, 24, 20), child: Builder(builder: build)),
    ),
  );
}
