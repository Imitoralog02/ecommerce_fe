import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/features/cart/data/repositories/mock_cart_repository.dart';
import 'package:ecommerce_fe/features/cart/di/cart_providers.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_item_entity.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_snapshot.dart';
import 'package:ecommerce_fe/features/cart/presentation/viewmodels/cart_viewmodel.dart';
import 'package:ecommerce_fe/features/cart/presentation/views/cart_screen.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/checkout_request.dart';
import 'package:ecommerce_fe/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:ecommerce_fe/features/checkout/presentation/viewmodels/checkout_viewmodel.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/checkout_screen.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Checkout implements CheckoutRepository {
  CheckoutRequest? request;
  @override
  Future<OrderEntity> placeOrder(CheckoutRequest input) async {
    request = input;
    return OrderEntity(
      id: 'selected-order',
      orderDate: DateTime(2026),
      status: OrderStatus.pendingConfirmation,
      items: input.items,
      subtotal: input.quote.subtotal,
      totalAmount: input.quote.total,
      shippingAddress: input.address,
    );
  }
}

void main() {
  final products = MockProductRepository.mockCatalog;

  test(
    'selection distinguishes variants and survives quantity/server ID changes',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final vm = container.read(cartViewModelProvider.notifier);
      vm.addToCart(products.first, 'M', products.first.colorNames.first);
      vm.addToCart(products.first, 'L', products.first.colorNames.first);
      vm.selectAll(false);
      vm.selectItem(container.read(cartViewModelProvider).items.last, true);
      vm.incrementQuantity(1);
      expect(container.read(cartViewModelProvider).selectedItemCount, 2);
      expect(
        container.read(cartViewModelProvider).subtotal,
        products.first.price * 2,
      );
      final refreshed = container
          .read(cartViewModelProvider)
          .items
          .map((item) => item.copyWith(serverId: 'server-${item.selectedSize}'))
          .toList();
      vm.acceptServerSnapshot(CartSnapshot(items: refreshed));
      expect(
        container.read(cartViewModelProvider).selectedItems.single.selectedSize,
        'L',
      );
      vm.selectAll(false);
      expect(container.read(cartViewModelProvider).total, 0);
      expect(container.read(cartViewModelProvider).canCheckout, isFalse);
    },
  );

  test(
    'checkout buys selected items and retains unselected cart lines',
    () async {
      final repository = _Checkout();
      final container = ProviderContainer(
        overrides: [checkoutRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final vm = container.read(cartViewModelProvider.notifier);
      for (final product in products.take(3)) {
        vm.addToCart(
          product,
          product.availableSizes.first,
          product.colorNames.first,
        );
      }
      final chosen = container.read(cartViewModelProvider).items[1];
      vm.selectAll(false);
      vm.selectItem(chosen, true);
      final order = await container
          .read(checkoutViewModelProvider.notifier)
          .placeOrder();
      expect(order, isNotNull);
      expect(repository.request!.items.single.product.id, chosen.product.id);
      expect(repository.request!.quote.subtotal, chosen.totalPrice);
      expect(container.read(cartViewModelProvider).items.length, 2);
      expect(
        container
            .read(cartViewModelProvider)
            .items
            .any((item) => item.selectionKey == chosen.selectionKey),
        isFalse,
      );
    },
  );

  test(
    'unselected unavailable products do not block a selected available product',
    () {
      final items = [
        CartItemEntity(
          product: products[0],
          selectedSize: 'M',
          available: false,
        ),
        CartItemEntity(product: products[1], selectedSize: 'L'),
      ];
      final state = CartState(items: items);
      expect(state.canCheckout, isTrue);
      expect(state.selectedItems.single.product.id, products[1].id);
    },
  );

  for (final scale in [1.0, 1.5]) {
    testWidgets('large cart keeps payment panel fixed at text scale $scale', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final items = [
        for (final product in products.take(12))
          CartItemEntity(
            product: product,
            selectedSize: product.availableSizes.first,
            selectedColor: product.colorNames.first,
          ),
      ];
      final repository = MockCartRepository()..save(CartSnapshot(items: items));
      final container = ProviderContainer(
        overrides: [cartRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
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
            home: const CartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final panel = find.byKey(const ValueKey('cart-payment-summary'));
      final original = tester.getRect(panel);
      final list = find.byKey(const ValueKey('populated_cart'));
      await tester.drag(list, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.getRect(panel), original);
      expect(
        find.byKey(const ValueKey('cart-checkout')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('cart-select-all')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ElevatedButton>(find.byKey(const ValueKey('cart-checkout')))
            .onPressed,
        isNull,
      );
      expect(container.read(cartViewModelProvider).subtotal, 0);
      await tester.drag(list, const Offset(0, 6000));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey('cart-select-${items.first.selectionKey}')),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(cartViewModelProvider).subtotal,
        items.first.totalPrice,
      );
      expect(find.text('Đã chọn 1 sản phẩm'), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (scale == 1) {
        await tester.tap(find.byKey(const ValueKey('cart-checkout')));
        await tester.pumpAndSettle();
        expect(find.byType(CheckoutScreen), findsOneWidget);
        expect(find.text(products[1].title), findsNothing);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    });
  }
}
