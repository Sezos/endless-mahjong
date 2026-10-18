import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../app/state/settings.dart';

enum Sfx { click, match, win, shuffle, error }

enum Haptic { select, match, blocked, shuffle, win }

/// Music loop per theme and short effects, each with its own toggle. Silent in every automated run
/// (`flutter test`, or a build with `--dart-define=MUTED=true`).
class AudioService {
  final Settings settings;
  AudioService(this.settings);

  static bool get muted =>
      const bool.fromEnvironment('MUTED') || (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST'));

  AudioPlayer? _music;
  String? _track;
  final Map<Sfx, AudioPlayer> _sfx = {};

  Future<void> playMusic(String asset) async {
    if (muted) return;
    if (!settings.music) {
      await stopMusic();
      return;
    }
    if (_track == asset && _music?.state == PlayerState.playing) return;
    _track = asset;
    final p = _music ??= AudioPlayer(playerId: 'music');
    await p.setReleaseMode(ReleaseMode.loop);
    await p.setVolume(0.35);
    await p.play(AssetSource(asset.replaceFirst('assets/', '')));
  }

  Future<void> stopMusic() async {
    await _music?.stop();
    _track = null;
  }

  Future<void> pauseMusic() async => _music?.pause();
  Future<void> resumeMusic() async {
    if (!muted && settings.music && _track != null) await _music?.resume();
  }

  Future<void> play(Sfx s) async {
    if (muted || !settings.sfx) return;
    final p = _sfx[s] ??= AudioPlayer(playerId: 'sfx_${s.name}');
    await p.stop();
    await p.setVolume(s == Sfx.click ? 0.5 : 0.7);
    await p.play(AssetSource('audio/sfx_${s.name}.m4a'));
  }

  /// Gentle haptics, each kind distinct: a tick to select, a firm tap for a pair, a soft knock for a blocked tile,
  /// a strong one for a win. Off with the Vibration switch.
  void haptic(Haptic kind) {
    if (muted || !settings.haptics) return;
    switch (kind) {
      case Haptic.select:
        HapticFeedback.selectionClick();
      case Haptic.match:
        HapticFeedback.mediumImpact();
      case Haptic.blocked:
        HapticFeedback.lightImpact();
      case Haptic.shuffle:
        HapticFeedback.mediumImpact();
      case Haptic.win:
        HapticFeedback.heavyImpact();
    }
  }
}
