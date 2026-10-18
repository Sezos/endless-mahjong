import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../app/state/save_data.dart';

/// Premium, a one-time purchase (decisions D18). The store remembers it, so Restore always brings it back.
/// The flag is also kept in the save so the game works offline. Gold (a subscription) follows in 1.2, with
/// proper renewal checks.
class PurchaseService extends ChangeNotifier {
  static const premiumId = 'endlessmahjong.premium';
  final SaveData data;
  final Future<void> Function() save;
  PurchaseService({required this.data, required this.save});

  bool available = false, busy = false, failed = false, _loading = false;
  ProductDetails? premium;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  /// Safe to call again (the Shop does when the price is missing, e.g. after an offline launch).
  Future<void> init() async {
    if (_loading) return;
    _loading = true;
    try {
      final iap = InAppPurchase.instance;
      available = await iap.isAvailable();
      if (!available) return;
      _sub ??= iap.purchaseStream.listen(_onPurchases, onError: (Object e) => debugPrint('purchase: $e'));
      final r = await iap.queryProductDetails({premiumId});
      premium = r.productDetails.where((p) => p.id == premiumId).firstOrNull;
    } catch (e) {
      debugPrint('purchase: init failed: $e');
      available = false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// The Shop calls this: loads the price again if an earlier attempt failed (offline launch, store not ready).
  void retryIfMissing() {
    if (premium == null && !_loading) unawaited(init());
  }

  Future<void> buyPremium() async {
    final p = premium;
    if (p == null || busy) return;
    busy = true;
    failed = false;
    notifyListeners();
    try {
      // Android returns false (and sends nothing on the stream) when the flow can't start, e.g. already owned.
      final started = await InAppPurchase.instance.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
      if (!started) {
        busy = false;
        failed = true;
        notifyListeners();
        unawaited(restore()); // an owner on a new phone gets Premium back instead of a dead button
      }
    } catch (e) {
      debugPrint('purchase: $e');
      busy = false;
      failed = true;
      notifyListeners();
    }
  }

  Future<void> restore() async {
    try {
      await InAppPurchase.instance.restorePurchases();
    } catch (e) {
      debugPrint('purchase: restore failed: $e');
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID == premiumId && (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored)) {
        data.premium = true;
        await save();
      }
      if (p.status == PurchaseStatus.error) failed = true;
      if (p.status != PurchaseStatus.pending) busy = false;
      if (p.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(p);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
