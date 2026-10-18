import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/remote_config.dart';

/// Remote tuning (spec §8): https://mahjong.badral.dev/config/v1.json. The last good file is kept on the device and
/// used from the next launch, so nothing changes in the middle of a session; a missing, slow (3 s) or invalid file
/// is ignored and the game uses the last good one, else the bundled defaults. The strict parser rejects anything
/// unknown, so a mistake on the server can only ever be ignored, never break the game.
class RemoteConfigService {
  static const url = 'https://mahjong.badral.dev/config/v1.json';
  static const _key = 'remote_config.v1';
  final http.Client client;
  RemoteConfigService({http.Client? client}) : client = client ?? http.Client();

  Future<RemoteConfig> cachedOrDefaults() async {
    try {
      final cached = (await SharedPreferences.getInstance()).getString(_key);
      if (cached != null) return RemoteConfig.parse(cached);
    } catch (e) {
      debugPrint('remote config: cached copy unusable: $e');
    }
    return RemoteConfig.defaults();
  }

  /// Fetches the file and keeps it for the next launch when it parses. Returns whether a new copy was kept.
  Future<bool> refresh() async {
    try {
      final r = await client.get(Uri.parse(url)).timeout(const Duration(seconds: 3));
      if (r.statusCode != 200) return false;
      RemoteConfig.parse(r.body); // validate before keeping
      await (await SharedPreferences.getInstance()).setString(_key, r.body);
      return true;
    } catch (e) {
      debugPrint('remote config: not refreshed: $e');
      return false;
    }
  }
}
