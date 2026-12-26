// Use tools/run-android-integration.ps1 only; never run flutter test directly.
import 'package:ecommerce_fe/main.dart' as app;
import 'package:ecommerce_fe/core/config/app_environment.dart';
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:ecommerce_fe/features/home/presentation/viewmodels/home_viewmodel.dart';
import 'package:ecommerce_fe/features/product_detail/presentation/views/product_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'dev backend guest catalog, QA login, secure restore and registration',
    (tester) async {
      const run = String.fromEnvironment('E2E_RUN_ID');
      const buyerEmail = String.fromEnvironment('E2E_BUYER_EMAIL');
      const buyerPassword = String.fromEnvironment('E2E_BUYER_PASSWORD');
      const buyerId = String.fromEnvironment('E2E_BUYER_ID');
      const registerEmail = String.fromEnvironment('E2E_REGISTER_EMAIL');
      const registerPassword = String.fromEnvironment('E2E_REGISTER_PASSWORD');
      expect(const bool.fromEnvironment('E2E_MAIN_ACCEPTANCE'), isTrue);
      expect(run, startsWith('dev-rollout-'));
      expect(buyerEmail, contains('d620443f367f'));
      expect(registerEmail, startsWith('qa.devrollout.'));
      expect(registerEmail, endsWith('@example.test'));
      expect(AppConfiguration.current.environment, AppEnvironment.dev);
      expect(
        AppConfiguration.current.apiBaseUrl,
        'http://10.0.2.2:8080/api/v1',
      );
      final checks = <String>[];
      void passed(String value) {
        checks.add(value);
        debugPrint('DEV_ROLLOUT PASS $value');
      }

      Future<void> waitFor(bool Function() condition, String label) async {
        final until = DateTime.now().add(const Duration(seconds: 45));
        while (!condition() && DateTime.now().isBefore(until)) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(condition(), isTrue, reason: label);
      }

      Future<void> tap(Finder finder) async {
        await waitFor(() => finder.evaluate().isNotEmpty, 'Control exists');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.ensureVisible(finder.first);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(finder.first);
        await tester.pump(const Duration(milliseconds: 600));
      }

      Finder field(String hint) => find.byWidgetPredicate(
        (widget) => widget is TextField && widget.decoration?.hintText == hint,
      );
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
      ApiClient? restored;
      try {
        expect(
          api.isAuthenticated,
          isFalse,
          reason: 'Fresh disposable QA package',
        );
        await waitFor(
          () => container.read(homeViewModelProvider).allProducts.isNotEmpty,
          'Public Home real products',
        );
        expect(
          container.read(homeViewModelProvider).usingSampleCatalog,
          isFalse,
        );
        expect(container.read(homeViewModelProvider).errorMessage, isNull);
        passed('guest_home_real_catalog_without_login');
        final first = container.read(homeViewModelProvider).allProducts.first;
        final detail = await tester.runAsync(
          () => products.getProductById(first.id),
        );
        expect(detail, isNotNull);
        AppRouter.navigatorKey.currentState!.push(
          AppRouter.page(builder: (_) => ProductDetailScreen(product: detail!)),
        );
        await tester.pump(const Duration(seconds: 1));
        await waitFor(
          () => find.text(detail!.title).evaluate().isNotEmpty,
          'Product detail transition completed',
        );
        expect(find.text(detail!.title), findsWidgets);
        expect(api.isAuthenticated, isFalse);
        passed('guest_product_detail_matches_backend');
        await tap(find.text('THÊM VÀO GIỎ'));
        await waitFor(
          () => find.byKey(const ValueKey('login_form')).evaluate().isNotEmpty,
          'Guest purchase requires login',
        );
        passed('guest_purchase_redirects_to_login');
        await tester.enterText(field('Nhập địa chỉ email của bạn'), buyerEmail);
        await tester.enterText(field('Nhập mật khẩu'), buyerPassword);
        await tap(find.text('Đăng nhập  →'));
        await waitFor(() => api.isAuthenticated, 'Existing QA login');
        final buyer = await tester.runAsync(() => api.get('/me')) as Map;
        expect(buyer['id'], buyerId);
        expect(buyer['role'], 'CUSTOMER');
        passed('existing_qa_login_profile_matches_backend');
        restored = ApiClient();
        await tester.runAsync(restored.restoreSession);
        expect(restored.isAuthenticated, isTrue);
        final restoredBuyer =
            await tester.runAsync(() => restored!.get('/me')) as Map;
        expect(restoredBuyer['id'], buyerId);
        passed('qa_secure_storage_refresh_restores_same_account');
        await tester.runAsync(restored.logout);
        restored = null;
        await tester.runAsync(api.clearSession);
        container.invalidate(authViewModelProvider);
        await tester.pump(const Duration(seconds: 1));
        AppRouter.navigatorKey.currentState!.pushNamed(AppRoutes.auth);
        await tester.pump(const Duration(seconds: 1));
        await tap(
          find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText().contains('Chưa có tài khoản?'),
          ),
        );
        await waitFor(
          () =>
              find.byKey(const ValueKey('register_form')).evaluate().isNotEmpty,
          'Registration form',
        );
        await tester.enterText(
          field('NÉORA nên gọi bạn là gì?'),
          'QA Dev Rollout',
        );
        await tester.enterText(
          field('Nhập địa chỉ email của bạn'),
          registerEmail,
        );
        await tester.enterText(field('Tạo mật khẩu của bạn'), registerPassword);
        await tester.enterText(
          field('Xác nhận mật khẩu của bạn'),
          registerPassword,
        );
        if (!container.read(authViewModelProvider).agreeToTerms) {
          await tap(find.byType(Checkbox));
        }
        expect(container.read(authViewModelProvider).agreeToTerms, isTrue);
        expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
        await tap(find.text('Tạo tài khoản  →'));
        await waitFor(
          () =>
              container.read(authViewModelProvider).successCode ==
              AuthSuccessCode.registrationComplete,
          'Registration success',
        );
        expect(container.read(authViewModelProvider).errorCode, isNull);
        expect(api.isAuthenticated, isFalse);
        expect(
          find.text('Tài khoản đã được tạo. Vui lòng đăng nhập.'),
          findsOneWidget,
        );
        passed('registration_success_message_and_login_form');
        await tester.enterText(
          field('Nhập địa chỉ email của bạn'),
          registerEmail,
        );
        await tester.enterText(field('Nhập mật khẩu'), registerPassword);
        await tap(find.text('Đăng nhập  →'));
        await waitFor(() => api.isAuthenticated, 'New account signs in');
        final registered = await tester.runAsync(() => api.get('/me')) as Map;
        expect(registered['email'], registerEmail);
        expect(registered['role'], 'CUSTOMER');
        passed('new_qa_login_profile_matches_registration');
        final again = await tester.runAsync(
          () => products.getProductById(detail.id),
        );
        expect(again?.id, detail.id);
        expect(again?.title, detail.title);
        passed('authenticated_product_read_matches_guest_catalog');
      } finally {
        if (restored != null) await tester.runAsync(restored.logout);
        if (api.isAuthenticated) await tester.runAsync(api.logout);
        binding.reportData = {
          'checks': checks,
          'qaOnly': true,
          'ordersCreated': 0,
        };
      }
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
