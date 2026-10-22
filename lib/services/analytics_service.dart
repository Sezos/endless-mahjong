import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../app/state/game_controller.dart';
import 'admob_ads_service.dart';

/// Sends every game event to several sinks (Firebase and attribution).
class TeeAnalytics implements Analytics {
  final List<Analytics> sinks;
  TeeAnalytics(this.sinks);
  @override
  void log(String name, [Map<String, Object> params = const {}]) {
    for (final s in sinks) {
      s.log(name, params);
    }
  }
}

/// Firebase Analytics and Crashlytics behind the game's [Analytics] sink (decisions D7, D15).
/// Collection is off at launch (Info.plist and the Android manifest say so). Events wait in a small buffer until
/// [enable] runs after the player's consent (the same moment ads start); crashes are kept on the device until then
/// and sent with it. Nothing here reads ad value, country or spend to change the game (honesty rule).
class FirebaseAnalyticsSink implements Analytics {
  static const _bufferLimit = 100;
  final List<(String, Map<String, Object>)> _buffer = [];
  bool _enabled = false;

  @override
  void log(String name, [Map<String, Object> params = const {}]) {
    if (!_enabled) {
      if (_buffer.length < _bufferLimit) _buffer.add((name, params));
      return;
    }
    _send(name, params);
  }

  void _send(String name, Map<String, Object> params) {
    // Firebase takes strings and numbers only.
    final clean = {for (final e in params.entries) e.key: e.value is num || e.value is String ? e.value : e.value.toString()};
    FirebaseAnalytics.instance.logEvent(name: name, parameters: clean).catchError((Object e) => debugPrint('analytics: $e'));
  }

  /// Ad revenue per impression, for return on ad spend (Firebase's standard ad_impression event).
  void adImpression(PaidImpression p) {
    if (!_enabled) return;
    FirebaseAnalytics.instance
        .logAdImpression(
            adPlatform: 'AdMob', adSource: p.network, adFormat: p.format, adUnitName: p.adUnit,
            value: p.valueMicros / 1e6, currency: p.currency)
        .catchError((Object e) => debugPrint('analytics: $e'));
  }

  Future<void> enable() async {
    if (_enabled) return;
    _enabled = true;
    try {
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      await FirebaseCrashlytics.instance.sendUnsentReports();
    } catch (e) {
      debugPrint('analytics: enable failed: $e');
    }
    for (final (name, params) in _buffer) {
      _send(name, params);
    }
    _buffer.clear();
  }
}
