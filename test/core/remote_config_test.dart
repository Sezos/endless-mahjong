import 'dart:convert';
import 'dart:io';

import 'package:endless_mahjong/core/ad_policy.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> base() => jsonDecode(defaultConfigJson) as Map<String, Object?>;
RemoteConfig parseMap(Map<String, Object?> m) => RemoteConfig.parse(jsonEncode(m));

void main() {
  test('bundled_default_parses_and_matches_asset', () {
    RemoteConfig.defaults();
    expect(jsonDecode(File('assets/config/default.json').readAsStringSync()), jsonDecode(defaultConfigJson));
  });

  test('rejects_unknown_key', () {
    expect(() => parseMap(base()..['country_multiplier'] = 2), throwsA(isA<ConfigError>()));
    final ads = Map<String, Object?>.from(base()['ads'] as Map)..['ecpm_floor'] = 3;
    expect(() => parseMap(base()..['ads'] = ads), throwsA(isA<ConfigError>()));
  });

  test('schema_has_no_forbidden_fields', () {
    final keys = <String>{};
    void walk(Object? v) {
      if (v is Map) {
        keys.addAll(v.keys.cast<String>());
        v.values.forEach(walk);
      } else if (v is List) {
        v.forEach(walk);
      }
    }

    walk(base());
    for (final k in keys) {
      expect(RegExp(r'country|ecpm|revenue|purchase|paid|ad_history|user|value').hasMatch(k), isFalse, reason: k);
    }
  });

  test('clamps_ad_floors_and_allowances', () {
    final m = base()
      ..['ads'] = {'min_gap_seconds': 30, 'first_session_delay_seconds': 60, 'no_interstitial_before_level': 1}
      ..['allowances'] = {'free_hints': 0, 'free_shuffles': 0, 'free_undos': 1};
    final c = parseMap(m);
    expect(c.ads.minGapSeconds, AdPolicyConfig.floors.minGapSeconds);
    expect(c.ads.firstSessionDelaySeconds, 180);
    expect(c.ads.noInterstitialBeforeLevel, 4);
    expect(c.allowances.freeHints, 1);
    expect(c.allowances.freeShuffles, 1);
    expect(c.allowances.freeUndos, 3);
  });

  test('rejects_types_pairs_out_of_range', () {
    final m = base()..['curve'] = [
        {'level': 1, 'types': 24, 'tiles': 60},
        {'level': 60, 'types': 20, 'tiles': 144}, // 72 pairs need >= 24 types
      ];
    expect(() => parseMap(m), throwsA(isA<ConfigError>()));
    final odd = base()..['curve'] = [
        {'level': 1, 'types': 24, 'tiles': 61},
        {'level': 60, 'types': 34, 'tiles': 144},
      ];
    expect(() => parseMap(odd), throwsA(isA<ConfigError>()));
  });

  test('event_image_must_be_on_our_domain', () {
    expect(() => parseMap(base()..['event'] = {'text': 'Autumn is here', 'image_url': 'https://example.com/a.jpg'}), throwsA(isA<ConfigError>()));
    expect(parseMap(base()..['event'] = {'text': 'Autumn is here', 'image_url': 'https://mahjong.badral.dev/e/autumn.jpg'}).event!.text,
        'Autumn is here');
  });

  test('experiment_bucket_depends_only_on_bucket_key_and_is_clamped', () {
    final m = base()
      ..['experiments'] = [
        {'id': 'gap', 'param': 'ads.min_gap_seconds', 'arms': [60, 120], 'split': [50, 50]},
      ];
    final c = parseMap(m);
    final a = c.forBucket('install-abc'), b = c.forBucket('install-abc');
    expect(a.ads.minGapSeconds, b.ads.minGapSeconds);
    final seen = {for (var i = 0; i < 200; i++) c.forBucket('k$i').ads.minGapSeconds};
    expect(seen, {90, 120}, reason: 'the 60 s arm is clamped up to the 90 s floor');
  });

  test('experiment_param_whitelist', () {
    final m = base()
      ..['experiments'] = [
        {'id': 'x', 'param': 'curve', 'arms': [1, 2], 'split': [50, 50]},
      ];
    expect(() => parseMap(m), throwsA(isA<ConfigError>()));
  });
}
