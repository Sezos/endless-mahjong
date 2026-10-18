import 'dart:convert';

import 'ad_policy.dart';
import 'rng.dart';

/// Remote config schema v1 (spec §8). The parser is strict: unknown keys, wrong types or impossible values
/// throw [ConfigError] and the app keeps its cached or bundled copy. Values that touch the player's experience
/// are clamped so remote config can only make the game kinder, never stingier or more ad-heavy than the floors.
///
/// Honesty: there is deliberately no field for country, ad value, purchase state or ad history, and experiments
/// bucket on an opaque random key. v1 keys are frozen; new keys go in schema v2 (`/config/v2.json`).
class ConfigError implements Exception {
  final String message;
  ConfigError(this.message);
  @override
  String toString() => 'ConfigError: $message';
}

class CurvePoint {
  final int level, types, tiles;
  const CurvePoint(this.level, this.types, this.tiles);
}

class AllowanceConfig {
  final int freeHints, freeShuffles, freeUndos;
  const AllowanceConfig({required this.freeHints, required this.freeShuffles, required this.freeUndos});
  static const floors = AllowanceConfig(freeHints: 1, freeShuffles: 1, freeUndos: 3);
  static const ceilings = AllowanceConfig(freeHints: 5, freeShuffles: 3, freeUndos: 10);
  AllowanceConfig clamped() => AllowanceConfig(
        freeHints: freeHints.clamp(floors.freeHints, ceilings.freeHints),
        freeShuffles: freeShuffles.clamp(floors.freeShuffles, ceilings.freeShuffles),
        freeUndos: freeUndos.clamp(floors.freeUndos, ceilings.freeUndos),
      );
}

class EventCard {
  final String text;
  final String? imageUrl;
  const EventCard(this.text, this.imageUrl);
}

class Experiment {
  final String id, param;
  final List<int> arms, split;
  const Experiment(this.id, this.param, this.arms, this.split);

  /// Arm index for an opaque random bucket key (a per-install random id). Depends on nothing else.
  int armFor(String bucketKey) {
    var r = seedFromString('$id:$bucketKey') % 100;
    for (var k = 0; k < split.length; k++) {
      r -= split[k];
      if (r < 0) return k;
    }
    return split.length - 1;
  }
}

/// Params an experiment may change. Each is clamped like the base value.
const experimentParams = {
  'ads.min_gap_seconds',
  'ads.first_session_delay_seconds',
  'ads.no_interstitial_before_level',
  'allowances.free_hints',
  'allowances.free_shuffles',
  'allowances.free_undos',
  'band_every',
};

class RemoteConfig {
  final List<CurvePoint> curve;
  final int bandEvery;
  final AdPolicyConfig ads;
  final AllowanceConfig allowances;
  final String? seasonalTheme;
  final EventCard? event;
  final String minAppVersion;
  final List<Experiment> experiments;

  const RemoteConfig({
    required this.curve,
    required this.bandEvery,
    required this.ads,
    required this.allowances,
    required this.seasonalTheme,
    required this.event,
    required this.minAppVersion,
    required this.experiments,
  });

  static RemoteConfig defaults() => parse(defaultConfigJson);

  static const _topKeys = {
    'schema', 'curve', 'band_every', 'ads', 'allowances', 'seasonal_theme', 'event', 'min_app_version', 'experiments'
  };
  static const _themes = {'garden', 'beach', 'lake', 'autumn', 'winter'};

  static RemoteConfig parse(String source) {
    final Object? root;
    try {
      root = jsonDecode(source);
    } on FormatException catch (e) {
      throw ConfigError('not JSON: ${e.message}');
    }
    final j = _map(root, 'root', _topKeys);
    if (j['schema'] != 1) throw ConfigError('schema must be 1');

    final curveRaw = j['curve'];
    if (curveRaw is! List || curveRaw.length < 2) throw ConfigError('curve needs at least two points');
    final curve = <CurvePoint>[];
    for (final p in curveRaw) {
      final m = _map(p, 'curve point', {'level', 'types', 'tiles'});
      final level = _int(m, 'level', 1, 100000), types = _int(m, 'types', 1, 34), tiles = _int(m, 'tiles', 20, 144);
      if (tiles.isOdd) throw ConfigError('curve tiles must be even');
      final pairs = tiles ~/ 2;
      if (types > pairs || pairs > 3 * types) throw ConfigError('level $level: $types types cannot fill $pairs pairs (1-3 each)');
      if (curve.isNotEmpty && level <= curve.last.level) throw ConfigError('curve levels must increase');
      curve.add(CurvePoint(level, types, tiles));
    }
    if (curve.first.level != 1) throw ConfigError('curve must start at level 1');

    final ads = _map(j['ads'], 'ads', {'min_gap_seconds', 'first_session_delay_seconds', 'no_interstitial_before_level'});
    final allow = _map(j['allowances'], 'allowances', {'free_hints', 'free_shuffles', 'free_undos'});

    final seasonal = j['seasonal_theme'];
    if (seasonal != null && (seasonal is! String || !_themes.contains(seasonal))) throw ConfigError('unknown seasonal_theme');

    EventCard? event;
    if (j['event'] != null) {
      final e = _map(j['event'], 'event', {'text', 'image_url'});
      final text = e['text'];
      if (text is! String || text.isEmpty || text.length > 80) throw ConfigError('event.text must be 1-80 characters');
      final url = e['image_url'];
      if (url != null && (url is! String || !url.startsWith('https://mahjong.badral.dev/'))) {
        throw ConfigError('event.image_url must be on https://mahjong.badral.dev/');
      }
      event = EventCard(text, url as String?);
    }

    final version = j['min_app_version'];
    if (version is! String || !RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) throw ConfigError('min_app_version must be MAJOR.MINOR.PATCH');

    final experiments = <Experiment>[];
    final expRaw = j['experiments'];
    if (expRaw is! List) throw ConfigError('experiments must be a list');
    for (final x in expRaw) {
      final m = _map(x, 'experiment', {'id', 'param', 'arms', 'split'});
      final id = m['id'], param = m['param'], arms = m['arms'], split = m['split'];
      if (id is! String || id.isEmpty) throw ConfigError('experiment id missing');
      if (param is! String || !experimentParams.contains(param)) throw ConfigError('experiment $id: param not allowed');
      if (arms is! List || arms.length < 2 || arms.any((a) => a is! int)) throw ConfigError('experiment $id: arms must be 2+ integers');
      if (split is! List || split.length != arms.length || split.any((s) => s is! int || s < 0)) {
        throw ConfigError('experiment $id: split must match arms');
      }
      if (split.fold<int>(0, (a, b) => a + (b as int)) != 100) throw ConfigError('experiment $id: split must sum to 100');
      experiments.add(Experiment(id, param, arms.cast<int>(), split.cast<int>()));
    }

    return RemoteConfig(
      curve: curve,
      bandEvery: _int(j, 'band_every', 3, 20),
      ads: AdPolicyConfig(
        minGapSeconds: _int(ads, 'min_gap_seconds', 0, 3600),
        firstSessionDelaySeconds: _int(ads, 'first_session_delay_seconds', 0, 3600),
        noInterstitialBeforeLevel: _int(ads, 'no_interstitial_before_level', 0, 1000),
      ).clamped(),
      allowances: AllowanceConfig(
        freeHints: _int(allow, 'free_hints', 0, 100),
        freeShuffles: _int(allow, 'free_shuffles', 0, 100),
        freeUndos: _int(allow, 'free_undos', 0, 100),
      ).clamped(),
      seasonalTheme: seasonal as String?,
      event: event,
      minAppVersion: version,
      experiments: experiments,
    );
  }

  /// This config with each experiment's arm for [bucketKey] applied, then clamped like any other value.
  RemoteConfig forBucket(String bucketKey) {
    var c = this;
    for (final e in experiments) {
      final v = e.arms[e.armFor(bucketKey)];
      c = c._with(e.param, v);
    }
    return c;
  }

  RemoteConfig _with(String param, int v) {
    AdPolicyConfig a = ads;
    AllowanceConfig al = allowances;
    var band = bandEvery;
    switch (param) {
      case 'ads.min_gap_seconds':
        a = AdPolicyConfig(minGapSeconds: v, firstSessionDelaySeconds: a.firstSessionDelaySeconds, noInterstitialBeforeLevel: a.noInterstitialBeforeLevel);
      case 'ads.first_session_delay_seconds':
        a = AdPolicyConfig(minGapSeconds: a.minGapSeconds, firstSessionDelaySeconds: v, noInterstitialBeforeLevel: a.noInterstitialBeforeLevel);
      case 'ads.no_interstitial_before_level':
        a = AdPolicyConfig(minGapSeconds: a.minGapSeconds, firstSessionDelaySeconds: a.firstSessionDelaySeconds, noInterstitialBeforeLevel: v);
      case 'allowances.free_hints':
        al = AllowanceConfig(freeHints: v, freeShuffles: al.freeShuffles, freeUndos: al.freeUndos);
      case 'allowances.free_shuffles':
        al = AllowanceConfig(freeHints: al.freeHints, freeShuffles: v, freeUndos: al.freeUndos);
      case 'allowances.free_undos':
        al = AllowanceConfig(freeHints: al.freeHints, freeShuffles: al.freeShuffles, freeUndos: v);
      case 'band_every':
        band = v.clamp(3, 20);
    }
    return RemoteConfig(
      curve: curve,
      bandEvery: band,
      ads: a.clamped(),
      allowances: al.clamped(),
      seasonalTheme: seasonalTheme,
      event: event,
      minAppVersion: minAppVersion,
      experiments: experiments,
    );
  }
}

Map<String, Object?> _map(Object? v, String what, Set<String> allowed) {
  if (v is! Map<String, Object?>) throw ConfigError('$what must be an object');
  for (final k in v.keys) {
    if (!allowed.contains(k)) throw ConfigError('unknown key "$k" in $what');
  }
  for (final k in allowed) {
    if (!v.containsKey(k)) throw ConfigError('missing key "$k" in $what');
  }
  return v;
}

int _int(Map<String, Object?> m, String key, int min, int max) {
  final v = m[key];
  if (v is! int || v < min || v > max) throw ConfigError('$key must be an integer in $min..$max');
  return v;
}

/// The bundled default, identical to `assets/config/default.json` (a test keeps them equal).
const defaultConfigJson = '''
{
  "schema": 1,
  "curve": [
    {"level": 1, "types": 24, "tiles": 60},
    {"level": 4, "types": 24, "tiles": 72},
    {"level": 20, "types": 28, "tiles": 100},
    {"level": 60, "types": 34, "tiles": 144}
  ],
  "band_every": 5,
  "ads": {"min_gap_seconds": 90, "first_session_delay_seconds": 180, "no_interstitial_before_level": 4},
  "allowances": {"free_hints": 1, "free_shuffles": 1, "free_undos": 3},
  "seasonal_theme": null,
  "event": null,
  "min_app_version": "1.0.0",
  "experiments": []
}
''';
