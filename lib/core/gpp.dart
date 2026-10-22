/// Reads a US decision out of an IAB Global Privacy Platform string (the `IABGPP_HDR_GppString` and
/// `IABGPP_GppSID` keys Google's consent form writes for players in regulated US states).
///
/// Only the two sections Google writes are decoded: US National (section 7, IAB MSPA US National v1) and Florida
/// (section 13, IAB Florida v1). Field values: 0 not applicable, 1 opted out, 2 did not opt out.
library;

class UsPrivacy {
  /// A US state privacy law applies to this player (Google wrote a US section).
  final bool usRegulated;

  /// The player opted out of the sale or sharing of personal data, or of targeted advertising.
  final bool optedOut;

  const UsPrivacy({required this.usRegulated, required this.optedOut});
}

const _usNational = 7, _florida = 13;

/// Bit offsets of the opt-out fields (2 bits each) in each section's core segment.
const _optOutBits = {
  _usNational: [18, 20, 22], // SaleOptOut, SharingOptOut, TargetedAdvertisingOptOut
  _florida: [12, 14], // SaleOptOut, TargetedAdvertisingOptOut
};

/// US section ids registered with the GPP (7 national, 8-23 single states). Google writes 7 and 13 today.
bool _isUsSection(int id) => id >= 7 && id <= 23;

UsPrivacy usPrivacy({required String? sectionIds, required String? gppString}) {
  final ids = <int>[];
  for (final part in (sectionIds ?? '').split('_')) {
    final id = int.tryParse(part.trim());
    if (id == null) return const UsPrivacy(usRegulated: false, optedOut: false);
    ids.add(id);
  }
  final regulated = ids.any(_isUsSection);
  if (!regulated || gppString == null) return UsPrivacy(usRegulated: regulated, optedOut: false);
  // Header first, then one section per id, in the order of the ids.
  final sections = gppString.split('~');
  var optedOut = false;
  for (var k = 0; k < ids.length && k + 1 < sections.length; k++) {
    final offsets = _optOutBits[ids[k]];
    if (offsets == null) continue;
    final bits = _bits(sections[k + 1].split('.').first);
    if (bits == null) continue;
    for (final o in offsets) {
      if (o + 2 <= bits.length && int.parse(bits.substring(o, o + 2), radix: 2) == 1) optedOut = true;
    }
  }
  return UsPrivacy(usRegulated: true, optedOut: optedOut);
}

const _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';

/// GPP packs bits six to a base64url character, with no byte alignment. Null when a character is not base64url.
String? _bits(String segment) {
  if (segment.isEmpty) return null;
  final out = StringBuffer();
  for (final ch in segment.split('')) {
    final v = _alphabet.indexOf(ch);
    if (v < 0) return null;
    out.write(v.toRadixString(2).padLeft(6, '0'));
  }
  return out.toString();
}
