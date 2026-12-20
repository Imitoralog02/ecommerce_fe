import 'dart:async';

import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/cart/data/repositories/mock_cart_repository.dart';
import 'package:ecommerce_fe/features/cart/di/cart_providers.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_item_entity.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_snapshot.dart';
import 'package:ecommerce_fe/features/cart/presentation/viewmodels/cart_viewmodel.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/checkout_selection.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/promotion_offer.dart';
import 'package:ecommerce_fe/features/checkout/presentation/viewmodels/checkout_viewmodel.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/checkout_screen.dart';
import 'package:ecommerce_fe/features/checkout/presentation/widgets/checkout_coupon_sheet.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/wallet/data/repositories/mock_wallet_repository.dart';
import 'package:ecommerce_fe/features/wallet/di/wallet_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

PromotionOffer _offer(
  String code, {
  double minimum = 0,
  bool available = true,
  int? remaining = 1,
  DateTime? endsAt,
}) => PromotionOffer(
  code: code,
  title: 'Ưu đãi $code',
  type: 'FIXED',
  value: 50000,
  minSubtotal: minimum,
  available: available,
  remainingUses: remaining,
  endsAt: endsAt,
);

class _Promotions extends RemoteCheckoutRepository {
  _Promotions(ApiClient api) : super(api, RemoteCartRepository(api));

  List<PromotionOffer> offers = [_offer('SAVE'), _offer('SHIP')];
  final discounts = {'SAVE': 40000.0, 'SHIP': 30000.0};
  final calls = <({String? code, List<String>? ids, ShippingType shipping})>[];
  int? failure;
  Completer<void>? pending;
  final rejectedCodes = {'REJECTED'};

  @override
  Future<List<PromotionOffer>> loadPromotions() async {
    await pending?.future;
    if (failure != null) throw ApiException(failure!, 'Không tải được dữ liệu');
    return offers;
  }

  @override
  Future<Map<String, dynamic>> quote(
    ShippingType shipping, {
    String? couponCode,
    List<String>? cartItemIds,
  }) async {
    calls.add((code: couponCode, ids: cartItemIds, shipping: shipping));
    if (rejectedCodes.contains(couponCode)) {
      throw const ApiException(409, 'Hết lượt');
    }
    if (couponCode == 'UNAVAILABLE') {
      throw const ApiException(503, 'Mất kết nối');
    }
    final discount = discounts[couponCode] ?? 0;
    return {
      'subtotal': 300000,
      'shippingFee': 30000,
      'discount': discount,
      'total': 330000 - discount,
      'quoteFingerprint': 'quote-$couponCode',
    };
  }
}

ProviderContainer _container({_Promotions? remote}) {
  final products = MockProductRepository.mockCatalog;
  final items = [
    for (var i = 0; i < 2; i++)
      CartItemEntity(
        serverId: 'line-$i',
        product: products[i],
        selectedSize: products[i].availableSizes.first,
        selectedColor: products[i].colorNames.first,
      ),
  ];
  final container = ProviderContainer(
    overrides: [
      cartRepositoryProvider.overrideWithValue(
        MockCartRepository()..save(CartSnapshot(items: items)),
      ),
      walletRepositoryProvider.overrideWithValue(MockWalletRepository()),
      if (remote != null) checkoutRepositoryProvider.overrideWithValue(remote),
    ],
  );
  final cart = container.read(cartViewModelProvider.notifier);
  cart.selectAll(false);
  cart.selectItem(items.first, true);
  return container;
}

Widget _app(ProviderContainer container, Widget child, double scale) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: child,
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'previews only server-eligible offers for selected lines, in savings order',
    () async {
      final remote = _Promotions(ApiClient())
        ..offers = [
          _offer('SHIP'),
          _offer('TOO_HIGH', minimum: 300001),
          _offer('DISABLED', available: false),
          _offer('USED', remaining: 0),
          _offer('EXPIRED', endsAt: DateTime(2000)),
          _offer('REJECTED'),
          _offer('ZERO'),
          _offer('SAVE'),
        ];
      final container = _container(remote: remote);
      addTearDown(container.dispose);
      final vm = container.read(checkoutViewModelProvider.notifier);
      await vm.refreshQuote();
      final originalQuote = container
          .read(checkoutViewModelProvider)
          .serverQuote;
      await vm.loadOffers();
      final state = container.read(checkoutViewModelProvider);
      expect(state.offers.map((e) => e.code), ['SAVE', 'SHIP']);
      expect(state.offers.first.previewDiscount, 40000);
      expect(state.serverQuote, same(originalQuote));
      expect(state.couponCode, isNull);
      expect(state.offersError, isNull);
      expect(state.isLoadingOffers, isFalse);
      expect(
        remote.calls.every((call) => call.ids!.join() == 'line-0'),
        isTrue,
      );
      expect(remote.calls.map((call) => call.code), [
        null,
        null,
        'SHIP',
        'REJECTED',
        'ZERO',
        'SAVE',
      ]);
      expect(await vm.applyCoupon('SAVE'), isTrue);
      expect(
        container.read(checkoutViewModelProvider).serverQuote!.total,
        290000,
      );
      expect(await vm.applyCoupon(''), isTrue);
      expect(container.read(checkoutViewModelProvider).couponCode, isNull);
      expect(
        container.read(checkoutViewModelProvider).serverQuote!.total,
        330000,
      );
    },
  );

  test(
    'server failure has a retryable error rather than an empty offers message',
    () async {
      final remote = _Promotions(ApiClient())..offers = [_offer('UNAVAILABLE')];
      final container = _container(remote: remote);
      addTearDown(container.dispose);
      final vm = container.read(checkoutViewModelProvider.notifier);
      await vm.loadOffers();
      expect(container.read(checkoutViewModelProvider).offersError, isNotNull);
      remote.offers = [_offer('SAVE')];
      await vm.loadOffers();
      expect(container.read(checkoutViewModelProvider).offersError, isNull);
      expect(
        container.read(checkoutViewModelProvider).offers.single.code,
        'SAVE',
      );
    },
  );

  test(
    'a selection change during loading does not publish stale offers',
    () async {
      final remote = _Promotions(ApiClient())..pending = Completer<void>();
      final container = _container(remote: remote);
      addTearDown(container.dispose);
      final vm = container.read(checkoutViewModelProvider.notifier);
      final loading = vm.loadOffers();
      container.read(cartViewModelProvider.notifier).selectAll(false);
      remote.pending!.complete();
      await loading;
      expect(container.read(checkoutViewModelProvider).offers, isEmpty);
      expect(
        container.read(checkoutViewModelProvider).isLoadingOffers,
        isFalse,
      );
    },
  );

  test(
    'local offers obey wallet, product and shipping conditions and can be removed',
    () async {
      final container = _container();
      addTearDown(container.dispose);
      final vm = container.read(checkoutViewModelProvider.notifier);
      await vm.loadOffers();
      expect(
        container.read(checkoutViewModelProvider).offers.map((e) => e.code),
        contains('FREESHIP40K'),
      );
      expect(
        container.read(checkoutViewModelProvider).offers.map((e) => e.code),
        isNot(contains('VIPDIAMOND')),
      );
      expect(await vm.applyCoupon('FREESHIP40K'), isTrue);
      expect(
        container.read(cartViewModelProvider).appliedCoupon,
        'FREESHIP40K',
      );
      expect(await vm.applyCoupon(''), isTrue);
      expect(container.read(cartViewModelProvider).appliedCoupon, isNull);
      vm.setShipping(ShippingType.storePickup);
      await vm.loadOffers();
      expect(
        container.read(checkoutViewModelProvider).offers.map((e) => e.code),
        isNot(contains('FREESHIP40K')),
      );
    },
  );

  for (final scale in [1.0, 1.5]) {
    testWidgets(
      'checkout opens applicable offers and applies/removes selection at scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final remote = _Promotions(ApiClient());
        final container = _container(remote: remote);
        addTearDown(container.dispose);
        await tester.pumpWidget(_app(container, const CheckoutScreen(), scale));
        await tester.pumpAndSettle();
        final picker = find.byKey(const ValueKey('checkout-coupon-picker'));
        await tester.ensureVisible(picker);
        await tester.pumpAndSettle();
        await tester.tap(picker);
        await tester.pumpAndSettle();
        expect(find.byType(CheckoutCouponSheet), findsOneWidget);
        expect(find.text('Ưu đãi phù hợp'), findsOneWidget);
        final offer = find.byKey(const ValueKey('checkout-offer-SAVE'));
        expect(offer, findsOneWidget);
        await tester.tap(
          find.descendant(of: offer, matching: find.text('Áp dụng')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CheckoutCouponSheet), findsNothing);
        expect(container.read(checkoutViewModelProvider).couponCode, 'SAVE');
        expect(
          container.read(checkoutViewModelProvider).serverQuote!.total,
          290000,
        );
        await tester.tap(picker);
        await tester.pumpAndSettle();
        expect(find.text('Đang dùng: SAVE'), findsOneWidget);
        await tester.tap(find.text('Bỏ mã'));
        await tester.pumpAndSettle();
        expect(container.read(checkoutViewModelProvider).couponCode, isNull);
        expect(
          container.read(checkoutViewModelProvider).serverQuote!.total,
          330000,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets('offers sheet retries errors and explains empty results', (
    tester,
  ) async {
    final remote = _Promotions(ApiClient())..failure = 503;
    final container = _container(remote: remote);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      _app(container, const Scaffold(body: CheckoutCouponSheet()), 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thử lại'), findsOneWidget);
    remote.failure = null;
    remote.offers = [];
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có ưu đãi phù hợp'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'an offer exhausted after preview shows an error and refreshes the list',
    (tester) async {
      final remote = _Promotions(ApiClient());
      final container = _container(remote: remote);
      addTearDown(container.dispose);
      final vm = container.read(checkoutViewModelProvider.notifier);
      await vm.refreshQuote();
      await tester.pumpWidget(
        _app(container, const Scaffold(body: CheckoutCouponSheet()), 1),
      );
      await tester.pumpAndSettle();
      remote.rejectedCodes.add('SAVE');
      final offer = find.byKey(const ValueKey('checkout-offer-SAVE'));
      await tester.tap(
        find.descendant(of: offer, matching: find.text('Áp dụng')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hết lượt'), findsOneWidget);
      expect(find.byKey(const ValueKey('checkout-offer-SAVE')), findsNothing);
      expect(find.byKey(const ValueKey('checkout-offer-SHIP')), findsOneWidget);
      expect(container.read(checkoutViewModelProvider).couponCode, isNull);
      expect(
        container.read(checkoutViewModelProvider).serverQuote!.total,
        330000,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
