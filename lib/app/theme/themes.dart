import 'package:flutter/material.dart';

/// A theme: background, tile edge accent and music (spec §5, art direction table).
class GameTheme {
  final String id;
  final String name;
  final Color accent;
  final int unlockLevel; // 0 = always open; Gold opens all
  const GameTheme(this.id, this.name, this.accent, this.unlockLevel);

  String get bgSquare => 'assets/themes/$id/bg_square.jpg';
  String get bgWide => 'assets/themes/$id/bg_wide.jpg';
  String get music => 'assets/audio/music_$id.m4a';
}

const gameThemes = [
  GameTheme('garden', 'Calm garden', Color(0xFF4F7F6A), 0),
  GameTheme('beach', 'Beach', Color(0xFF2D7D8C), 0),
  GameTheme('lake', 'Mountain lake', Color(0xFF3B6E99), 0),
  GameTheme('autumn', 'Autumn', Color(0xFFA0522D), 15),
  GameTheme('winter', 'Winter', Color(0xFF2F5D50), 30),
];

GameTheme themeById(String id) => gameThemes.firstWhere((t) => t.id == id, orElse: () => gameThemes.first);

/// Whether [t] is open for this player: by level, in December for winter, or with Gold.
bool themeUnlocked(GameTheme t, {required int level, required bool gold, required DateTime now}) =>
    gold || t.unlockLevel == 0 || level >= t.unlockLevel || (t.id == 'winter' && now.month == 12);

/// Colours used to draw tiles. Contrast is checked in tests (art direction rule 3).
class TilePalette {
  final Color body, edge, shadow, outline, ink, selected, hint, blocked;
  final List<Color> glyph; // the six shape colours
  final Color dots, bamboo, characters, wind, dragonRed, dragonGreen, dragonWhite;

  const TilePalette({
    required this.body,
    required this.edge,
    required this.shadow,
    required this.outline,
    required this.ink,
    required this.selected,
    required this.hint,
    required this.blocked,
    required this.glyph,
    required this.dots,
    required this.bamboo,
    required this.characters,
    required this.wind,
    required this.dragonRed,
    required this.dragonGreen,
    required this.dragonWhite,
  });

  static final Map<(String, bool), TilePalette> _cache = {};

  /// One instance per theme and contrast mode, so face pictures can be cached by palette.
  static TilePalette forTheme(GameTheme t, {bool highContrast = false}) => _cache[(t.id, highContrast)] ??= _build(t, highContrast);

  static TilePalette _build(GameTheme t, bool highContrast) => highContrast
      ? TilePalette(
          body: const Color(0xFFFFFFFF),
          edge: const Color(0xFF1F2933),
          shadow: const Color(0x99000000),
          outline: const Color(0xFF111111),
          ink: const Color(0xFF111111),
          selected: const Color(0xFFFFD84D),
          hint: const Color(0xFF0B3D91),
          blocked: const Color(0xFFB00020),
          glyph: const [Color(0xFF0A4F80), Color(0xFFA33A08), Color(0xFF075C40), Color(0xFF7A4D00), Color(0xFF6E2E6C), Color(0xFF111111)],
          dots: const Color(0xFF0A4F80),
          bamboo: const Color(0xFF075C40),
          characters: const Color(0xFF111111),
          wind: const Color(0xFF111111),
          dragonRed: const Color(0xFFA33A08),
          dragonGreen: const Color(0xFF075C40),
          dragonWhite: const Color(0xFF0A4F80),
        )
      : TilePalette(
          body: const Color(0xFFFBF8F2),
          edge: t.accent,
          shadow: const Color(0x55000000),
          outline: const Color(0x332E3440),
          ink: const Color(0xFF2E3440),
          selected: const Color(0xFFFFE08A),
          hint: const Color(0xFF0B3D91),
          blocked: const Color(0xFFC24A14),
          glyph: const [Color(0xFF0F6CA8), Color(0xFFC24A14), Color(0xFF0B7A57), Color(0xFFA86A00), Color(0xFF8E4A8C), Color(0xFF2E3440)],
          dots: const Color(0xFF0F6CA8),
          bamboo: const Color(0xFF0B7A57),
          characters: const Color(0xFF2E3440),
          wind: const Color(0xFF2E3440),
          dragonRed: const Color(0xFFC24A14),
          dragonGreen: const Color(0xFF0B7A57),
          dragonWhite: const Color(0xFF0F6CA8),
        );
}

const Color inkColor = Color(0xFF1F2328);

/// Sizes merged into the base styles (never replacing them, which would drop their colour), then one ink colour.
TextTheme _textTheme(TextTheme t) => t
    .copyWith(
      bodyLarge: t.bodyLarge?.merge(const TextStyle(fontSize: 20, height: 1.35)),
      bodyMedium: t.bodyMedium?.merge(const TextStyle(fontSize: 20, height: 1.35)),
      titleLarge: t.titleLarge?.merge(const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
      titleMedium: t.titleMedium?.merge(const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
      labelLarge: t.labelLarge?.merge(const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
    )
    .apply(fontFamily: 'Atkinson', bodyColor: inkColor, displayColor: inkColor);

/// App-wide Material theme: Atkinson, big type, high-contrast surfaces.
ThemeData appThemeData(Color accent) {
  final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light).copyWith(
    primary: accent,
    surface: const Color(0xFFF6F2EA),
    surfaceTint: Colors.transparent,
    onSurface: inkColor,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Atkinson', scaffoldBackgroundColor: const Color(0xFFF6F2EA));
  return base.copyWith(
    textTheme: _textTheme(base.textTheme),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        textStyle: const TextStyle(fontFamily: 'Atkinson', fontSize: 22, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 56),
        textStyle: const TextStyle(fontFamily: 'Atkinson', fontSize: 22, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: accent, width: 2),
      ),
    ),
    switchTheme: const SwitchThemeData(materialTapTargetSize: MaterialTapTargetSize.padded),
  );
}
