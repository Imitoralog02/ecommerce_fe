import 'dart:async';
import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/network/api_models.dart';
import 'package:ecommerce_fe/features/checkout/presentation/viewmodels/checkout_viewmodel.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/checkout_screen.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/order_confirmed_screen.dart';
import 'package:ecommerce_fe/features/cart/presentation/viewmodels/cart_viewmodel.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/orders/data/repositories/mock_order_repository.dart';
import 'package:ecommerce_fe/features/orders/di/order_providers.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_entity.dart';
import 'package:ecommerce_fe/features/orders/presentation/views/order_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _DelayedSubmission extends CheckoutViewModel {
  final result = Completer<OrderEntity?>();
  int calls = 0;
  @override
  CheckoutState build() => const CheckoutState();
  @override
  Future<void> refreshQuote() async {}
  @override
  Future<OrderEntity?> placeOrder() async {
    calls++;
    if (state.isProcessing) return null;
    state = state.copyWith(isProcessing: true);
    return result.future;
  }
}

OrderEntity _order(String status, String inventory) => orderFromApi({
  'id': 'regression-$status-$inventory',
  'createdAt': '2026-12-25T12:00:00Z',
  'status': status,
  'inventoryState': inventory,
  'items': <Object>[],
  'subtotal': 399000,
  'shippingFee': 30000,
  'discount': 0,
  'total': 429000,
  'shippingType': 'EXPRESS',
  'paymentType': 'CASH_ON_DELIVERY',
  'recipientName': 'QA',
  'phone': '0900000000',
  'addressLine': 'QA test address',
});

void main() {
  testWidgets(
    'rapid checkout submission shows success without a false failure snackbar',
    (tester) async {
      final submit = _DelayedSubmission();
      final container = ProviderContainer(
        overrides: [checkoutViewModelProvider.overrideWith(() => submit)],
      );
      addTearDown(container.dispose);
      container.read(cartViewModelProvider.notifier).restoreVideoOrder();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CheckoutScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final place = find.widgetWithText(ElevatedButton, 'Đặt hàng →');
      expect(tester.widget<ElevatedButton>(place).onPressed, isNotNull);
      await tester.tap(place);
      await tester.tap(place);
      await tester.pump();
      expect(submit.calls, 1);
      expect(find.byType(SnackBar), findsNothing);
      submit.result.complete(
        MockOrderRepository(
          MockProductRepository.mockCatalog,
        ).getOrders().first,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(OrderConfirmedScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );

  test('API cancellation follows both lifecycle and inventory state', () {
    for (final status in [
      'PENDING',
      'CONFIRMED',
      'PROCESSING',
      'SHIPPED',
      'DELIVERED',
      'CANCELLED',
      'ABANDONED',
    ]) {
      for (final inventory in [
        'PENDING',
        'RESERVED',
        'RELEASE_PENDING',
        'RELEASED',
        'FINALIZED',
      ]) {
        final order = _order(status, inventory);
        expect(
          order.canCancel,
          ['PENDING', 'CONFIRMED'].contains(status) &&
              ['PENDING', 'RESERVED'].contains(inventory),
          reason: '$status/$inventory',
        );
        expect(
          order.copyWith(status: OrderStatus.cancelled).canCancel,
          isFalse,
        );
      }
    }
  });

  for (final status in ['CONFIRMED', 'PROCESSING']) {
    testWidgets(
      '$status order exposes cancellation only when backend allows it',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              orderRepositoryProvider.overrideWithValue(
                MockOrderRepository(MockProductRepository.mockCatalog),
              ),
            ],
            child: MaterialApp(
              home: OrderDetailScreen(order: _order(status, 'RESERVED')),
            ),
          ),
        );
        await tester.pump();
        expect(
          find.text('Huỷ đơn hàng'),
          status == 'CONFIRMED' ? findsOneWidget : findsNothing,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
