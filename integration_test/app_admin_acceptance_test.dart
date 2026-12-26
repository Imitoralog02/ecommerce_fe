// Android native tests: use tools/run-android-integration.ps1 -Target <this file>.
// Never use plain flutter test integration_test on an emulator with user app data.
import 'dart:convert';

import 'package:ecommerce_fe/main.dart' as app;
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/home/di/home_providers.dart';
import 'package:ecommerce_fe/features/cart/presentation/viewmodels/cart_viewmodel.dart';
import 'package:ecommerce_fe/features/cart/presentation/views/cart_screen.dart';
import 'package:ecommerce_fe/features/product_detail/presentation/views/product_detail_screen.dart';
import 'package:ecommerce_fe/features/orders/di/order_providers.dart';
import 'package:ecommerce_fe/features/orders/presentation/views/order_detail_screen.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/order_confirmed_screen.dart';
import 'package:ecommerce_fe/features/support/presentation/views/support_tickets_screen.dart';
import 'package:ecommerce_fe/features/notifications/presentation/views/notifications_screen.dart';
import 'package:ecommerce_fe/features/reviews/presentation/views/product_reviews_screen.dart';
import 'package:ecommerce_fe/features/reviews/presentation/views/write_review_screen.dart';
import 'package:ecommerce_fe/features/returns/presentation/views/return_history_screen.dart';
import 'package:ecommerce_fe/features/returns/presentation/views/remote_return_request_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:uuid/uuid.dart';

const _run = String.fromEnvironment('E2E_RUN_ID');
const _base = String.fromEnvironment('API_BASE_URL');
const _buyerEmail = String.fromEnvironment('E2E_BUYER_EMAIL');
const _buyerPassword = String.fromEnvironment('E2E_BUYER_PASSWORD');
const _ownerEmail = String.fromEnvironment('E2E_OWNER_EMAIL');
const _ownerPassword = String.fromEnvironment('E2E_OWNER_PASSWORD');
const _product = String.fromEnvironment('E2E_PRODUCT_ID');
const _otherProduct = String.fromEnvironment('E2E_OTHER_PRODUCT_ID');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'isolated Android checkout ↔ admin COD, support and inbox',
    (tester) async {
      // Never run business writes against the ordinary development environment.
      expect(RegExp(r'^[a-f0-9]{12}$').hasMatch(_run), isTrue);
      expect(Uri.parse(_base).port, 8280);
      expect(_buyerEmail, contains(_run));
      final client = http.Client();
      addTearDown(client.close);
      String? ownerToken;
      Future<dynamic> admin(
        String method,
        String path, [
        Map<String, Object?>? body,
        String? key,
      ]) async {
        final request = http.Request(method, Uri.parse('$_base$path'));
        request.headers.addAll({
          'Content-Type': 'application/json',
          if (ownerToken != null) 'Authorization': 'Bearer $ownerToken',
          'Idempotency-Key': ?key,
        });
        if (body != null) request.body = jsonEncode(body);
        final response = await http.Response.fromStream(
          await client.send(request),
        ).timeout(const Duration(seconds: 25));
        if (response.statusCode >= 400) {
          throw StateError('$method $path: ${response.statusCode}');
        }
        return response.body.isEmpty ? null : jsonDecode(response.body);
      }

      Future<void> until(Finder finder, {int seconds = 35}) async {
        final deadline = DateTime.now().add(Duration(seconds: seconds));
        while (!finder.evaluate().isNotEmpty &&
            DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(finder, findsWidgets);
      }

      Finder field(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            (widget.decoration?.hintText == label ||
                widget.decoration?.labelText == label),
      );
      Future<void> tap(Finder finder) async {
        await until(finder);
        final buttons = find.ancestor(
          of: finder.first,
          matching: find.byWidgetPredicate(
            (widget) => widget is ButtonStyleButton,
          ),
        );
        if (buttons.evaluate().isNotEmpty) {
          final deadline = DateTime.now().add(const Duration(seconds: 30));
          while (tester.widget<ButtonStyleButton>(buttons.first).onPressed ==
                  null &&
              DateTime.now().isBefore(deadline)) {
            await tester.pump(const Duration(milliseconds: 250));
          }
          expect(
            tester.widget<ButtonStyleButton>(buttons.first).onPressed,
            isNotNull,
            reason: 'The requested action must be enabled before tapping.',
          );
        }
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.ensureVisible(finder.first);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(finder.first);
        await tester.pump(const Duration(milliseconds: 500));
      }

      Future<void> open(Widget screen) async {
        AppRouter.navigatorKey.currentState!.push(
          AppRouter.page(builder: (_) => screen),
        );
        await tester.pump(const Duration(milliseconds: 600));
      }

      await app.main();
      await tester.pump(const Duration(seconds: 3));
      if (find.text('Bỏ qua').evaluate().isNotEmpty) {
        await tap(find.text('Bỏ qua'));
      }
      AppRouter.navigatorKey.currentState!.pushNamed(AppRoutes.auth);
      await until(field('Nhập địa chỉ email của bạn'));
      await tester.enterText(field('Nhập địa chỉ email của bạn'), _buyerEmail);
      await tester.enterText(field('Nhập mật khẩu'), _buyerPassword);
      await tap(find.text('Đăng nhập  →'));
      await tester.pump(const Duration(seconds: 2));
      final container = ProviderScope.containerOf(
        AppRouter.navigatorKey.currentContext!,
        listen: false,
      );
      final products =
          container.read(productRepositoryProvider) as RemoteProductRepository;
      final api = products.api;
      final authDeadline = DateTime.now().add(const Duration(seconds: 30));
      while (!api.isAuthenticated && DateTime.now().isBefore(authDeadline)) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(api.isAuthenticated, isTrue);
      await tester.pump();

      // Both additions use the real product screen and the app's normal cart API.
      for (final id in [_product, _otherProduct]) {
        final product = await tester.runAsync(
          () => products.getProductById(id),
        );
        expect(product, isNotNull);
        await open(ProductDetailScreen(product: product!));
        await tap(find.text('THÊM VÀO GIỎ'));
        await tester.pump(const Duration(seconds: 2));
        AppRouter.navigatorKey.currentState!.pop();
        await tester.pump(const Duration(milliseconds: 500));
      }
      final gallery = await tester.runAsync(
        () => api.get('/products/$_product/images', auth: false),
      );
      expect((gallery as List).toSet().length, 3);
      await open(const CartScreen());
      await tester.runAsync(
        () =>
            container.read(cartViewModelProvider.notifier).refreshFromServer(),
      );
      await tester.pump(const Duration(seconds: 1));
      final cart = container.read(cartViewModelProvider);
      expect(cart.items.length, 2);
      final notPurchased = cart.items.singleWhere(
        (line) => line.product.id == _otherProduct,
      );
      await tap(
        find.byKey(ValueKey('cart-select-${notPurchased.selectionKey}')),
      );
      expect(container.read(cartViewModelProvider).selectedItemCount, 1);
      await tap(find.byKey(const ValueKey('cart-checkout')));
      await until(find.text('Đặt hàng →'));
      final deadline = DateTime.now().add(const Duration(seconds: 30));
      final place = find.widgetWithText(ElevatedButton, 'Đặt hàng →');
      while (tester.widget<ElevatedButton>(place).onPressed == null &&
          DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(tester.widget<ElevatedButton>(place).onPressed, isNotNull);
      await tap(place);
      await until(find.byType(OrderConfirmedScreen), seconds: 50);
      final confirmed = tester.widget<OrderConfirmedScreen>(
        find.byType(OrderConfirmedScreen),
      );
      final orderId = confirmed.orderId;
      final remaining = await tester.runAsync(() => api.get('/cart'));
      expect((remaining as Map)['items'], hasLength(1));
      expect(remaining['items'][0]['product']['id'], _otherProduct);

      final owner = await tester.runAsync(
        () => admin('POST', '/auth/login', {
          'email': _ownerEmail,
          'password': _ownerPassword,
        }),
      );
      ownerToken = (owner as Map)['accessToken'] as String;
      Map? serverOrder;
      for (var i = 0; i < 60; i++) {
        final response = await tester.runAsync(
          () => admin('GET', '/admin/orders/$orderId'),
        );
        serverOrder = (response as Map)['order'] as Map;
        if (serverOrder['status'] == 'CONFIRMED') break;
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(serverOrder!['status'], 'CONFIRMED');
      expect(serverOrder['items'], hasLength(1));
      for (final status in ['PROCESSING', 'SHIPPED', 'DELIVERED']) {
        await tester.runAsync(
          () => admin('PATCH', '/orders/$orderId/fulfillment', {
            'status': status,
            'trackingNumber': 'E2E-$_run',
            'estimatedDelivery': null,
            if (status == 'DELIVERED')
              'codCollection': {
                'amount': serverOrder!['total'],
                'reference': 'COD-E2E-$_run',
              },
          }),
        );
      }
      final orders =
          container.read(orderRepositoryProvider) as RemoteOrderRepository;
      final delivered = await tester.runAsync(() => orders.getRemote(orderId));
      await open(OrderDetailScreen(order: delivered!));
      await until(find.text('Đã thu COD'));
      await tester.ensureVisible(find.byKey(const ValueKey('cod-status')));
      await tester.pump(const Duration(milliseconds: 400));
      final events = await tester.runAsync(
        () => api.get('/orders/$orderId/events'),
      );
      expect(
        (events as List).where((event) => event['toStatus'] == 'DELIVERED'),
        hasLength(1),
      );
      expect(
        events.where((event) => event['actorType'] == 'ADMIN').length,
        greaterThanOrEqualTo(3),
      );

      await tap(find.text('Đánh giá'));
      await until(find.byType(WriteReviewScreen));
      final reviewText = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            (widget.decoration?.hintText?.startsWith('Chất vải có mềm mại') ??
                false),
      );
      await tester.ensureVisible(reviewText);
      final comment = 'Đánh giá E2E $orderId: chất liệu và đường may tốt.';
      await tester.enterText(reviewText, comment);
      await tap(find.text('GỬI ĐÁNH GIÁ'));
      await until(find.text('Đã gửi đánh giá'));
      await tap(find.text('Hoàn tất'));
      final reviews = await tester.runAsync(
        () => api.get('/products/$_product/reviews', auth: true),
      );
      final review =
          ((reviews as Map)['content'] as List).singleWhere(
                (row) => row['comment'] == comment,
              )
              as Map;
      await tester.runAsync(
        () => admin('PUT', '/admin/reviews/${review['id']}/reply', {
          'body': 'NÉORA cảm ơn đánh giá trên Android.',
        }),
      );
      await open(ProductReviewsScreen(product: delivered.items.first.product));
      await until(find.text('NÉORA cảm ơn đánh giá trên Android.'));
      await tester.ensureVisible(
        find.text('NÉORA cảm ơn đánh giá trên Android.'),
      );

      await open(OrderDetailScreen(order: delivered));
      await tap(find.text('Đổi / Trả'));
      await tap(find.text('Tạo yêu cầu đổi / trả'));
      await until(find.text('1. Chọn sản phẩm và số lượng'));
      final returnScroll = find
          .descendant(
            of: find.byType(RemoteReturnRequestScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Trả hàng và hoàn tiền'),
        250,
        scrollable: returnScroll,
      );
      await tap(find.text('Trả hàng và hoàn tiền'));
      await tester.scrollUntilVisible(
        field('Ghi chú thêm'),
        250,
        scrollable: returnScroll,
      );
      await tester.enterText(
        field('Ghi chú thêm'),
        'Kiểm thử sau mua trên Android.',
      );
      await tap(find.text('Gửi yêu cầu đổi / trả'));
      await until(find.text('Đã tiếp nhận yêu cầu'));
      await tap(find.text('Đã hiểu'));
      final cases = await tester.runAsync(
        () => api.get('/returns', query: {'orderId': orderId}),
      );
      final returnId =
          ((cases as Map)['content'] as List).single['id'] as String;
      for (final status in [
        'APPROVED',
        'RETURN_IN_TRANSIT',
        'RECEIVED',
        'REFUND_RECORDED',
      ]) {
        await tester.runAsync(
          () => admin('PATCH', '/admin/returns/$returnId/status', {
            'status': status,
            'note': 'Nghiệp vụ kiểm thử Android',
            if (status == 'REFUND_RECORDED') 'reference': 'REFUND-$orderId',
            if (status == 'REFUND_RECORDED') 'amount': 100000,
          }),
        );
      }
      await open(ReturnDetailScreen(id: returnId));
      await until(find.text('Đã ghi nhận hoàn tiền'));

      await open(const SupportTicketsScreen());
      await tap(find.text('Tạo yêu cầu hỗ trợ'));
      await until(field('Tiêu đề'));
      final ticketSubject = 'Hỗ trợ E2E $orderId';
      await tester.enterText(field('Tiêu đề'), ticketSubject);
      await tester.enterText(
        field('Nội dung cần hỗ trợ'),
        'Tôi cần kiểm tra thông tin đơn hàng thử nghiệm.',
      );
      await tap(find.text('Gửi yêu cầu hỗ trợ'));
      await until(find.text(ticketSubject));
      final tickets = await tester.runAsync(() => api.get('/support/tickets'));
      final ticket =
          ((tickets as Map)['content'] as List).singleWhere(
                (row) => row['subject'] == ticketSubject,
              )
              as Map;
      await tester.runAsync(
        () => admin('POST', '/admin/tickets/${ticket['id']}/messages', {
          'body': 'NÉORA đã kiểm tra yêu cầu E2E.',
        }, const Uuid().v4()),
      );
      await tap(find.text(ticketSubject));
      await until(find.text('NÉORA đã kiểm tra yêu cầu E2E.'));

      final announcementTitle = 'Thông báo E2E $orderId';
      final campaign = await tester.runAsync(
        () => admin('POST', '/admin/campaigns', {
          'title': announcementTitle,
          'message': 'Nội dung từ trang quản trị đến app.',
          'allCustomers': false,
          'customerIds': [api.userId],
        }, const Uuid().v4()),
      );
      await tester.runAsync(
        () => admin(
          'POST',
          '/admin/campaigns/${(campaign as Map)['id']}/send',
          {},
        ),
      );
      await open(const NotificationsScreen());
      await tap(find.text(announcementTitle));
      await until(find.text('Nội dung từ trang quản trị đến app.'));
      final notifications = await tester.runAsync(
        () => api.get('/notifications'),
      );
      expect(
        (notifications as List).singleWhere(
          (row) => row['title'] == announcementTitle,
        )['read'],
        isTrue,
      );
      expect(tester.takeException(), isNull);
      binding.reportData = {
        'run': _run,
        'orderId': orderId,
        'ticketId': ticket['id'],
        'passed': [
          'native-login',
          'gallery',
          'selected-cart-checkout',
          'reservation',
          'admin-fulfillment',
          'cod-receipt',
          'review-reply',
          'native-return-refund',
          'support-reply',
          'inbox-read',
        ],
      };
    },
    skip: _run.isEmpty,
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
