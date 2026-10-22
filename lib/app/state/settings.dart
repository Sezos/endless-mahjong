// Private fields with public named parameters: Dart has no private named parameters, so the lint cannot apply.
// ignore_for_file: prefer_initializing_formals
import 'package:flutter/foundation.dart';

import '../../core/faces.dart';

/// Player settings. Persisted inside [SaveData]; every change notifies listeners and triggers a save.
class Settings extends ChangeNotifier {
  double _tileScale;
  TileStyle _style;
  bool _highContrast, _leftHanded, _music, _sfx, _haptics, _autoFinish, _highlightFree, _showTimes;
  String? _reminderTime;
  String _themeId;

  Settings({
    double tileScale = 1.0,
    TileStyle style = TileStyle.classic,
    bool highContrast = false,
    bool leftHanded = false,
    bool music = true,
    bool sfx = true,
    bool haptics = true,
    bool autoFinish = false,
    bool highlightFree = true,
    bool showTimes = true,
    String? reminderTime,
    String themeId = 'garden',
  })  : _tileScale = tileScale,
        _style = style,
        _highContrast = highContrast,
        _leftHanded = leftHanded,
        _music = music,
        _sfx = sfx,
        _haptics = haptics,
        _autoFinish = autoFinish,
        _highlightFree = highlightFree,
        _showTimes = showTimes,
        _reminderTime = reminderTime,
        _themeId = themeId;

  static const scales = [1.0, 1.2, 1.4];

  double get tileScale => _tileScale;
  TileStyle get style => _style;
  bool get highContrast => _highContrast;
  bool get leftHanded => _leftHanded;
  bool get music => _music;
  bool get sfx => _sfx;
  bool get haptics => _haptics;
  bool get autoFinish => _autoFinish;
  bool get highlightFree => _highlightFree;

  /// The time a board took, best times and "your time yesterday". Nothing ever counts down; this hides even the
  /// after-the-fact times (phase-2 brief rule 2.9: the store promises no countdown).
  bool get showTimes => _showTimes;
  String? get reminderTime => _reminderTime;
  String get themeId => _themeId;

  /// Footprint columns drop by one per size step (spec §3.6).
  int get sizeStep => scales.indexOf(_tileScale).clamp(0, 2);

  void _set(void Function() f) {
    f();
    notifyListeners();
  }

  set tileScale(double v) => _set(() => _tileScale = scales.contains(v) ? v : 1.0);
  set style(TileStyle v) => _set(() => _style = v);
  set highContrast(bool v) => _set(() => _highContrast = v);
  set leftHanded(bool v) => _set(() => _leftHanded = v);
  set music(bool v) => _set(() => _music = v);
  set sfx(bool v) => _set(() => _sfx = v);
  set haptics(bool v) => _set(() => _haptics = v);
  set autoFinish(bool v) => _set(() => _autoFinish = v);
  set highlightFree(bool v) => _set(() => _highlightFree = v);
  set showTimes(bool v) => _set(() => _showTimes = v);
  set reminderTime(String? v) => _set(() => _reminderTime = v);
  set themeId(String v) => _set(() => _themeId = v);

  Map<String, Object?> toJson() => {
        'tileScale': _tileScale,
        'style': _style.name,
        'highContrast': _highContrast,
        'leftHanded': _leftHanded,
        'music': _music,
        'sfx': _sfx,
        'haptics': _haptics,
        'autoFinish': _autoFinish,
        'highlightFree': _highlightFree,
        'showTimes': _showTimes,
        'reminderTime': _reminderTime,
        'themeId': _themeId,
      };

  factory Settings.fromJson(Map<String, Object?> j) => Settings(
        tileScale: (j['tileScale'] as num?)?.toDouble() ?? 1.0,
        style: TileStyle.values.firstWhere((s) => s.name == j['style'], orElse: () => TileStyle.classic),
        highContrast: j['highContrast'] as bool? ?? false,
        leftHanded: j['leftHanded'] as bool? ?? false,
        music: j['music'] as bool? ?? true,
        sfx: j['sfx'] as bool? ?? true,
        haptics: j['haptics'] as bool? ?? true,
        autoFinish: j['autoFinish'] as bool? ?? false,
        highlightFree: j['highlightFree'] as bool? ?? true,
        showTimes: j['showTimes'] as bool? ?? true,
        reminderTime: j['reminderTime'] as String?,
        themeId: j['themeId'] as String? ?? 'garden',
      );
}
