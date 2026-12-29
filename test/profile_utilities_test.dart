import 'dart:io';
import 'dart:ui' as ui;

import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/features/auth/di/auth_providers.dart';
import 'package:ecommerce_fe/features/checkout/di/checkout_providers.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/promotion_offer.dart';
import 'package:ecommerce_fe/features/profile/presentation/views/profile_screen.dart';
import 'package:ecommerce_fe/features/wallet/data/repositories/mock_wallet_repository.dart';
import 'package:ecommerce_fe/features/wallet/di/wallet_providers.dart';
import 'package:ecommerce_fe/features/wallet/presentation/viewmodels/wallet_viewmodel.dart';
import 'package:ecommerce_fe/features/wallet/presentation/views/neora_rewards_screen.dart';
import 'package:ecommerce_fe/features/wallet/presentation/views/remote_voucher_wallet_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Offers extends RemoteCheckoutRepository {
  _Offers(ApiClient api) : super(api, RemoteCartRepository(api));
  @override
  Future<List<PromotionOffer>> loadPromotions() async => [];
}

Widget _app(ProviderContainer container, Widget home, {double scale = 1}) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routes: {
          AppRoutes.auth: (_) => const Scaffold(body: Text('Sign in required')),
        },
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: home,
      ),
    );

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _finish(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(const SizedBox.shrink());
  container.dispose();
  await tester.pump();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    for (final entry in {
      'Inter': 'assets/fonts/Inter.ttf',
      'NotoSerif': 'assets/fonts/NotoSerif.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load(entry.value))).load();
    }
  });

  testWidgets(
    'profile opens wallet, activates once and shows daily coin reward',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container, const ProfileScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Gợi ý phối đồ'), findsOneWidget);
      expect(find.text('4 bản phối'), findsNothing);
      expect(find.text('Outfit đã lưu'), findsNothing);
      await _tap(tester, find.text('Ví NÉORA'));
      expect(find.byType(NeoraWalletScreen), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('activate-neora-wallet')));
      await tester.tap(find.text('Để sau'));
      await tester.pumpAndSettle();
      expect(container.read(walletViewModelProvider).isActivated, isFalse);
      await _tap(tester, find.byKey(const ValueKey('activate-neora-wallet')));
      await _tap(
        tester,
        find.byKey(const ValueKey('confirm-wallet-activation')),
      );
      expect(container.read(walletViewModelProvider).cashBalance, 100000);
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('activate-neora-wallet')),
            )
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('100.000₫'), findsOneWidget);
      await _tap(tester, find.text('NÉORA Xu'));
      expect(find.byType(NeoraCoinsScreen), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('neora-daily-checkin')));
      expect(container.read(walletViewModelProvider).coinBalance, 100);
      expect(container.read(walletViewModelProvider).cashBalance, 100000);
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('neora-daily-checkin')),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
      await _finish(tester, container);
    },
  );

  testWidgets('activation dialog cannot reward a different account', (
    tester,
  ) async {
    final original = MockWalletRepository();
    final other = MockWalletRepository();
    final container = ProviderContainer(
      overrides: [walletRepositoryProvider.overrideWithValue(original)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container, const NeoraWalletScreen()));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('activate-neora-wallet')));
    container.updateOverrides([
      walletRepositoryProvider.overrideWithValue(other),
    ]);
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('confirm-wallet-activation')));
    expect(original.load().cashBalance, 0);
    expect(other.load().cashBalance, 0);
    expect(
      find.text('Tài khoản đã thay đổi. Vui lòng mở lại ví.'),
      findsOneWidget,
    );
    await _finish(tester, container);
  });

  testWidgets('voucher shortcut keeps the live API voucher screen', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        checkoutRepositoryProvider.overrideWithValue(_Offers(ApiClient())),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container, const ProfileScreen()));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Kho voucher'));
    expect(find.byType(RemoteVoucherWalletScreen), findsOneWidget);
    expect(find.text('Hiện chưa có mã ưu đãi đang hoạt động.'), findsOneWidget);
    await _finish(tester, container);
  });

  testWidgets('guest utility asks for login without showing wallet balance', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          RemoteAuthRepository(ApiClient()),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container, const ProfileScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Bạn chưa đăng nhập'), findsOneWidget);
    await _tap(tester, find.text('Ví NÉORA'));
    expect(find.text('Sign in required'), findsOneWidget);
    expect(find.byType(NeoraWalletScreen), findsNothing);
    await _finish(tester, container);
  });

  for (final config in [
    (size: const Size(390, 844), scale: 1.0),
    (size: const Size(320, 640), scale: 1.5),
  ]) {
    for (final entry in <String, Widget>{
      'profile_utilities': const ProfileScreen(),
      'neora_wallet': const NeoraWalletScreen(),
      'neora_coins': const NeoraCoinsScreen(),
    }.entries) {
      testWidgets('${entry.key} layout at $config', (tester) async {
        tester.view.physicalSize = config.size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final key = GlobalKey();
        await tester.pumpWidget(
          _app(
            container,
            RepaintBoundary(key: key, child: entry.value),
            scale: config.scale,
          ),
        );
        await tester.pumpAndSettle();
        if (const bool.fromEnvironment('EXPORT_PREVIEWS') &&
            config.scale == 1) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/editorial-previews/${entry.key}.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        for (final scrollable in tester.stateList<ScrollableState>(
          find.byType(Scrollable),
        )) {
          if (scrollable.position.axis == Axis.vertical) {
            scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
          }
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await _finish(tester, container);
      });
    }
  }
}
