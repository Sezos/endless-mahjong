import 'package:endless_mahjong/core/gpp.dart';
import 'package:endless_mahjong/services/admob_ads_service.dart';
import 'package:endless_mahjong/services/measurement_service.dart';
import 'package:endless_mahjong/services/privacy_signals.dart';
import 'package:flutter_test/flutter_test.dart';

class RecordingAttribution implements Attribution {
  final calls = <String>[];
  bool? limited;
  @override
  bool get configured => true;
  @override
  void start({required bool limitDataSharing}) {
    calls.add('start');
    limited = limitDataSharing;
  }

  @override
  void limitDataSharing(bool limit) {
    calls.add('limit:$limit');
    limited = limit;
  }

  @override
  void stop() => calls.add('stop');
  @override
  void resume() => calls.add('resume');
  @override
  void event(String name, Map<String, Object> args) => calls.add(args.isEmpty ? name : '$name$args');
  @override
  void adRevenue(String format, String adUnit, String currency, double amount) => calls.add('rev:$format:$currency:$amount');
}

const us = UsPrivacy(usRegulated: true, optedOut: false);
const usOut = UsPrivacy(usRegulated: true, optedOut: true);
const elsewhere = UsPrivacy(usRegulated: false, optedOut: false);

void main() {
  group('gate', () {
    test('outside_gdpr_starts_at_launch', () {
      expect(measurementGate(consentRequired: false, signals: const PrivacySignals(gdprApplies: false, deviceAccessConsent: false, us: elsewhere)),
          MeasurementGate.start);
    });

    test('gdpr_player_waits_for_googles_form', () {
      expect(measurementGate(consentRequired: true, signals: PrivacySignals.none), MeasurementGate.wait);
    });

    test('gdpr_player_starts_only_with_device_access_consent', () {
      expect(measurementGate(consentRequired: false, signals: const PrivacySignals(gdprApplies: true, deviceAccessConsent: true, us: elsewhere)),
          MeasurementGate.start);
      expect(measurementGate(consentRequired: false, signals: const PrivacySignals(gdprApplies: true, deviceAccessConsent: false, us: elsewhere)),
          MeasurementGate.declined);
    });

    test('unknown_consent_waits', () {
      expect(measurementGate(consentRequired: null, signals: PrivacySignals.none), MeasurementGate.wait);
    });
  });

  group('signals', () {
    test('read_from_the_iab_keys_whatever_their_type', () {
      final s = PrivacySignals.fromPrefs({'IABTCF_gdprApplies': 1, 'IABTCF_PurposeConsents': '1101', 'IABGPP_GppSID': '2'});
      expect(s.gdprApplies, isTrue);
      expect(s.deviceAccessConsent, isTrue);
      expect(s.us.usRegulated, isFalse);
      final ios = PrivacySignals.fromPrefs({'IABTCF_gdprApplies': '1', 'IABTCF_PurposeConsents': '0111'});
      expect(ios.gdprApplies, isTrue);
      expect(ios.deviceAccessConsent, isFalse);
      expect(PrivacySignals.fromPrefs(const {}).gdprApplies, isFalse);
    });
  });

  group('measurement', () {
    test('starts_once_and_limits_sharing_for_a_us_opt_out', () {
      final a = RecordingAttribution();
      final m = Measurement(a);
      m.update(consentRequired: false, signals: const PrivacySignals(gdprApplies: false, deviceAccessConsent: false, us: usOut));
      m.update(consentRequired: false, signals: const PrivacySignals(gdprApplies: false, deviceAccessConsent: false, us: usOut));
      expect(a.calls.where((c) => c == 'start'), hasLength(1));
      expect(a.limited, isTrue);
      m.update(consentRequired: false, signals: const PrivacySignals(gdprApplies: false, deviceAccessConsent: false, us: us));
      expect(a.calls.last, 'limit:false', reason: 'a changed choice in Privacy choices is passed on');
    });

    test('withdrawn_gdpr_consent_stops_and_a_new_yes_resumes', () {
      final a = RecordingAttribution();
      final m = Measurement(a);
      m.update(consentRequired: false, signals: const PrivacySignals(gdprApplies: true, deviceAccessConsent: true, us: elsewhere));
      m.update(consentRequired: false, signals: const PrivacySignals(gdprApplies: true, deviceAccessConsent: false, us: elsewhere));
      m.log('tutorial_done');
      m.update(consentRequired: false, signals: const PrivacySignals(gdprApplies: true, deviceAccessConsent: true, us: elsewhere));
      expect(a.calls, ['start', 'stop', 'resume']);
    });

    test('nothing_is_sent_before_start', () {
      final a = RecordingAttribution();
      final m = Measurement(a);
      m.update(consentRequired: true, signals: PrivacySignals.none);
      m.log('tutorial_done');
      m.adImpression(PaidImpression('banner', 'unit', 'AdMob Network', 2500, 'USD', 'estimated', DateTime(2026)));
      expect(a.calls, isEmpty);
    });

    test('maps_game_events_to_the_attribution_events', () {
      final a = RecordingAttribution();
      final m = Measurement(a)..update(consentRequired: false, signals: PrivacySignals.none);
      m.log('tutorial_done');
      m.log('board_win', {'mode': 'level', 'level': 4});
      m.log('board_win', {'mode': 'level', 'level': 5});
      m.log('daily_win', {'mode': 'daily', 'level': 0});
      m.log('hint');
      expect(a.calls, ['start', 'tutorial_complete', 'level_reached{level: 5}', 'level_reached{level: 6}', 'level_5_won', 'daily_win']);
    });

    test('ad_revenue_in_currency_units_never_zero', () {
      final a = RecordingAttribution();
      final m = Measurement(a)..update(consentRequired: false, signals: PrivacySignals.none);
      m.adImpression(PaidImpression('interstitial', 'unit', 'AdMob Network', 12500, 'USD', 'estimated', DateTime(2026)));
      m.adImpression(PaidImpression('banner', 'unit', 'AdMob Network', 0, 'USD', 'estimated', DateTime(2026)));
      expect(a.calls.where((c) => c.startsWith('rev')), ['rev:interstitial:USD:0.0125']);
    });
  });
}
