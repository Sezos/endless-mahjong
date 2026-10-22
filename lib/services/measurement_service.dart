import 'package:flutter/foundation.dart';
import 'package:singular_flutter_sdk/singular.dart';
import 'package:singular_flutter_sdk/singular_ad_data.dart';
import 'package:singular_flutter_sdk/singular_config.dart';

import '../app/state/game_controller.dart';
import 'admob_ads_service.dart';
import 'privacy_signals.dart';

/// Install attribution and ad revenue for the money loop (D15, phase-2 brief 3C): installs from Meta and Apple
/// Ads, the events Meta optimises on, and every paid impression for return on ad spend. Nothing here changes the
/// game (honesty rule); it only reports.
enum MeasurementGate { start, wait, declined }

/// When attribution may run.
/// - GDPR players: only after Google's form, and only with consent to device storage (TCF purpose 1).
/// - Everyone else: from launch, so an install from an ad is counted from the first second; on iOS the SDK waits
///   up to 300 s for the tracking prompt, which Google's form shows after the first won board (D7).
/// - Consent state unknown (no answer from Google yet): wait.
MeasurementGate measurementGate({required bool? consentRequired, required PrivacySignals signals}) {
  if (signals.gdprApplies) return signals.deviceAccessConsent ? MeasurementGate.start : MeasurementGate.declined;
  if (consentRequired == null || consentRequired) return MeasurementGate.wait;
  return MeasurementGate.start;
}

/// The attribution SDK behind a seam, so the rules above are unit-tested without the native plugin.
abstract class Attribution {
  bool get configured;
  void start({required bool limitDataSharing});
  void limitDataSharing(bool limit);
  void stop();
  void resume();
  void event(String name, Map<String, Object> args);
  void adRevenue(String format, String adUnit, String currency, double amount);
}

/// Singular (D15). The SDK key and secret come from the release build (`--dart-define=EM_SINGULAR_KEY=...`,
/// `EM_SINGULAR_SECRET`, read from ~/.config/endless-mahjong/singular.env by the release scripts); without them
/// it never starts.
class SingularAttribution implements Attribution {
  static const _key = String.fromEnvironment('EM_SINGULAR_KEY');
  static const _secret = String.fromEnvironment('EM_SINGULAR_SECRET');

  @override
  bool get configured => _key.isNotEmpty && _secret.isNotEmpty;

  @override
  void start({required bool limitDataSharing}) {
    final config = SingularConfig(_key, _secret)
      ..waitForTrackingAuthorizationWithTimeoutInterval = 300
      ..skAdNetworkEnabled = true
      ..limitDataSharing = limitDataSharing;
    Singular.start(config);
  }

  @override
  void limitDataSharing(bool limit) => Singular.limitDataSharing(limit);
  @override
  void stop() => Singular.stopAllTracking();
  @override
  void resume() => Singular.resumeAllTracking();

  @override
  void event(String name, Map<String, Object> args) => args.isEmpty ? Singular.event(name) : Singular.eventWithArgs(name, args);

  @override
  void adRevenue(String format, String adUnit, String currency, double amount) =>
      Singular.adRevenue(SingularAdData('AdMob', currency, amount)..withAdType(format)..withAdUnitId(adUnit));
}

/// Applies the gate, translates game events and forwards paid impressions. Also an [Analytics] sink, so the game
/// logs once and both Firebase and attribution hear it.
class Measurement implements Analytics {
  final Attribution attribution;
  bool _started = false, _stopped = false;
  bool? _limited;
  Measurement(this.attribution);

  bool get running => _started && !_stopped;

  /// Called at launch (after a silent consent check) and whenever consent may have changed: when ads start and
  /// after Privacy choices.
  void update({required bool? consentRequired, required PrivacySignals signals}) {
    if (!attribution.configured) return;
    final gate = measurementGate(consentRequired: consentRequired, signals: signals);
    final limit = signals.us.optedOut;
    // One line per decision in the device log (Console.app / logcat), for the end-to-end attribution test.
    debugPrint('measurement: gate=${gate.name} consentRequired=$consentRequired gdpr=${signals.gdprApplies} '
        'us=${signals.us.usRegulated} limited=$limit');
    if (gate == MeasurementGate.start) {
      if (!_started) {
        attribution.start(limitDataSharing: limit);
        _started = true;
        _limited = limit;
        return;
      }
      if (_stopped) {
        attribution.resume();
        _stopped = false;
      }
      if (_limited != limit) {
        attribution.limitDataSharing(limit);
        _limited = limit;
      }
    } else if (gate == MeasurementGate.declined && _started && !_stopped) {
      attribution.stop();
      _stopped = true;
    }
  }

  @override
  void log(String name, [Map<String, Object> params = const {}]) {
    if (!running) return;
    try {
      switch (name) {
        case 'tutorial_done':
          attribution.event('tutorial_complete', const {});
        case 'board_win' when params['mode'] == 'level':
          final won = params['level'];
          if (won is int) {
            attribution.event('level_reached', {'level': won + 1});
            // The event Meta optimises on (D15): an engaged player, about 15 minutes in.
            if (won == 5) attribution.event('level_5_won', const {});
          }
        case 'daily_win':
          attribution.event('daily_win', const {});
      }
    } catch (e) {
      debugPrint('measurement: $e');
    }
  }

  /// AdMob reports micros on both platforms; Singular takes currency units.
  void adImpression(PaidImpression p) {
    if (!running || p.valueMicros <= 0 || p.currency.isEmpty) return;
    try {
      attribution.adRevenue(p.format, p.adUnit, p.currency, p.valueMicros / 1e6);
    } catch (e) {
      debugPrint('measurement: $e');
    }
  }
}
