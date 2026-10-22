import 'package:endless_mahjong/core/gpp.dart';
import 'package:flutter_test/flutter_test.dart';

const _b64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';

/// Packs 2-bit fields after a 6-bit version into a GPP base64url segment (6 bits per character).
String segment(List<int> twoBitFields, {int version = 1}) {
  final bits = StringBuffer(version.toRadixString(2).padLeft(6, '0'));
  for (final f in twoBitFields) {
    bits.write(f.toRadixString(2).padLeft(2, '0'));
  }
  var s = bits.toString();
  while (s.length % 6 != 0) {
    s += '0';
  }
  return [for (var i = 0; i < s.length; i += 6) _b64[int.parse(s.substring(i, i + 6), radix: 2)]].join();
}

/// US National core fields in spec order (IAB MSPA US National v1): 6 notices, then the three opt-outs.
String usnat({int sale = 2, int sharing = 2, int targeted = 2}) => segment([1, 1, 1, 1, 1, 1, sale, sharing, targeted, 0, 0, 0, 0]);

/// Florida core fields (IAB Florida v1): 3 notices, then SaleOptOut and TargetedAdvertisingOptOut.
String usfl({int sale = 2, int targeted = 2}) => segment([1, 1, 1, sale, targeted, 0, 0]);

void main() {
  test('no_gpp_means_not_us_regulated_and_not_opted_out', () {
    final r = usPrivacy(sectionIds: null, gppString: null);
    expect(r.usRegulated, isFalse);
    expect(r.optedOut, isFalse);
  });

  test('us_national_did_not_opt_out', () {
    final r = usPrivacy(sectionIds: '7', gppString: 'DBABLA~${usnat()}');
    expect(r.usRegulated, isTrue);
    expect(r.optedOut, isFalse);
  });

  for (final field in ['sale', 'sharing', 'targeted']) {
    test('us_national_opt_out_of_$field', () {
      final s = usnat(sale: field == 'sale' ? 1 : 2, sharing: field == 'sharing' ? 1 : 2, targeted: field == 'targeted' ? 1 : 2);
      expect(usPrivacy(sectionIds: '7', gppString: 'DBABLA~$s').optedOut, isTrue);
    });
  }

  test('us_national_reads_the_core_segment_before_the_gpc_subsection', () {
    expect(usPrivacy(sectionIds: '7', gppString: 'DBABLA~${usnat(sale: 1)}.YA').optedOut, isTrue);
  });

  test('florida_layout_is_its_own', () {
    expect(usPrivacy(sectionIds: '13', gppString: 'DBABLA~${usfl()}').optedOut, isFalse);
    expect(usPrivacy(sectionIds: '13', gppString: 'DBABLA~${usfl(sale: 1)}').optedOut, isTrue);
    expect(usPrivacy(sectionIds: '13', gppString: 'DBABLA~${usfl(targeted: 1)}').optedOut, isTrue);
  });

  test('sections_follow_the_order_of_the_section_ids', () {
    // An EU TCF section (2) first, then US National (7): the US decision is the second section.
    final r = usPrivacy(sectionIds: '2_7', gppString: 'DBACNY~CQAAAAA.YAAA~${usnat(sharing: 1)}');
    expect(r.usRegulated, isTrue);
    expect(r.optedOut, isTrue);
  });

  test('eu_only_is_not_us_regulated', () {
    final r = usPrivacy(sectionIds: '2', gppString: 'DBABMA~CQAAAAA');
    expect(r.usRegulated, isFalse);
    expect(r.optedOut, isFalse);
  });

  test('garbage_never_throws_and_never_claims_an_opt_in', () {
    for (final g in ['', '~', 'DBABLA', 'DBABLA~', 'DBABLA~!!', 'x~y~z']) {
      final r = usPrivacy(sectionIds: '7', gppString: g);
      expect(r.usRegulated, isTrue, reason: g);
      expect(r.optedOut, isFalse, reason: g);
    }
    expect(usPrivacy(sectionIds: 'seven', gppString: 'DBABLA~${usnat(sale: 1)}').usRegulated, isFalse);
  });
}
