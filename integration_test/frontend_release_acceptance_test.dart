// Only tools/run-android-integration.ps1 may run this on an Android emulator.
// Requires the classified QA fixture documented in docs/frontend-acceptance.md.
import 'package:ecommerce_fe/main.dart' as app;
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/widgets/floating_liquid_glass_dock.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:ecommerce_fe/features/chatbot/presentation/chatbot_viewmodel.dart';
import 'package:ecommerce_fe/features/home/presentation/viewmodels/home_viewmodel.dart';
import 'package:ecommerce_fe/features/wallet/data/repositories/shared_preferences_wallet_repository.dart';
import 'package:ecommerce_fe/features/wallet/presentation/viewmodels/wallet_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'post_p1_checkout_test.dart' as checkout;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final apiUri = Uri.tryParse(const String.fromEnvironment('API_BASE_URL'));
  if (!const bool.fromEnvironment('E2E_FRONTEND_ACCEPTANCE') ||
      const String.fromEnvironment('E2E_BUYER_EMAIL') !=
          'qa.d620443f367f.buyer@example.test' ||
      apiUri?.scheme != 'http' ||
      apiUri?.host != '10.0.2.2' ||
      apiUri?.port != 8080) {
    throw StateError('Use only the explicitly approved local QA fixture.');
  }
  // Real guest/auth/catalog/cart/quote/COD/cancellation, with scoped cleanup.
  checkout.main();
  testWidgets(
    'native navigation, demo rewards and chatbot session isolation',
    (tester) async {
      expect(const bool.fromEnvironment('E2E_FRONTEND_ACCEPTANCE'), isTrue);
      expect(
        const String.fromEnvironment('E2E_BUYER_EMAIL'),
        'qa.d620443f367f.buyer@example.test',
      );
      Future<void> waitFor(
        bool Function() condition,
        String label, {
        int seconds = 50,
      }) async {
        final deadline = DateTime.now().add(Duration(seconds: seconds));
        while (!condition() && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(condition(), isTrue, reason: label);
      }

      Future<void> tap(Finder target) async {
        await waitFor(() => target.evaluate().isNotEmpty, 'Visible control');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 150));
        await tester.ensureVisible(target.first);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(target.first);
        await tester.pump(const Duration(milliseconds: 500));
      }

      void passed(String name) => debugPrint('FRONTEND_ACCEPTANCE PASS $name');
      Finder key(String value) => find.byKey(ValueKey(value));
      Finder tab(String label) => find.descendant(
        of: find.byType(FloatingLiquidGlassDock),
        matching: find.text(label),
      );
      // A new runApp with the same Navigator key retains its route stack. Unmount
      // the previous test's tree to model a fresh bootstrap using persisted QA data.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 200));
      await app.main();
      await tester.pump(const Duration(seconds: 2));
      // Bootstrap can present the onboarding gate again in the native test VM;
      // complete it through the same public action as the initial checkout test.
      await waitFor(
        () =>
            find.text('Bỏ qua').evaluate().isNotEmpty ||
            find.byType(FloatingLiquidGlassDock).evaluate().isNotEmpty,
        'Startup gate resolved before choosing onboarding or home',
      );
      if (find.text('Bỏ qua').evaluate().isNotEmpty) {
        await tap(find.text('Bỏ qua'));
      }
      await waitFor(
        () => find.byType(FloatingLiquidGlassDock).evaluate().isNotEmpty,
        'Main navigation after bootstrap',
      );
      final container = ProviderScope.containerOf(
        AppRouter.navigatorKey.currentContext!,
        listen: false,
      );
      final api =
          (container.read(productRepositoryProvider) as RemoteProductRepository)
              .api;
      await waitFor(
        () => container.read(authViewModelProvider).isAuthenticated,
        'QA refresh restored from QA secure storage',
      );
      await waitFor(
        () => container.read(homeViewModelProvider).allProducts.isNotEmpty,
        'Catalog after QA app bootstrap',
      );
      expect(api.isAuthenticated, isTrue);
      passed('qa_secure_restore_and_public_catalog');

      try {
        // The Chatbot slot must not shift Notifications/Cart/Profile identities.
        await tap(tab('Chatbot'));
        expect(find.text('Trợ lý NÉORA'), findsOneWidget);
        final input = key('chatbot-input');
        await tester.enterText(
          input,
          'Bản nháp QA không chứa thông tin cá nhân',
        );
        await tap(tab('Khám phá'));
        await tap(tab('Chatbot'));
        expect(
          tester.widget<TextField>(input).controller!.text,
          'Bản nháp QA không chứa thông tin cá nhân',
        );
        passed('six_tab_navigation_keeps_chat_draft');
        await tester.enterText(input, 'NÉORA hỗ trợ thanh toán COD không?');
        await tester.pump(const Duration(milliseconds: 200));
        await tap(key('chatbot-send'));
        await waitFor(
          () => !container.read(chatbotViewModelProvider).isSending,
          'Chatbot response or explicit unavailable state',
          seconds: 65,
        );
        final chat = container.read(chatbotViewModelProvider);
        expect(chat.messages.where((m) => m.isUser), hasLength(1));
        if (chat.error == null) {
          expect(chat.error, isNull);
          expect(
            chat.messages.where((m) => !m.isUser && m.id != 0),
            hasLength(1),
          );
          passed('chatbot_live_reply');
        } else {
          expect(chat.error, isNotNull);
          expect(key('chatbot-error'), findsOneWidget);
          expect(chat.messages.where((m) => !m.isUser && m.id != 0), isEmpty);
          passed('chatbot_unavailable_is_explicit_without_fake_reply');
          await tap(find.text('Thử lại'));
          await waitFor(
            () => !container.read(chatbotViewModelProvider).isSending,
            'Chatbot retry completes',
            seconds: 65,
          );
          final retried = container.read(chatbotViewModelProvider);
          expect(retried.messages.where((m) => m.isUser), hasLength(1));
          if (retried.error == null) {
            expect(
              retried.messages.where((m) => !m.isUser && m.id != 0),
              hasLength(1),
            );
            passed('chatbot_live_reply_after_retry');
          } else {
            expect(key('chatbot-error'), findsOneWidget);
            expect(
              retried.messages.where((m) => !m.isUser && m.id != 0),
              isEmpty,
            );
          }
          passed('chatbot_retry_does_not_duplicate_user_message');
        }
        await tap(find.byTooltip('Hội thoại mới'));
        await tap(find.text('Bắt đầu mới'));
        expect(container.read(chatbotViewModelProvider).messages, hasLength(1));
        expect(tester.widget<TextField>(input).controller!.text, isEmpty);
        passed('new_conversation_clears_history_and_composer');

        await tap(tab('Tài khoản'));
        await tap(find.text('Ví NÉORA'));
        expect(container.read(walletViewModelProvider).cashBalance, 0);
        await tap(key('activate-neora-wallet'));
        await tap(key('confirm-wallet-activation'));
        expect(container.read(walletViewModelProvider).isActivated, isTrue);
        expect(container.read(walletViewModelProvider).cashBalance, 100000);
        expect(
          tester.widget<ElevatedButton>(key('activate-neora-wallet')).onPressed,
          isNull,
        );
        AppRouter.navigatorKey.currentState!.pop();
        await tester.pump(const Duration(milliseconds: 500));
        await tap(find.text('NÉORA Xu'));
        await tap(key('neora-daily-checkin'));
        expect(container.read(walletViewModelProvider).coinBalance, 100);
        expect(container.read(walletViewModelProvider).checkedInToday, isTrue);
        expect(
          tester.widget<ElevatedButton>(key('neora-daily-checkin')).onPressed,
          isNull,
        );
        final preferences = await tester.runAsync(
          SharedPreferences.getInstance,
        );
        final saved = SharedPreferencesWalletRepository(
          preferences!,
          ownerId: api.userId,
        ).load();
        expect(saved.isActivated, isTrue);
        expect(saved.cashBalance, 100000);
        expect(saved.coinBalance, 100);
        passed(
          'demo_activation_and_daily_claim_are_once_and_persist_per_owner',
        );
        AppRouter.navigatorKey.currentState!.pop();
        await tester.pump(const Duration(milliseconds: 500));
        await tap(find.text('Kho voucher'));
        // Exercise the actual remote voucher route; no redemption or checkout.
        await tester.pump(const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
        AppRouter.navigatorKey.currentState!.pop();
        await tester.pump(const Duration(milliseconds: 500));
        passed('voucher_navigation_in_api_mode');

        await tap(tab('Chatbot'));
        await tester.enterText(input, 'Bản nháp chỉ thuộc tài khoản QA');
        await tester.runAsync(api.logout);
        container.read(authViewModelProvider.notifier).logout();
        await tester.pump(const Duration(seconds: 1));
        expect(api.isAuthenticated, isFalse);
        expect(tester.widget<TextField>(input).controller!.text, isEmpty);
        expect(container.read(chatbotViewModelProvider).messages, hasLength(1));
        expect(container.read(walletViewModelProvider).cashBalance, 0);
        expect(container.read(walletViewModelProvider).coinBalance, 0);
        await tap(tab('Tài khoản'));
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is TextField &&
                widget.decoration?.hintText == 'Nhập địa chỉ email của bạn',
          ),
          findsOneWidget,
        );
        passed('qa_logout_clears_chat_draft_rewards_and_reenforces_login_gate');
        expect(tester.takeException(), isNull);
      } finally {
        // Revoke only the session created/restored by this disposable QA app.
        if (api.isAuthenticated) await tester.runAsync(api.logout);
      }
    },
    timeout: const Timeout(Duration(minutes: 7)),
  );
}
