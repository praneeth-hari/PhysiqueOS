// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:opennutritracker/features/settings/domain/entity/tip_entity.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/tip_jar_cubit.dart';
import 'package:opennutritracker/physiqueos/core/tip/noop_tip_store.dart';

import '../../../helpers/fake_tip_store.dart';

void main() {
  const store = NoopTipStore();

  test('the store is never reachable and offers nothing', () async {
    expect(await store.isAvailable(), isFalse);
    expect(store.needsConsume, isFalse);
    expect(await store.purchaseStream.isEmpty, isTrue);

    final response = await store.queryProductDetails(TipSize.productIds);
    expect(response.productDetails, isEmpty);
    expect(response.notFoundIDs.toSet(), TipSize.productIds);

    final product = ProductDetails(
      id: 'tip',
      title: 'Tip',
      description: '',
      price: '1',
      rawPrice: 1,
      currencyCode: 'EUR',
    );
    final purchase = PurchaseDetails(
      productID: 'tip',
      verificationData: PurchaseVerificationData(
        localVerificationData: '',
        serverVerificationData: '',
        source: '',
      ),
      transactionDate: null,
      status: PurchaseStatus.purchased,
    );
    expect(await store.buyConsumable(product), isFalse);
    expect(await store.consume(purchase), isFalse);
    await store.completePurchase(purchase);
    await store.restorePurchases();
  });

  group('upstream TipJarCubit on the switched-off store', () {
    late FakeTipConfig config;
    late TipJarCubit cubit;

    setUp(() {
      config = FakeTipConfig();
      cubit = TipJarCubit(store, config);
    });

    tearDown(() => cubit.close());

    test('starts at app launch without error', () async {
      await cubit.start();
      expect(cubit.state.status, isNot(TipJarStatus.ready));
    });

    test(
      'loading the page shows no tips, as for any unreachable store',
      () async {
        await cubit.load();

        expect(cubit.state.status, TipJarStatus.failed);
        expect(cubit.state.tips, isEmpty);
        expect(config.writes, 0);
      },
    );

    test('delete-all can still forget an earlier tip record', () async {
      config.hasLeftTip = true;
      await cubit.load();
      expect(cubit.state.hasTipped, isTrue);

      cubit.forgetTip();

      expect(cubit.state.hasTipped, isFalse);
    });
  });
}
