// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:opennutritracker/features/settings/data/tip_store.dart';

/// The tip jar, switched off (plan AD-3, §5).
///
/// PhysiqueOS sells nothing, and its manifest removes the Play `BILLING`
/// permission (seam B3a), so the store is never reachable: [isAvailable] is
/// false, no product exists and nothing is ever bought. Upstream's
/// `TipJarCubit` already treats an unavailable store as "no tips", so it
/// needs no change, and its "forget tip" record keeps working for delete-all.
///
/// Unlike upstream's `InAppPurchaseTipStore` this never touches
/// `InAppPurchase.instance`, so Play Billing is never started.
class NoopTipStore implements TipStore {
  const NoopTipStore();

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => const Stream.empty();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(productDetails: const [], notFoundIDs: [...ids]);

  @override
  Future<bool> buyConsumable(ProductDetails product) async => false;

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {}

  @override
  Future<void> restorePurchases() async {}

  @override
  bool get needsConsume => false;

  @override
  Future<bool> consume(PurchaseDetails purchase) async => false;
}
