import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Premium app icons on iPhone and iPad (D25). Names match the asset catalog's alternate icons; null is the
/// default blue icon. iOS shows its own short "You have changed the icon" note.
class AppIconService {
  static const _channel = MethodChannel('endless_mahjong/app_icon');
  static bool get supported => !kIsWeb && Platform.isIOS;

  /// (asset-catalog name or null, preview image)
  static const icons = <(String?, String)>[
    (null, 'assets/icons/blue.png'),
    ('AppIcon-Sage', 'assets/icons/sage.png'),
    ('AppIcon-Red', 'assets/icons/red.png'),
    ('AppIcon-Night', 'assets/icons/night.png'),
  ];

  Future<String?> current() async {
    try {
      return await _channel.invokeMethod<String>('current');
    } catch (e) {
      debugPrint('app icon: $e');
      return null;
    }
  }

  Future<bool> set(String? name) async {
    try {
      return await _channel.invokeMethod<bool>('set', name) ?? false;
    } catch (e) {
      debugPrint('app icon: $e');
      return false;
    }
  }
}
