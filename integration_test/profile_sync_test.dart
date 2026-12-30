// QA-only account profile sync; never run on the normal app package.
import 'dart:convert';
import 'package:ecommerce_fe/main.dart' as app;
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:ecommerce_fe/features/settings/presentation/viewmodels/settings_viewmodel.dart';
import 'package:ecommerce_fe/features/settings/presentation/views/settings_screen.dart';
import 'package:ecommerce_fe/features/wallet/data/repositories/mock_wallet_repository.dart';
import 'package:ecommerce_fe/features/wallet/data/repositories/shared_preferences_wallet_repository.dart';
import 'package:ecommerce_fe/features/wallet/domain/entities/wallet_snapshot.dart';
import 'package:ecommerce_fe/features/wallet/domain/entities/voucher_entity.dart';
import 'package:ecommerce_fe/features/wallet/domain/services/wallet_day.dart';
import 'package:ecommerce_fe/features/wallet/presentation/viewmodels/wallet_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemorySession implements SessionStorage {
  String? value;
  @override
  Future<String?> readRefresh() async => value;
  @override
  Future<void> writeRefresh(String? token) async => value = token;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'profile sync stays account owned and survives actual process restart',
    (tester) async {
      expect(const bool.fromEnvironment('E2E_PROFILE_SYNC'), isTrue);
      expect(
        Uri.parse(const String.fromEnvironment('API_BASE_URL')).port,
        20880,
      );
      expect(
        const String.fromEnvironment('E2E_BUYER_EMAIL'),
        startsWith('checkout.qa.'),
      );
      final preferences = await SharedPreferences.getInstance();
      final phase = preferences.getInt('qa_profile_phase') ?? 0;
      expect(phase, lessThan(2));
      void pass(String name) => debugPrint('PROFILE_SYNC PASS $name');
      Future<void> wait(bool Function() condition, String reason) async {
        final until = DateTime.now().add(const Duration(seconds: 50));
        while (!condition() && DateTime.now().isBefore(until)) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(condition(), isTrue, reason: reason);
      }

      Future<Map<String, dynamic>> deviceProfile(bool b) async {
        final repository = RemoteAuthRepository(
          ApiClient(storage: _MemorySession()),
        );
        await repository.login(
          email: b
              ? const String.fromEnvironment('E2E_SECOND_EMAIL')
              : const String.fromEnvironment('E2E_BUYER_EMAIL'),
          password: b
              ? const String.fromEnvironment('E2E_SECOND_PASSWORD')
              : const String.fromEnvironment('E2E_BUYER_PASSWORD'),
        );
        return repository.profile();
      }

      if (phase == 0) {
        final repository = RemoteAuthRepository(ApiClient());
        await tester.runAsync(
          () => repository.login(
            email: const String.fromEnvironment('E2E_BUYER_EMAIL'),
            password: const String.fromEnvironment('E2E_BUYER_PASSWORD'),
          ),
        );
        final a = repository.api.userId!;
        final b =
            (await tester.runAsync(() => deviceProfile(true)))!['id'] as String;
        await preferences.setString('qa_profile_owner_a', a);
        await preferences.setString('qa_profile_owner_b', b);
        await preferences.setBool('has_seen_onboarding', true);
        await preferences.setString('settings_profile_birthday', '04/09/1995');
        await preferences.setString('settings_profile_gender', 'Khác');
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
              id: 'existing-qa-transaction',
              title: 'QA existing wallet',
              coinDelta: coins,
              cashDelta: cash,
              date: '01/01/2026',
              icon: 'wallet',
            ),
          ],
        );
        SharedPreferencesWalletRepository(
          preferences,
          ownerId: a,
        ).save(wallet(450, 125000));
        SharedPreferencesWalletRepository(
          preferences,
          ownerId: b,
        ).save(wallet(900, 90000));
        SharedPreferencesWalletRepository(
          preferences,
          ownerId: 'guest',
        ).save(wallet(3, 300));
        SharedPreferencesWalletRepository(
          preferences,
        ).save(wallet(5555, 555000));
        await preferences.setString(
          'qa_profile_expected_wallets',
          jsonEncode({
            for (final key in preferences.getKeys().where(
              (key) => key.startsWith('demo_wallet_v1'),
            ))
              key: preferences.getString(key),
          }),
        );
      }
      await app.main();
      await tester.pump(const Duration(seconds: 2));
      final container = ProviderScope.containerOf(
        AppRouter.navigatorKey.currentContext!,
        listen: false,
      );
      final remote =
          container.read(authRepositoryProvider) as RemoteAuthRepository;
      final a = preferences.getString('qa_profile_owner_a')!;
      final b = preferences.getString('qa_profile_owner_b')!;
      await wait(
        () =>
            container.read(authViewModelProvider).isAuthenticated &&
            remote.api.userId == a,
        'QA owner A secure session restored',
      );
      Future<void> tap(Finder finder) async {
        await wait(() => finder.evaluate().isNotEmpty, 'Control exists');
        FocusManager.instance.primaryFocus?.unfocus();
        await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
        await tester.pump(const Duration(milliseconds: 150));
        await tester.ensureVisible(finder.first);
        await tester.pump(const Duration(milliseconds: 250));
        await wait(
          () => finder.hitTestable().evaluate().isNotEmpty,
          'Control is tappable',
        );
        await tester.tap(finder.first);
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> login(bool other) async {
        final auth = container.read(authViewModelProvider.notifier);
        auth.logout();
        expect(container.read(settingsViewModelProvider).profile.birthday, '');
        auth.updateEmail(
          other
              ? const String.fromEnvironment('E2E_SECOND_EMAIL')
              : const String.fromEnvironment('E2E_BUYER_EMAIL'),
        );
        auth.updatePassword(
          other
              ? const String.fromEnvironment('E2E_SECOND_PASSWORD')
              : const String.fromEnvironment('E2E_BUYER_PASSWORD'),
        );
        expect(await tester.runAsync(auth.submit), isTrue);
        expect(remote.api.userId, other ? b : a);
        await tester.pump(const Duration(milliseconds: 500));
      }

      Future<void> edit(String name, String birthday, String gender) async {
        await tap(find.text('Chỉnh sửa hồ sơ cá nhân'));
        await tester.enterText(
          find.byWidgetPredicate(
            (widget) =>
                widget is TextField &&
                widget.decoration?.hintText == 'Nhập họ và tên',
          ),
          name,
        );
        await tester.enterText(
          find.byWidgetPredicate(
            (widget) =>
                widget is TextField &&
                widget.decoration?.hintText == 'DD/MM/YYYY',
          ),
          birthday,
        );
        await tap(find.text(gender).last);
        await tap(find.byKey(const ValueKey('profile-save')));
        await wait(
          () => find.text('Chỉnh Sửa Hồ Sơ Cá Nhân').evaluate().isEmpty,
          'Profile save confirmed and sheet closed',
        );
        expect(
          container.read(settingsViewModelProvider).profile.birthday,
          birthday,
        );
        expect(
          container.read(settingsViewModelProvider).profile.gender,
          gender,
        );
      }

      if (phase == 0) {
        expect(container.read(settingsViewModelProvider).profile.birthday, '');
        expect(container.read(settingsViewModelProvider).profile.gender, '');
        AppRouter.navigatorKey.currentState!.push(
          AppRouter.page(builder: (_) => const SettingsScreen()),
        );
        await tester.pump(const Duration(seconds: 1));
        await edit('QA Profile A', '29/02/2000', 'Nữ');
        final saved = await tester.runAsync(remote.profile);
        expect(saved!['birthday'], '2000-02-29');
        expect(saved['gender'], 'FEMALE');
        pass('A_form_saved_to_real_backend_without_ownerless_local_import');
        await login(true);
        expect(container.read(settingsViewModelProvider).profile.birthday, '');
        expect(container.read(walletViewModelProvider).cashBalance, 90000);
        await edit('QA Profile B', '31/12/1995', 'Nam');
        final separateA = await tester.runAsync(() => deviceProfile(false));
        expect(separateA!['birthday'], '2000-02-29');
        expect(separateA['gender'], 'FEMALE');
        pass(
          'switch_to_B_does_not_reuse_A_and_second_device_reads_A_server_profile',
        );
        await login(false);
        expect(
          container.read(settingsViewModelProvider).profile.birthday,
          '29/02/2000',
        );
        expect(container.read(settingsViewModelProvider).profile.gender, 'Nữ');
        expect(container.read(walletViewModelProvider).cashBalance, 125000);
        await preferences.setInt('qa_profile_phase', 1);
        pass('switch_back_to_A_restores_its_profile_and_its_wallet');
      } else {
        await wait(
          () =>
              container.read(settingsViewModelProvider).profile.birthday ==
              '29/02/2000',
          'Server profile restores after actual QA process restart',
        );
        expect(container.read(settingsViewModelProvider).profile.gender, 'Nữ');
        expect(container.read(walletViewModelProvider).cashBalance, 125000);
        expect(container.read(walletViewModelProvider).coinBalance, 450);
        final separateB = await tester.runAsync(() => deviceProfile(true));
        expect(separateB!['birthday'], '1995-12-31');
        expect(separateB['gender'], 'MALE');
        await preferences.setInt('qa_profile_phase', 2);
        pass(
          'actual_QA_process_restart_restores_same_account_and_server_details',
        );
      }
      await preferences.reload();
      final wallets =
          jsonDecode(preferences.getString('qa_profile_expected_wallets')!)
              as Map<String, dynamic>;
      expect(wallets.length, 4);
      for (final entry in wallets.entries) {
        expect(preferences.getString(entry.key), entry.value);
      }
      expect(preferences.getString('settings_profile_birthday'), '04/09/1995');
      expect(preferences.getString('settings_profile_gender'), 'Khác');
      expect(tester.takeException(), isNull);
      pass('four_wallet_blobs_transactions_and_legacy_local_fields_unchanged');
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
