// QA-only: install over the seeded legacy .e2e APK, then attach the driver.
import 'dart:convert';
import 'package:ecommerce_fe/main.dart' as app;
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/core/widgets/floating_liquid_glass_dock.dart';
import 'package:ecommerce_fe/data/local/demo_preferences_store.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:ecommerce_fe/features/checkout/di/checkout_providers.dart';
import 'package:ecommerce_fe/features/history/presentation/viewmodels/recently_viewed_viewmodel.dart';
import 'package:ecommerce_fe/features/payment_methods/di/payment_methods_providers.dart';
import 'package:ecommerce_fe/features/payment_methods/presentation/views/payment_methods_screen.dart';
import 'package:ecommerce_fe/features/search/di/search_providers.dart';
import 'package:ecommerce_fe/features/wallet/data/repositories/shared_preferences_wallet_repository.dart';
import 'package:ecommerce_fe/features/wallet/domain/services/wallet_day.dart';
import 'package:ecommerce_fe/features/wallet/presentation/viewmodels/wallet_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'upgrade preserves old owner wallets, true history and secure login',
    (tester) async {
      expect(const bool.fromEnvironment('E2E_LOCAL_UPGRADE'), isTrue);
      expect(
        Uri.parse(const String.fromEnvironment('API_BASE_URL')).port,
        18180,
      );
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getInt('qa_upgrade_seed_complete'), 1);
      final owner = preferences.getString('qa_upgrade_owner')!;
      final count = preferences.getInt('qa_upgrade_verify_count') ?? 0;
      expect(count, lessThan(2));
      final expectedWallets =
          jsonDecode(preferences.getString('qa_upgrade_expected_wallets')!)
              as Map<String, dynamic>;
      Future<void> wait(bool Function() ready, String label) async {
        final end = DateTime.now().add(const Duration(seconds: 45));
        while (!ready() && DateTime.now().isBefore(end)) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(ready(), isTrue, reason: label);
      }

      Future<void> tap(Finder finder) async {
        await wait(() => finder.evaluate().isNotEmpty, 'Control exists');
        FocusManager.instance.primaryFocus?.unfocus();
        await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.ensureVisible(finder.first);
        await tester.pump(const Duration(milliseconds: 250));
        await wait(
          () => finder.hitTestable().evaluate().isNotEmpty,
          'Control receives pointer',
        );
        await tester.tap(finder.first);
        await tester.pump(const Duration(milliseconds: 650));
      }

      void pass(String name) => debugPrint('LOCAL_UPGRADE PASS $name');
      await app.main();
      await tester.pump(const Duration(seconds: 3));
      await wait(
        () => find.byType(FloatingLiquidGlassDock).evaluate().isNotEmpty,
        'Main app after existing onboarding',
      );
      final container = ProviderScope.containerOf(
        AppRouter.navigatorKey.currentContext!,
        listen: false,
      );
      final remote =
          container.read(checkoutRepositoryProvider)
              as RemoteCheckoutRepository;
      await wait(
        () => container.read(authViewModelProvider).isAuthenticated,
        'Secure session survives APK replacement',
      );
      expect(remote.api.userId, owner);
      expect(remote.api.isAuthenticated, isTrue);
      pass('same_account_secure_session_restored_without_login');
      final wallet = container.read(walletViewModelProvider);
      expect(wallet.cashBalance, 125000);
      expect(wallet.coinBalance, 450);
      expect(wallet.isActivated, isTrue);
      expect(wallet.transactions.length, 2);
      expect(wallet.transactions.map((entry) => entry.id), [
        'qa-cash-activation',
        'qa-existing-coins',
      ]);
      expect(
        SharedPreferencesWalletRepository(
          preferences,
          ownerId: 'qa-other-owner',
        ).load().coinBalance,
        900,
      );
      expect(
        SharedPreferencesWalletRepository(
          preferences,
          ownerId: 'guest',
        ).load().coinBalance,
        3,
      );
      expect(
        SharedPreferencesWalletRepository(preferences).load().coinBalance,
        5555,
      );
      pass('wallet_cash_coins_transactions_and_other_owners_preserved');
      final suggestions = container
          .read(searchRepositoryProvider)
          .loadSuggestions();
      expect(suggestions.recentSearches, [
        'Áo linen người dùng',
        'Sneaker trắng',
      ]);
      expect(suggestions.trendingSearches, isEmpty);
      final methods = container
          .read(paymentMethodsRepositoryProvider)
          .getState();
      expect(methods.cards.map((card) => card.id), ['qa-entered-card']);
      expect(methods.cards.single.lastFour, '4242');
      expect(methods.momoLinked, isFalse);
      expect(methods.zalopayLinked, isFalse);
      expect(methods.deviceWalletEnabled, isFalse);
      pass(
        'only_known_search_suffix_and_sample_card_removed_real_entries_retained',
      );
      await tester.runAsync(
        container.read(recentlyViewedViewModelProvider.notifier).refresh,
      );
      await wait(
        () => !container.read(recentlyViewedViewModelProvider).isRefreshing,
        'History migration finishes including initial refresh',
      );
      expect(
        container.read(recentlyViewedViewModelProvider).errorMessage,
        isNull,
      );
      expect(
        container
            .read(recentlyViewedViewModelProvider)
            .items
            .map((product) => product.id),
        ['prod_dress_wrap', 'prod_knit_sweater'],
      );
      expect(remote.hasPendingOrder, isTrue);
      expect(
        preferences.getString('pending_cod_checkout_$owner'),
        jsonEncode({
          'key': 'qa-upgrade-pending',
          'fingerprint': 'legacy-unchanged',
        }),
      );
      pass('legacy_product_history_and_pending_checkout_retained');
      final untouched =
          jsonDecode(preferences.getString('qa_upgrade_untouched')!)
              as Map<String, dynamic>;
      for (final entry in untouched.entries) {
        expect(
          preferences.get(entry.key),
          entry.value,
          reason: 'Preserve existing local setting ${entry.key}',
        );
      }
      await preferences.reload();
      expect(
        DemoPreferencesStore(preferences).read('recent_searches_version'),
        2,
      );
      expect(
        (DemoPreferencesStore(preferences).read('demo_payment_methods_v1')
            as Map)['version'],
        2,
      );
      for (final entry in expectedWallets.entries) {
        expect(
          preferences.getString(entry.key),
          entry.value,
          reason: 'Wallet JSON must not be rewritten ${entry.key}',
        );
      }
      pass('migration_persisted_and_existing_settings_wallet_blobs_unchanged');
      Finder tab(String label) => find.descendant(
        of: find.byType(FloatingLiquidGlassDock),
        matching: find.text(label),
      );
      await tap(tab('Tài khoản'));
      expect(find.text('Gợi ý phối đồ'), findsOneWidget);
      expect(find.text('4 bản phối'), findsNothing);
      await tap(find.text('Ví NÉORA'));
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('activate-neora-wallet')),
            )
            .onPressed,
        isNull,
      );
      AppRouter.navigatorKey.currentState!.pop();
      await tester.pump(const Duration(milliseconds: 500));
      await tap(find.text('NÉORA Xu'));
      if (wallet.lastCheckInDay == WalletDay.key(DateTime.now())) {
        expect(
          tester
              .widget<ElevatedButton>(
                find.byKey(const ValueKey('neora-daily-checkin')),
              )
              .onPressed,
          isNull,
        );
      }
      AppRouter.navigatorKey.currentState!.pop();
      await tester.pump(const Duration(milliseconds: 500));
      AppRouter.navigatorKey.currentState!.push(
        AppRouter.page(builder: (_) => const PaymentMethodsScreen()),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await wait(
        () =>
            find.byType(PaymentMethodsScreen).evaluate().isNotEmpty &&
            find.text('Thanh toán khi nhận hàng (COD)').evaluate().isNotEmpty,
        'Payment screen route renders COD',
      );
      expect(find.text('Thanh toán khi nhận hàng (COD)'), findsOneWidget);
      expect(find.textContaining('4242'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
      pass(
        'upgraded_ui_keeps_rewards_claimed_and_shows_cod_without_fake_links',
      );
      await preferences.setInt('qa_upgrade_verify_count', count + 1);
      await preferences.reload();
      for (final entry in expectedWallets.entries) {
        expect(preferences.getString(entry.key), entry.value);
      }
      pass(
        count == 0
            ? 'first_upgrade_complete'
            : 'cold_restart_is_idempotent_without_duplicate_wallet_rewards',
      );
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
