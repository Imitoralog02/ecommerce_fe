// Run only through the guarded checkout QA harness with its isolated stack.
import 'dart:convert';
import 'package:ecommerce_fe/main.dart' as app;
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/auth/presentation/views/auth_screen.dart';
import 'package:ecommerce_fe/features/cart/presentation/viewmodels/cart_viewmodel.dart';
import 'package:ecommerce_fe/features/cart/presentation/views/cart_screen.dart';
import 'package:ecommerce_fe/features/checkout/presentation/viewmodels/checkout_viewmodel.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/checkout_screen.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/order_confirmed_screen.dart';
import 'package:ecommerce_fe/features/orders/presentation/views/order_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const _key = String.fromEnvironment('E2E_CONTROL_KEY');
const _email = String.fromEnvironment('E2E_BUYER_EMAIL');
const _password = String.fromEnvironment('E2E_BUYER_PASSWORD');
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'checkout transport, idempotency, expired session and process restart',
    (tester) async {
      expect(const bool.fromEnvironment('E2E_CHECKOUT_RESILIENCE'), isTrue);
      expect(
        Uri.parse(const String.fromEnvironment('API_BASE_URL')).port,
        18180,
      );
      expect(_email, startsWith('checkout.qa.'));
      expect(_email, endsWith('@example.test'));
      expect(_key.length, 48);
      Future<void> wait(
        bool Function() ready,
        String label, {
        int seconds = 45,
      }) async {
        final end = DateTime.now().add(Duration(seconds: seconds));
        while (!ready() && DateTime.now().isBefore(end)) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(ready(), isTrue, reason: label);
      }

      Future<void> tap(Finder finder) async {
        await wait(() => finder.evaluate().isNotEmpty, 'Control visible');
        FocusManager.instance.primaryFocus?.unfocus();
        await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.ensureVisible(finder.first);
        await tester.pump(const Duration(milliseconds: 200));
        await wait(
          () => finder.hitTestable().evaluate().isNotEmpty,
          'Control must receive native pointer events',
        );
        await tester.tap(finder.first);
        await tester.pump(const Duration(milliseconds: 500));
      }

      Future<Map<String, dynamic>> control([
        Map<String, Object?> command = const {},
      ]) async {
        final result = await tester.runAsync(
          () => http.post(
            Uri.parse('http://10.0.2.2:18180/__qa/control'),
            headers: {'x-qa-key': _key, 'content-type': 'application/json'},
            body: jsonEncode(command),
          ),
        );
        expect(result!.statusCode, 200);
        return jsonDecode(result.body) as Map<String, dynamic>;
      }

      Future<void> open(Widget screen) async {
        AppRouter.navigatorKey.currentState!.push(
          AppRouter.page(builder: (_) => screen),
        );
        await tester.pump(const Duration(milliseconds: 700));
      }

      Finder field(String hint) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            (widget.decoration?.hintText == hint ||
                widget.decoration?.labelText == hint),
      );
      void pass(String name) => debugPrint('CHECKOUT_QA PASS $name');
      await app.main();
      await tester.pump(const Duration(seconds: 3));
      await wait(
        () => AppRouter.navigatorKey.currentContext != null,
        'App navigation ready',
      );
      if (find.text('Bỏ qua').evaluate().isNotEmpty) {
        await tap(find.text('Bỏ qua'));
      }
      final container = ProviderScope.containerOf(
        AppRouter.navigatorKey.currentContext!,
        listen: false,
      );
      final repo =
          container.read(checkoutRepositoryProvider)
              as RemoteCheckoutRepository;
      final api = repo.api;
      final prefs = await SharedPreferences.getInstance();
      final restarting = prefs.getInt('checkout_resilience_phase') == 1;
      Future<void> login() async {
        if (find.byType(AuthScreen).evaluate().isEmpty) {
          AppRouter.navigatorKey.currentState!.pushNamed('/auth');
          await tester.pump(const Duration(milliseconds: 600));
        }
        await tap(field('Nhập địa chỉ email của bạn'));
        await tester.enterText(field('Nhập địa chỉ email của bạn'), _email);
        await tester.enterText(field('Nhập mật khẩu'), _password);
        await tap(find.text('Đăng nhập  →'));
        await wait(() => api.isAuthenticated, 'QA login');
        await tester.pump(const Duration(seconds: 2));
      }

      Future<void> resetRoutes() async {
        AppRouter.navigatorKey.currentState!.popUntil((route) => route.isFirst);
        await tester.pump(const Duration(milliseconds: 500));
      }

      Future<void> prepare() async {
        await resetRoutes();
        await tester.runAsync(() => api.delete('/cart'));
        await tester.runAsync(
          () => api.post('/cart/items', {
            'productId': 'prod_dress_wrap',
            'selectedSize': 'S',
            'selectedColor': 'Kem Be',
            'quantity': 1,
          }),
        );
        await tester.runAsync(
          container.read(cartViewModelProvider.notifier).refreshFromServer,
        );
        container.read(cartViewModelProvider.notifier).selectAll(true);
        await open(const CheckoutScreen());
        await wait(
          () =>
              container
                      .read(checkoutViewModelProvider)
                      .serverQuote
                      ?.fingerprint
                      ?.isNotEmpty ==
                  true &&
              !container.read(checkoutViewModelProvider).isQuoting,
          'Confirmed server quote',
        );
      }

      Future<void> submit() async {
        final button = find.widgetWithText(ElevatedButton, 'Đặt hàng →');
        expect(
          tester.widget<ElevatedButton>(button).onPressed,
          isNotNull,
          reason: 'Checkout action must be enabled before simulating the fault',
        );
        await tap(find.widgetWithText(ElevatedButton, 'Đặt hàng →'));
        await wait(
          () => !container.read(checkoutViewModelProvider).isProcessing,
          'Submission finished',
        );
        await tester.pump(const Duration(milliseconds: 600));
      }

      Future<void> cancel(String id) async {
        await tester.runAsync(() => api.patch('/orders/$id/cancel'));
        final end = DateTime.now().add(const Duration(seconds: 30));
        Map<String, dynamic> order = {};
        while (DateTime.now().isBefore(end)) {
          order =
              (await tester.runAsync(() => api.get('/orders/$id')))
                  as Map<String, dynamic>;
          if (order['inventoryState'] == 'RELEASED') break;
          await tester.pump(const Duration(milliseconds: 400));
        }
        expect(order['status'], 'CANCELLED');
        expect(order['inventoryState'], 'RELEASED');
        final stock =
            (await tester.runAsync(
                  () => api.get(
                    '/products/prod_dress_wrap/availability',
                    query: {'size': 'S', 'color': 'Kem Be'},
                    auth: false,
                  ),
                ))
                as Map;
        expect(stock['available'], 20);
        await tester.pump(const Duration(milliseconds: 500));
      }

      if (restarting) {
        await wait(
          () => api.isAuthenticated,
          'QA secure session restored after process restart',
        );
        final saved = prefs.getString('checkout_resilience_order');
        expect(saved, isNotNull);
        expect(repo.hasPendingOrder, isTrue);
        await tester.runAsync(
          container.read(cartViewModelProvider.notifier).refreshFromServer,
        );
        expect(container.read(cartViewModelProvider).items, isEmpty);
        final before = await control();
        await open(const CartScreen());
        await tap(find.text('Kiểm tra đơn'));
        await wait(
          () => find.byType(OrderDetailScreen).evaluate().isNotEmpty,
          'Committed order recovered from empty cart',
        );
        expect(repo.hasPendingOrder, isFalse);
        final after = await control();
        expect(
          (after['stats'] as Map)['posts'],
          (before['stats'] as Map)['posts'],
        );
        expect(
          (after['orders'] as List).where((row) => row['id'] == saved).length,
          1,
        );
        await cancel(saved!);
        await prefs.setInt('checkout_resilience_phase', 2);
        pass(
          'actual_process_restart_restores_session_and_recovers_exact_order_without_resubmitting',
        );
        return;
      }
      expect(api.isAuthenticated, isFalse);
      await login();
      pass('isolated_qa_login');
      for (final mode in ['dropBefore', 'dropAfter', 'duplicate']) {
        await prepare();
        final before = await control();
        final count = (before['orders'] as List).length;
        await control({'action': 'arm', 'mode': mode});
        if (mode == 'duplicate') {
          final button = find.widgetWithText(ElevatedButton, 'Đặt hàng →');
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.tap(button);
          await tester.pump(const Duration(milliseconds: 500));
          await wait(
            () => !container.read(checkoutViewModelProvider).isProcessing,
            'Duplicate click finished',
          );
        } else {
          await submit();
          expect(
            container.read(checkoutViewModelProvider).errorMessage,
            isNotNull,
          );
          expect(api.isAuthenticated, isTrue);
          expect(repo.hasPendingOrder, isTrue);
          final failed = await control();
          expect(
            (failed['orders'] as List).length,
            mode == 'dropBefore' ? count : count + 1,
          );
          await submit();
        }
        await wait(
          () => find.byType(OrderConfirmedScreen).evaluate().isNotEmpty,
          'Order confirmation',
        );
        final done = await control();
        expect((done['orders'] as List).length, count + 1);
        expect(repo.hasPendingOrder, isFalse);
        if (mode == 'duplicate') {
          final replies =
              ((done['stats'] as Map)['duplicates'] as List).last as List;
          expect(replies.map((row) => row['id']).toSet().length, 1);
          expect(replies.every((row) => row['status'] == 201), isTrue);
        }
        final order = (done['orders'] as List).last as Map;
        await cancel(order['id'] as String);
        pass(
          '${mode}_creates_exactly_one_order_and_cancellation_restores_stock',
        );
      }
      await prepare();
      final beforeExpiry = await control();
      final cartBefore = await tester.runAsync(() => api.get('/cart'));
      await control({'action': 'expire'});
      await submit();
      await wait(
        () => find.byType(AuthScreen).evaluate().isNotEmpty,
        'Expired session opens login',
      );
      expect(api.isAuthenticated, isFalse);
      final afterExpiry = await control();
      expect(
        (afterExpiry['orders'] as List).length,
        (beforeExpiry['orders'] as List).length,
      );
      await login();
      final cartAfter = await tester.runAsync(() => api.get('/cart'));
      expect(jsonEncode(cartAfter), jsonEncode(cartBefore));
      pass(
        'real_server_session_expiry_requires_login_and_keeps_cart_without_creating_order',
      );
      await resetRoutes();
      await open(const CheckoutScreen());
      await wait(
        () =>
            container.read(checkoutViewModelProvider).serverQuote != null &&
            !container.read(checkoutViewModelProvider).isQuoting,
        'Post-login quote',
      );
      await submit();
      await wait(
        () => find.byType(OrderConfirmedScreen).evaluate().isNotEmpty,
        'Checkout after login',
      );
      final afterLogin = await control();
      expect(
        (afterLogin['orders'] as List).length,
        (beforeExpiry['orders'] as List).length + 1,
      );
      await cancel(
        ((afterLogin['orders'] as List).last as Map)['id'] as String,
      );
      pass('relogin_checkout_succeeds_once');
      await prepare();
      await control({'action': 'arm', 'mode': 'holdAfter'});
      final place = find.widgetWithText(ElevatedButton, 'Đặt hàng →');
      await tester.ensureVisible(place);
      await tester.tap(place);
      await tester.pump(const Duration(milliseconds: 500));
      Map<String, dynamic> held = {};
      final until = DateTime.now().add(const Duration(seconds: 30));
      while (DateTime.now().isBefore(until)) {
        held = await control();
        if ((held['stats'] as Map)['heldAfter'] == 1) break;
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect((held['stats'] as Map)['heldAfter'], 1);
      expect(repo.hasPendingOrder, isTrue);
      await prefs.setString(
        'checkout_resilience_order',
        ((held['orders'] as List).last as Map)['id'] as String,
      );
      await prefs.setInt('checkout_resilience_phase', 1);
      debugPrint('CHECKOUT_QA RESTART_READY');
      for (var second = 0; second < 120; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      fail('Host did not perform the required real QA process restart');
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
