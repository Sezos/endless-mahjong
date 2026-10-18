import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';

/// The store's own rating sheet (Apple and Google decide whether it actually appears). Called only when
/// `reviewDue` says so: after a win, never at a loss.
class ReviewService {
  Future<void> request() async {
    try {
      final r = InAppReview.instance;
      if (await r.isAvailable()) await r.requestReview();
    } catch (e) {
      debugPrint('review: $e');
    }
  }
}
