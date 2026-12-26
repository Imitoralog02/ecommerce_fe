// Android native tests: use tools/run-android-integration.ps1 -Target <this file>.
// Never use plain flutter test integration_test on an emulator with user app data.
import 'dart:convert';
import 'package:ecommerce_fe/main.dart' as app;
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/core/utils/currency_formatter.dart';
import 'package:ecommerce_fe/features/home/presentation/viewmodels/home_viewmodel.dart';
import 'package:ecommerce_fe/features/cart/presentation/viewmodels/cart_viewmodel.dart';
import 'package:ecommerce_fe/features/cart/di/cart_providers.dart';
import 'package:ecommerce_fe/features/cart/presentation/views/cart_screen.dart';
import 'package:ecommerce_fe/features/product_detail/presentation/views/product_detail_screen.dart';
import 'package:ecommerce_fe/features/checkout/presentation/viewmodels/checkout_viewmodel.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/order_confirmed_screen.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/checkout_selection.dart';
import 'package:ecommerce_fe/features/orders/di/order_providers.dart';
import 'package:ecommerce_fe/features/orders/presentation/viewmodels/order_viewmodel.dart';
import 'package:ecommerce_fe/features/orders/presentation/views/order_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const run = String.fromEnvironment('E2E_RUN_ID');
const buyerEmail = String.fromEnvironment('E2E_BUYER_EMAIL');
const buyerPassword = String.fromEnvironment('E2E_BUYER_PASSWORD');
const purchasedId = String.fromEnvironment('E2E_PRODUCT_ID');
const retainedId = String.fromEnvironment('E2E_OTHER_PRODUCT_ID');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'post P1 native guest to COD checkout, backend sync and cancellation',
    (tester) async {
      expect(const bool.fromEnvironment('E2E_MAIN_ACCEPTANCE'), isTrue);
      expect(run, 'd620443f367f');
      expect(buyerEmail, contains(run));
      expect(
        Uri.parse(const String.fromEnvironment('API_BASE_URL')).port,
        8080,
      );
      final checkpoints = <String>[];
      void passed(String name) {
        checkpoints.add(name);
        debugPrint('POST_P1 PASS $name');
      }

      Future<void> waitFor(
        bool Function() condition,
        String label, {
        int seconds = 45,
      }) async {
        final end = DateTime.now().add(Duration(seconds: seconds));
        while (!condition() && DateTime.now().isBefore(end)) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(condition(), isTrue, reason: label);
      }

      Future<void> tap(Finder finder) async {
        await waitFor(() => finder.evaluate().isNotEmpty, 'Requested control');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.ensureVisible(finder.first);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(finder.first);
        await tester.pump(const Duration(milliseconds: 650));
      }

      Future<void> open(Widget screen) async {
        AppRouter.navigatorKey.currentState!.push(
          AppRouter.page(builder: (_) => screen),
        );
        await tester.pump(const Duration(milliseconds: 600));
      }

      Finder field(String hint) => find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText == hint || w.decoration?.labelText == hint),
      );
      List<Map<String, dynamic>> shape(dynamic value) =>
          (value['items'] as List)
              .map(
                (i) => <String, dynamic>{
                  'id': i['id'],
                  'product': i['product']['id'],
                  'quantity': i['quantity'],
                  'revision': i['revision'],
                },
              )
              .toList()
            ..sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));

      await app.main();
      await tester.pump(const Duration(seconds: 3));
      if (find.text('Bỏ qua').evaluate().isNotEmpty) {
        await tap(find.text('Bỏ qua'));
      }
      final container = ProviderScope.containerOf(
        AppRouter.navigatorKey.currentContext!,
        listen: false,
      );
      final products =
          container.read(productRepositoryProvider) as RemoteProductRepository;
      final api = products.api;
      expect(
        api.isAuthenticated,
        isFalse,
        reason: 'Use a fresh isolated .e2e package',
      );
      await waitFor(
        () => container.read(homeViewModelProvider).allProducts.isNotEmpty,
        'Guest Home real catalog',
      );
      expect(container.read(homeViewModelProvider).usingSampleCatalog, isFalse);
      expect(container.read(homeViewModelProvider).errorMessage, isNull);
      passed('guest_home_real_catalog_without_login');
      final product = await tester.runAsync(
        () => products.getProductById(purchasedId),
      );
      expect(product, isNotNull);
      await open(ProductDetailScreen(product: product!));
      await tap(find.text('THÊM VÀO GIỎ'));
      await waitFor(
        () => field('Nhập địa chỉ email của bạn').evaluate().isNotEmpty,
        'Guest purchase redirects to login',
      );
      expect(api.isAuthenticated, isFalse);
      passed('guest_add_cart_requires_login');
      await tester.enterText(field('Nhập địa chỉ email của bạn'), buyerEmail);
      await tester.enterText(field('Nhập mật khẩu'), buyerPassword);
      await tap(find.text('Đăng nhập  →'));
      await waitFor(() => api.isAuthenticated, 'QA login');
      await tester.pump(const Duration(seconds: 2));
      final me = await tester.runAsync(() => api.get('/me'));
      expect((me as Map)['role'], 'CUSTOMER');
      passed('qa_customer_login');
      final originalCart = await tester.runAsync(() => api.get('/cart'));
      final originalOrders =
          await tester.runAsync(() => api.get('/orders')) as List;
      final originalOrderIds = originalOrders.map((o) => o['id']).toSet();
      expect(
        (originalCart as Map)['items'].any(
          (i) => [purchasedId, retainedId].contains(i['product']['id']),
        ),
        isFalse,
      );
      final availabilityPath =
          '/products/$purchasedId/availability?size=${Uri.encodeComponent(product.availableSizes.first)}&color=${Uri.encodeComponent(product.colorNames.first)}';
      final beforeAvailability =
          await tester.runAsync(() => api.get(availabilityPath, auth: false))
              as Map;
      String? orderId;
      try {
        for (final id in [purchasedId, retainedId]) {
          final p = await tester.runAsync(() => products.getProductById(id));
          await open(ProductDetailScreen(product: p!));
          await tap(find.text('THÊM VÀO GIỎ'));
          await tester.pump(const Duration(seconds: 1));
          AppRouter.navigatorKey.currentState!.pop();
          await tester.pump(const Duration(milliseconds: 500));
        }
        await open(const CartScreen());
        final cartVm = container.read(cartViewModelProvider.notifier);
        await tester.runAsync(cartVm.refreshFromServer);
        await tester.pump(const Duration(seconds: 1));
        var cartState = container.read(cartViewModelProvider);
        expect(
          cartState.items.length,
          (originalCart['items'] as List).length + 2,
        );
        var purchased = cartState.items.singleWhere(
          (i) => i.product.id == purchasedId,
        );
        final card = find.byKey(ValueKey(purchased.selectionKey));
        await tap(
          find.descendant(of: card, matching: find.byTooltip('Tăng số lượng')),
        );
        await tester.runAsync(
          () => (container.read(cartRepositoryProvider) as RemoteCartRepository)
              .settle(),
        );
        await tester.pump(const Duration(milliseconds: 500));
        final increased = await tester.runAsync(() => api.get('/cart')) as Map;
        expect(
          (increased['items'] as List).singleWhere(
            (i) => i['product']['id'] == purchasedId,
          )['quantity'],
          2,
        );
        expect(
          container
              .read(cartViewModelProvider)
              .items
              .singleWhere((i) => i.product.id == purchasedId)
              .quantity,
          2,
        );
        await tap(
          find.descendant(of: card, matching: find.byTooltip('Giảm số lượng')),
        );
        await tester.runAsync(
          () => (container.read(cartRepositoryProvider) as RemoteCartRepository)
              .settle(),
        );
        await tester.pump(const Duration(milliseconds: 500));
        passed('product_variant_add_and_quantity_sync');
        cartState = container.read(cartViewModelProvider);
        for (final line in cartState.items.where(
          (i) => i.product.id != purchasedId,
        )) {
          if (container.read(cartViewModelProvider).isSelected(line)) {
            await tap(find.byKey(ValueKey('cart-select-${line.selectionKey}')));
          }
        }
        expect(container.read(cartViewModelProvider).selectedItemCount, 1);
        final beforeCheckout = await tester.runAsync(() => api.get('/cart'));
        final untouched = shape(beforeCheckout)
          ..removeWhere((i) => i['product'] == purchasedId);
        await tap(find.byKey(const ValueKey('cart-checkout')));
        await waitFor(
          () => find.text('Đặt hàng →').evaluate().isNotEmpty,
          'Checkout screen',
        );
        final checkoutVm = container.read(checkoutViewModelProvider.notifier);
        await waitFor(
          () =>
              container.read(checkoutViewModelProvider).serverQuote != null &&
              !container.read(checkoutViewModelProvider).isQuoting,
          'Initial server quote',
        );
        expect(
          container.read(checkoutViewModelProvider).serverQuote!.shippingFee,
          30000,
        );
        await tap(find.text('Giao tiêu chuẩn'));
        await waitFor(
          () =>
              container.read(checkoutViewModelProvider).serverQuote != null &&
              !container.read(checkoutViewModelProvider).isQuoting,
          'Standard quote',
        );
        expect(
          container.read(checkoutViewModelProvider).serverQuote!.shippingFee,
          0,
        );
        await tap(find.text('Giao hỏa tốc'));
        await waitFor(
          () =>
              container.read(checkoutViewModelProvider).serverQuote != null &&
              !container.read(checkoutViewModelProvider).isQuoting,
          'Express quote',
        );
        expect(
          await tester.runAsync(
            () => checkoutVm.applyCoupon('POST-P1-INVALID-$run'),
          ),
          isFalse,
        );
        await waitFor(
          () =>
              container.read(checkoutViewModelProvider).serverQuote != null &&
              !container.read(checkoutViewModelProvider).isQuoting,
          'Quote recovers after invalid code',
        );
        expect(container.read(checkoutViewModelProvider).couponCode, isNull);
        expect(
          container.read(checkoutViewModelProvider).paymentType,
          PaymentType.cashOnDelivery,
        );
        final serverQuote =
            await tester.runAsync(
                  () => api.post('/orders/quote', {
                    'shippingType': 'EXPRESS',
                    'cartItemIds': [
                      container
                          .read(cartViewModelProvider)
                          .selectedItems
                          .single
                          .serverId,
                    ],
                  }),
                )
                as Map;
        final quote = container.read(checkoutViewModelProvider).serverQuote!;
        expect(quote.subtotal, serverQuote['subtotal']);
        expect(quote.discount, serverQuote['discount']);
        expect(quote.shippingFee, serverQuote['shippingFee']);
        expect(quote.total, serverQuote['total']);
        expect(quote.fingerprint, serverQuote['quoteFingerprint']);
        expect(quote.subtotal, product.price);
        expect(find.text(CurrencyFormatter.vnd(quote.total)), findsWidgets);
        passed(
          'selection_shipping_invalid_coupon_price_and_fingerprint_match_backend',
        );
        debugPrint('POST_P1 CHECKPOINT checkout_ready');
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 8)),
        );
        final place = find.widgetWithText(ElevatedButton, 'Đặt hàng →');
        expect(tester.widget<ElevatedButton>(place).onPressed, isNotNull);
        await tester.ensureVisible(place);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(place);
        await tester.tap(place);
        await tester.pump(const Duration(milliseconds: 500));
        await waitFor(
          () => find.byType(OrderConfirmedScreen).evaluate().isNotEmpty,
          'Order confirmation',
          seconds: 65,
        );
        expect(
          find.text('Không thể đặt hàng. Vui lòng thử lại.'),
          findsNothing,
        );
        final confirmed = tester.widget<OrderConfirmedScreen>(
          find.byType(OrderConfirmedScreen),
        );
        orderId = confirmed.orderId;
        expect(confirmed.totalAmount, CurrencyFormatter.vnd(quote.total));
        final order =
            await tester.runAsync(() => api.get('/orders/$orderId')) as Map;
        expect(order['items'], hasLength(1));
        expect(order['items'][0]['productId'], purchasedId);
        expect(order['items'][0]['quantity'], 1);
        expect(order['items'][0]['selectedSize'], product.availableSizes.first);
        expect(order['items'][0]['selectedColor'], product.colorNames.first);
        for (final key in ['subtotal', 'shippingFee', 'discount', 'total']) {
          expect(order[key], serverQuote[key]);
        }
        expect(order['paymentType'], 'CASH_ON_DELIVERY');
        expect(order['shippingType'], 'EXPRESS');
        expect(order['status'], 'CONFIRMED');
        final afterOrders =
            await tester.runAsync(() => api.get('/orders')) as List;
        expect(
          afterOrders.where((o) => !originalOrderIds.contains(o['id'])),
          hasLength(1),
          reason: 'Rapid double tap creates only one order',
        );
        final remoteCheckout =
            container.read(checkoutRepositoryProvider)
                as RemoteCheckoutRepository;
        expect(remoteCheckout.pendingStore.read(api.userId!), isNull);
        final remaining = await tester.runAsync(() => api.get('/cart'));
        expect(shape(remaining), untouched);
        await tester.runAsync(cartVm.refreshFromServer);
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          container
              .read(cartViewModelProvider)
              .items
              .any((i) => i.product.id == purchasedId),
          isFalse,
        );
        expect(
          container
              .read(cartViewModelProvider)
              .items
              .any((i) => i.product.id == retainedId),
          isTrue,
        );
        final held =
            await tester.runAsync(() => api.get(availabilityPath, auth: false))
                as Map;
        expect(held['available'], (beforeAvailability['available'] as num) - 1);
        final receipt =
            await tester.runAsync(() => api.get('/orders/$orderId/payment'))
                as Map;
        expect(receipt['status'], 'NOT_COLLECTED');
        passed(
          'native_double_tap_single_order_exact_totals_selected_cleanup_and_stock_hold',
        );
        debugPrint('POST_P1 CHECKPOINT confirmed order=$orderId');
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 8)),
        );
        final orders =
            container.read(orderRepositoryProvider) as RemoteOrderRepository;
        final entity = await tester.runAsync(() => orders.getRemote(orderId!));
        await open(OrderDetailScreen(order: entity!));
        await waitFor(
          () => find.byKey(const ValueKey('cod-status')).evaluate().isNotEmpty,
          'COD activity loaded',
        );
        final activity =
            await tester.runAsync(() => api.get('/orders/$orderId/events'))
                as List;
        expect(activity.any((e) => e['toStatus'] == 'CONFIRMED'), isTrue);
        await tap(find.text('Huỷ đơn hàng'));
        await tap(find.text('Xác nhận huỷ'));
        await waitFor(
          () =>
              container
                  .read(orderViewModelProvider)
                  .findById(orderId!)
                  ?.status
                  .name ==
              'cancelled',
          'Frontend cancellation',
        );
        final cancelled =
            await tester.runAsync(() => api.get('/orders/$orderId')) as Map;
        expect(cancelled['status'], 'CANCELLED');
        final voidReceipt =
            await tester.runAsync(() => api.get('/orders/$orderId/payment'))
                as Map;
        expect(voidReceipt['status'], 'VOID');
        final cancelEvents =
            await tester.runAsync(() => api.get('/orders/$orderId/events'))
                as List;
        expect(
          cancelEvents.where((e) => e['toStatus'] == 'CANCELLED'),
          hasLength(1),
        );
        final restored = await tester.runAsync(() async {
          for (var i = 0; i < 40; i++) {
            final a = await api.get(availabilityPath, auth: false) as Map;
            if (a['available'] == beforeAvailability['available']) return a;
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
          return null;
        });
        expect(restored, isNotNull);
        expect(shape(await tester.runAsync(() => api.get('/cart'))), untouched);
        passed(
          'native_cancel_backend_events_cod_void_stock_restored_cart_preserved',
        );
        debugPrint(
          'POST_P1 RESULT ${jsonEncode({'orderId': orderId, 'total': quote.total, 'status': 'CANCELLED', 'payment': 'VOID', 'checkpoints': checkpoints})}',
        );
      } finally {
        // Cleanup is restricted to new QA orders and new cart lines from this run.
        final currentOrders =
            await tester.runAsync(() => api.get('/orders')) as List;
        for (final o in currentOrders.where(
          (o) => !originalOrderIds.contains(o['id']),
        )) {
          expect(o['items'], hasLength(1));
          expect(o['items'][0]['productId'], purchasedId);
          if (['PENDING', 'CONFIRMED'].contains(o['status'])) {
            await tester.runAsync(() => api.patch('/orders/${o['id']}/cancel'));
          }
        }
        final currentCart =
            await tester.runAsync(() => api.get('/cart')) as Map;
        for (final line in (currentCart['items'] as List).where(
          (i) => [purchasedId, retainedId].contains(i['product']['id']),
        )) {
          expect(
            (originalCart['items'] as List).any((i) => i['id'] == line['id']),
            isFalse,
          );
          await tester.runAsync(() => api.delete('/cart/items/${line['id']}'));
        }
        expect(
          shape(await tester.runAsync(() => api.get('/cart'))),
          shape(originalCart),
        );
        debugPrint('POST_P1 CLEANUP original_cart_preserved');
      }
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 9)),
  );
}
