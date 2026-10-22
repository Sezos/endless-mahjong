import 'package:endless_mahjong/services/admob_ads_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() {
  // The app is rated 4+/Everyone for adults (target audience 18 and over): every request asks for G-rated ads
  // and says plainly that it is not child-directed (phase-2 brief 3D; Apple 2.5.18).
  test('every_ad_request_is_g_rated_and_not_child_directed', () {
    final r = AdMobAdsService.requestConfiguration;
    expect(r.maxAdContentRating, MaxAdContentRating.g);
    // ignore: deprecated_member_use
    expect(r.tagForChildDirectedTreatment, TagForChildDirectedTreatment.no);
    // ignore: deprecated_member_use
    expect(r.tagForUnderAgeOfConsent, TagForUnderAgeOfConsent.no);
  });
}
