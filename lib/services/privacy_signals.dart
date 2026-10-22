import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_android/shared_preferences_android.dart';

import '../core/gpp.dart';

/// What Google's consent form (UMP) has left in the platform's default preferences: the IAB TCF keys for players
/// under GDPR and the IAB GPP keys for players in a regulated US state. Read-only; the form writes them.
class PrivacySignals {
  /// GDPR (or the UK's version) applies to this player (`IABTCF_gdprApplies`).
  final bool gdprApplies;

  /// TCF purpose 1, "store and/or access information on a device" (`IABTCF_PurposeConsents`, first digit).
  final bool deviceAccessConsent;

  /// The US state decision (`IABGPP_GppSID`, `IABGPP_HDR_GppString`).
  final UsPrivacy us;

  const PrivacySignals({required this.gdprApplies, required this.deviceAccessConsent, required this.us});

  static const none = PrivacySignals(gdprApplies: false, deviceAccessConsent: false, us: UsPrivacy(usRegulated: false, optedOut: false));

  static const keys = {'IABTCF_gdprApplies', 'IABTCF_PurposeConsents', 'IABGPP_GppSID', 'IABGPP_HDR_GppString'};

  /// Android stores `IABTCF_gdprApplies` as an int and iOS as a number or string; accept either.
  factory PrivacySignals.fromPrefs(Map<String, Object?> m) {
    final applies = m['IABTCF_gdprApplies'];
    final purposes = m['IABTCF_PurposeConsents'];
    return PrivacySignals(
      gdprApplies: applies == 1 || applies == true || applies == '1',
      deviceAccessConsent: purposes is String && purposes.startsWith('1'),
      us: usPrivacy(sectionIds: m['IABGPP_GppSID']?.toString(), gppString: m['IABGPP_HDR_GppString']?.toString()),
    );
  }

  /// The platform defaults Google's SDK writes to: NSUserDefaults on iOS, the default SharedPreferences file on
  /// Android (not the app's own Flutter store).
  static Future<PrivacySignals> read() async {
    try {
      final prefs = SharedPreferencesAsync(
        options: Platform.isAndroid
            ? const SharedPreferencesAsyncAndroidOptions(backend: SharedPreferencesAndroidBackendLibrary.SharedPreferences)
            : const SharedPreferencesOptions(),
      );
      return PrivacySignals.fromPrefs(await prefs.getAll(allowList: keys));
    } catch (e) {
      debugPrint('privacy signals: $e');
      return none;
    }
  }
}
