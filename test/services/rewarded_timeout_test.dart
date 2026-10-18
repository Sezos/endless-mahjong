import 'package:endless_mahjong/services/ads_service.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a_long_video_that_has_started_is_not_cut_off_at_5_seconds', () {
    fakeAsync((clock) {
      RewardResult? result;
      rewardedWithTimeout((ticket) async {
        ticket.markShown();
        await Future<void>.delayed(const Duration(seconds: 30));
        return RewardResult.cancelled;
      }).then((r) => result = r);
      clock.elapse(const Duration(seconds: 6));
      expect(result, isNull, reason: 'still watching');
      clock.elapse(const Duration(seconds: 25));
      expect(result, RewardResult.cancelled, reason: 'closing early earns nothing');
    });
  });

  test('no_ad_within_5_seconds_grants_the_reward_and_the_late_ad_never_shows', () {
    fakeAsync((clock) {
      RewardResult? result;
      late RewardedTicket seen;
      var lateAdShown = false;
      rewardedWithTimeout((ticket) async {
        seen = ticket;
        await Future<void>.delayed(const Duration(seconds: 8)); // the ad is still loading
        if (ticket.expired) return RewardResult.failedGranted;
        lateAdShown = true;
        return RewardResult.watched;
      }).then((r) => result = r);
      clock.elapse(const Duration(seconds: 5, milliseconds: 1));
      expect(result, RewardResult.failedGranted);
      expect(seen.expired, isTrue);
      clock.elapse(const Duration(seconds: 5));
      expect(lateAdShown, isFalse);
    });
  });
}
