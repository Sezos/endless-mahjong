import 'dart:io';

import 'package:endless_mahjong/core/remote_config.dart';
import 'package:endless_mahjong/services/remote_config_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final site = File('site/config/v1.json').readAsStringSync();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a_good_file_is_kept_for_the_next_launch', () async {
    final svc = RemoteConfigService(client: MockClient((_) async => http.Response(site, 200)));
    expect(await svc.refresh(), isTrue);
    final next = await svc.cachedOrDefaults();
    expect(next.ads.minGapSeconds, RemoteConfig.parse(site).ads.minGapSeconds);
  });

  test('a_broken_or_unknown_file_is_ignored', () async {
    for (final body in ['not json', '{"schema": 2}', site.replaceFirst('"event": null', '"surprise": 1')]) {
      final svc = RemoteConfigService(client: MockClient((_) async => http.Response(body, 200)));
      expect(await svc.refresh(), isFalse, reason: body);
    }
    expect((await RemoteConfigService().cachedOrDefaults()).ads.minGapSeconds, RemoteConfig.defaults().ads.minGapSeconds);
  });

  test('a_server_error_or_slow_server_changes_nothing', () async {
    final down = RemoteConfigService(client: MockClient((_) async => http.Response('oops', 500)));
    expect(await down.refresh(), isFalse);
    final slow = RemoteConfigService(client: MockClient((_) async {
      await Future<void>.delayed(const Duration(seconds: 5));
      return http.Response(site, 200);
    }));
    expect(await slow.refresh(), isFalse);
  });
}
