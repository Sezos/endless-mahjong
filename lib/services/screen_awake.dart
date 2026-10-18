import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while a board is open: older players often look at the board a long time before tapping
/// (Badral's test, 18 Oct). After [idle] without a tap the screen may sleep again, so a phone left on the table
/// does not drain its battery. Does nothing in tests.
class ScreenAwake {
  final Duration idle;
  ScreenAwake({this.idle = const Duration(minutes: 10)});

  static bool get _disabled => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  Timer? _timer;
  bool _on = false;

  /// Call when a board opens and on every tap.
  void touch() {
    if (_disabled) return;
    _timer?.cancel();
    _timer = Timer(idle, release);
    if (!_on) {
      _on = true;
      WakelockPlus.enable().catchError((Object e) => debugPrint('wakelock: $e'));
    }
  }

  /// Call when the board closes or the app goes to the background.
  void release() {
    _timer?.cancel();
    _timer = null;
    if (_disabled || !_on) return;
    _on = false;
    WakelockPlus.disable().catchError((Object e) => debugPrint('wakelock: $e'));
  }
}
