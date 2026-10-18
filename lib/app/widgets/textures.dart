import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Small seamless textures from the art pass (Runway, 18 Oct): table felt and tile grain. Loaded once; the board
/// draws plain colours until they arrive, so nothing waits on them.
class Textures {
  static ui.Image? felt;
  static ui.Image? grain;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    Future<ui.Image?> one(String asset) async {
      try {
        final data = await rootBundle.load(asset);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        return (await codec.getNextFrame()).image;
      } catch (_) {
        return null;
      }
    }

    felt = await one('assets/textures/felt.jpg');
    grain = await one('assets/textures/grain.jpg');
  }
}
