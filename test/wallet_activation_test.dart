import 'dart:convert';

import 'package:ecommerce_fe/features/wallet/data/repositories/shared_preferences_wallet_repository.dart';
import 'package:ecommerce_fe/features/wallet/di/wallet_providers.dart';
import 'package:ecommerce_fe/features/wallet/presentation/viewmodels/wallet_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'activation grants exactly 100000 once, separately from daily coins',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final wallet = container.read(walletViewModelProvider.notifier);
      expect(container.read(walletViewModelProvider).cashBalance, 0);
      expect(container.read(walletViewModelProvider).coinBalance, 0);
      expect(wallet.activateWallet(), isTrue);
      expect(wallet.activateWallet(), isFalse);
      final activated = container.read(walletViewModelProvider);
      expect(activated.isActivated, isTrue);
      expect(activated.cashBalance, 100000);
      expect(activated.coinBalance, 0);
      expect(activated.transactions.single.cashDelta, 100000);
      expect(activated.transactions.single.coinDelta, 0);
      expect(wallet.checkInDaily(), isTrue);
      expect(wallet.checkInDaily(), isFalse);
      expect(container.read(walletViewModelProvider).cashBalance, 100000);
      expect(container.read(walletViewModelProvider).coinBalance, 100);
      expect(
        container.read(walletViewModelProvider).formattedCoinValue,
        '100₫',
      );
    },
  );

  test(
    'activation and daily coins survive restart and remain account scoped',
    () async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        'demo_wallet_v1',
        'existing unscoped demo data',
      );
      var now = DateTime(2026, 12, 28, 10);
      SharedPreferencesWalletRepository repo(String owner) =>
          SharedPreferencesWalletRepository(
            preferences,
            ownerId: owner,
            clock: () => now,
          );
      final first = ProviderContainer(
        overrides: [
          walletRepositoryProvider.overrideWithValue(repo('alice')),
          walletClockProvider.overrideWithValue(() => now),
        ],
      );
      first.read(walletViewModelProvider.notifier).activateWallet();
      first.read(walletViewModelProvider.notifier).checkInDaily();
      await Future<void>.delayed(Duration.zero);
      first.dispose();

      final restored = ProviderContainer(
        overrides: [
          walletRepositoryProvider.overrideWithValue(repo('alice')),
          walletClockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(restored.dispose);
      expect(restored.read(walletViewModelProvider).cashBalance, 100000);
      expect(restored.read(walletViewModelProvider).coinBalance, 100);
      expect(
        restored.read(walletViewModelProvider.notifier).activateWallet(),
        isFalse,
      );
      expect(
        restored.read(walletViewModelProvider.notifier).checkInDaily(),
        isFalse,
      );

      restored.updateOverrides([
        walletRepositoryProvider.overrideWithValue(repo('bob')),
        walletClockProvider.overrideWithValue(() => now),
      ]);
      expect(restored.read(walletViewModelProvider).cashBalance, 0);
      expect(restored.read(walletViewModelProvider).isActivated, isFalse);
      expect(restored.read(walletViewModelProvider).coinBalance, 0);
      expect(
        restored.read(walletViewModelProvider.notifier).activateWallet(),
        isTrue,
      );
      await Future<void>.delayed(Duration.zero);

      restored.updateOverrides([
        walletRepositoryProvider.overrideWithValue(repo('alice')),
        walletClockProvider.overrideWithValue(() => now),
      ]);
      expect(restored.read(walletViewModelProvider).coinBalance, 100);
      expect(restored.read(walletViewModelProvider).cashBalance, 100000);
      now = DateTime(2026, 12, 29, 10);
      expect(
        restored.read(walletViewModelProvider.notifier).checkInDaily(),
        isTrue,
      );
      expect(restored.read(walletViewModelProvider).coinBalance, 200);
      now = DateTime(2026, 12, 28, 10);
      expect(
        restored.read(walletViewModelProvider.notifier).checkInDaily(),
        isFalse,
      );
      expect(
        preferences.getString('demo_wallet_v1'),
        'existing unscoped demo data',
      );
    },
  );

  test('legacy wallet data keeps balances and old coin transactions', () async {
    final preferences = await SharedPreferences.getInstance();
    final old = SharedPreferencesWalletRepository(preferences);
    final seed = old.load();
    old.save(
      WalletState.fromSnapshot(
        seed,
      ).copyWith(cashBalance: 150000, coinBalance: 2480).toSnapshot(),
    );
    await Future<void>.delayed(Duration.zero);
    final data =
        jsonDecode(preferences.getString('demo_wallet_v1')!)
            as Map<String, dynamic>;
    data.remove('isActivated');
    data['transactions'] = [
      {
        'id': 'legacy-reward',
        'title': 'Old reward',
        'coinDelta': 50,
        'date': '27/12/2026',
        'icon': '⭐',
      },
    ];
    await preferences.setString('demo_wallet_v1', jsonEncode(data));
    final loaded = SharedPreferencesWalletRepository(preferences).load();
    expect(loaded.cashBalance, 150000);
    expect(loaded.coinBalance, 2480);
    expect(loaded.isActivated, isFalse);
    expect(loaded.transactions.single.coinDelta, 50);
    expect(loaded.transactions.single.cashDelta, 0);
  });
}
