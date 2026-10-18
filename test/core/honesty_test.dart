import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The honesty rule in code (spec §7): the rules never see money, identity or entitlements.
void main() {
  final files = Directory('lib/core').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList();

  test('core_files_exist', () => expect(files.length, greaterThanOrEqualTo(8)));

  test('core_directives_only_dart_or_core', () {
    final directive = RegExp(r'''^\s*(import|export|part)\s+['"]([^'"]+)['"]''', multiLine: true);
    final conditional = RegExp(r'''\bif\s*\([^)]*\)\s*['"]([^'"]+)['"]''');
    for (final f in files) {
      final text = f.readAsStringSync();
      final targets = [
        ...directive.allMatches(text).map((m) => m.group(2)!),
        ...conditional.allMatches(text).map((m) => m.group(1)!),
      ];
      for (final t in targets) {
        final ok = t.startsWith('dart:') || t.startsWith('package:endless_mahjong/core/') || !t.contains(':') && !t.startsWith('../');
        expect(ok, isTrue, reason: '${f.path} imports $t');
      }
    }
  });

  test('core_has_no_money_or_identity_names', () {
    final banned = RegExp(r'countryCode|country|revenue|ecpm|eCPM|purchase|entitlement|isGold|\bgold\b|installId|userId|adHistory|impression',
        caseSensitive: false);
    for (final f in files) {
      final lines = f.readAsLinesSync();
      for (var n = 0; n < lines.length; n++) {
        final line = lines[n];
        if (line.trimLeft().startsWith('///') || line.trimLeft().startsWith('//')) continue; // docs may explain the rule
        expect(banned.hasMatch(line), isFalse, reason: '${f.path}:${n + 1}: $line');
      }
    }
  });

  test('ads_removed_flag_only_in_ad_policy', () {
    for (final f in files) {
      if (f.path.endsWith('ad_policy.dart')) continue;
      expect(f.readAsStringSync().contains('adsRemoved'), isFalse, reason: f.path);
    }
  });
}
