// QA-only legacy binary. Never install this target over the normal package.
import 'dart:convert';
import 'package:ecommerce_fe/main.dart' as app;
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/data/local/demo_preferences_store.dart';
import 'package:ecommerce_fe/features/checkout/di/checkout_providers.dart';
import 'package:ecommerce_fe/features/history/presentation/viewmodels/recently_viewed_viewmodel.dart';
import 'package:ecommerce_fe/features/wallet/data/repositories/mock_wallet_repository.dart';
import 'package:ecommerce_fe/features/wallet/data/repositories/shared_preferences_wallet_repository.dart';
import 'package:ecommerce_fe/features/wallet/domain/entities/wallet_snapshot.dart';
import 'package:ecommerce_fe/features/wallet/domain/entities/voucher_entity.dart';
import 'package:ecommerce_fe/features/wallet/domain/services/wallet_day.dart';
import 'package:ecommerce_fe/features/wallet/presentation/viewmodels/wallet_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _legacySearches = [
  'Đầm hoa midi',
  'Hoodie lavender',
  'Túi da khoá vàng',
  'Sneaker trắng',
];
Map<String, Object> _card(bool sample) => {
  'id': sample ? 'sample-card-4242' : 'qa-entered-card',
  'bankName': sample ? 'NÉORA Mock Bank' : 'QA entered bank',
  'cardType': 'Visa',
  'lastFour': '4242',
  'holderName': sample ? 'NEORA TEST' : 'QA USER',
  'expiry': '12/30',
  'gradientValues': [0xFF111111, 0xFF222222],
  'isDefault': false,
};
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'seed legacy V1 data using the old QA binary',
    (tester) async {
      expect(const bool.fromEnvironment('E2E_LOCAL_UPGRADE'), isTrue);
      expect(
        Uri.parse(const String.fromEnvironment('API_BASE_URL')).port,
        18180,
      );
      expect(
        const String.fromEnvironment('E2E_BUYER_EMAIL'),
        startsWith('checkout.qa.'),
      );
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString('qa_upgrade_owner'), isNull);
      final api = ApiClient();
      await tester.runAsync(
        () => api.authenticate('/auth/login', {
          'email': const String.fromEnvironment('E2E_BUYER_EMAIL'),
          'password': const String.fromEnvironment('E2E_BUYER_PASSWORD'),
        }),
      );
      final owner = api.userId!;
      await preferences.setString('qa_upgrade_owner', owner);
      await preferences.setBool('has_seen_onboarding', true);
      final untouched = <String, Object>{
        'settings_language_code': 'vi',
        'settings_profile_birthday': '04/09/1995',
        'settings_profile_gender': 'Khác',
        'settings_notify_orders': false,
        'settings_notify_promotions': true,
        'settings_notify_stylist': false,
        'settings_cache_size': 48.5,
        'qa_legacy_sentinel': 'Giữ dữ liệu <&> không ghi đè',
      };
      for (final entry in untouched.entries) {
        if (entry.value is String) {
          await preferences.setString(entry.key, entry.value as String);
        } else if (entry.value is bool) {
          await preferences.setBool(entry.key, entry.value as bool);
        } else {
          await preferences.setDouble(entry.key, entry.value as double);
        }
      }
      await preferences.setString(
        'qa_upgrade_untouched',
        jsonEncode(untouched),
      );
      final seed = MockWalletRepository().load();
      WalletSnapshot wallet(int coins, double cash) => WalletSnapshot(
        coinBalance: coins,
        cashBalance: cash,
        isActivated: true,
        memberTier: seed.memberTier,
        coinsToNextTier: seed.coinsToNextTier,
        tierProgress: seed.tierProgress,
        checkedInToday: true,
        lastCheckInDay: WalletDay.key(DateTime.now()),
        vouchers: seed.vouchers,
        transactions: [
          WalletTransactionEntity(
            id: 'qa-cash-activation',
            title: 'QA lịch sử kích hoạt',
            coinDelta: 0,
            cashDelta: cash,
            date: '29/12/2026',
            icon: 'wallet',
          ),
          WalletTransactionEntity(
            id: 'qa-existing-coins',
            title: 'QA xu đã có',
            coinDelta: coins,
            date: '29/12/2026',
            icon: 'coin',
          ),
        ],
      );
      SharedPreferencesWalletRepository(
        preferences,
        ownerId: owner,
      ).save(wallet(450, 125000));
      SharedPreferencesWalletRepository(
        preferences,
        ownerId: 'qa-other-owner',
      ).save(wallet(900, 90000));
      SharedPreferencesWalletRepository(
        preferences,
        ownerId: 'guest',
      ).save(wallet(3, 300));
      SharedPreferencesWalletRepository(preferences).save(wallet(5555, 555000));
      final store = DemoPreferencesStore(preferences);
      store.write('demo_recent_searches_v1', [
        'Áo linen người dùng',
        'Sneaker trắng',
        ..._legacySearches,
      ]);
      store.write('demo_payment_methods_v1', {
        'cards': [_card(true), _card(false)],
        'momoLinked': true,
        'zalopayLinked': true,
        'deviceWalletEnabled': true,
      });
      await preferences.setString(
        'pending_cod_checkout_$owner',
        jsonEncode({
          'key': 'qa-upgrade-pending',
          'fingerprint': 'legacy-unchanged',
        }),
      );
      await preferences.setString(
        'demo_recently_viewed_v1',
        jsonEncode(['prod_dress_wrap', 'prod_knit_sweater']),
      );
      await app.main();
      await tester.pump(const Duration(seconds: 3));
      final container = ProviderScope.containerOf(
        AppRouter.navigatorKey.currentContext!,
        listen: false,
      );
      final current =
          (container.read(checkoutRepositoryProvider)
                  as RemoteCheckoutRepository)
              .api;
      final end = DateTime.now().add(const Duration(seconds: 40));
      while (!current.isAuthenticated && DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(current.userId, owner);
      expect(current.isAuthenticated, isTrue);
      expect(container.read(walletViewModelProvider).cashBalance, 125000);
      expect(container.read(walletViewModelProvider).coinBalance, 450);
      await tester.pump(const Duration(seconds: 2));
      await preferences.reload();
      final wallets = {
        for (final key in preferences.getKeys().where(
          (key) => key.startsWith('demo_wallet_v1'),
        ))
          key: preferences.getString(key),
      };
      expect(wallets.length, 4);
      await preferences.setString(
        'qa_upgrade_expected_wallets',
        jsonEncode(wallets),
      );
      // Leave a real pre-V2 product-ID history on disk for the new binary to migrate.
      await container.read(recentlyViewedViewModelProvider.notifier).refresh();
      await tester.pump(const Duration(seconds: 1));
      final historyEnd = DateTime.now().add(const Duration(seconds: 30));
      while (container.read(recentlyViewedViewModelProvider).isRefreshing &&
          DateTime.now().isBefore(historyEnd)) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      await preferences.remove('recently_viewed_products_v2');
      await preferences.setInt('qa_upgrade_seed_complete', 1);
      await preferences.reload();
      expect(preferences.containsKey('recent_searches_version'), isFalse);
      expect(
        (store.read('demo_payment_methods_v1') as Map)['cards'],
        hasLength(2),
      );
      expect(preferences.getString('pending_cod_checkout_$owner'), isNotNull);
      debugPrint(
        'LOCAL_UPGRADE PASS legacy_seed_wallets_history_pending_and_secure_session',
      );
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
