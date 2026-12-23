import 'dart:io';
import 'dart:ui' as ui;

import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/core/widgets/no_internet_screen.dart';
import 'package:ecommerce_fe/core/widgets/bottom_action_panel.dart';
import 'package:ecommerce_fe/features/address/presentation/views/add_edit_address_screen.dart';
import 'package:ecommerce_fe/features/address/presentation/views/address_book_screen.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:ecommerce_fe/features/auth/presentation/views/auth_screen.dart';
import 'package:ecommerce_fe/features/cart/presentation/viewmodels/cart_viewmodel.dart';
import 'package:ecommerce_fe/features/cart/presentation/views/cart_screen.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/promotion_offer.dart';
import 'package:ecommerce_fe/features/checkout/presentation/viewmodels/checkout_viewmodel.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/checkout_screen.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/order_confirmed_screen.dart';
import 'package:ecommerce_fe/features/history/presentation/viewmodels/recently_viewed_viewmodel.dart';
import 'package:ecommerce_fe/features/history/presentation/views/recently_viewed_screen.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/home/di/home_providers.dart';
import 'package:ecommerce_fe/features/home/presentation/views/home_screen.dart';
import 'package:ecommerce_fe/features/navigation/presentation/views/main_nav_screen.dart';
import 'package:ecommerce_fe/features/notifications/presentation/views/notifications_screen.dart';
import 'package:ecommerce_fe/features/onboarding/presentation/viewmodels/onboarding_viewmodel.dart';
import 'package:ecommerce_fe/features/onboarding/presentation/views/onboarding_screen.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_entity.dart';
import 'package:ecommerce_fe/features/orders/presentation/viewmodels/order_viewmodel.dart';
import 'package:ecommerce_fe/features/orders/presentation/views/order_detail_screen.dart';
import 'package:ecommerce_fe/features/orders/presentation/views/order_history_screen.dart';
import 'package:ecommerce_fe/features/payment_methods/presentation/views/payment_methods_screen.dart';
import 'package:ecommerce_fe/features/product_detail/presentation/views/product_detail_screen.dart';
import 'package:ecommerce_fe/features/product_detail/presentation/widgets/size_guide_sheet.dart';
import 'package:ecommerce_fe/features/profile/presentation/views/profile_screen.dart';
import 'package:ecommerce_fe/features/returns/presentation/views/return_request_screen.dart';
import 'package:ecommerce_fe/features/reviews/presentation/views/product_reviews_screen.dart';
import 'package:ecommerce_fe/features/reviews/presentation/views/write_review_screen.dart';
import 'package:ecommerce_fe/features/search/presentation/widgets/neora_filter_sheet.dart';
import 'package:ecommerce_fe/features/settings/presentation/views/settings_screen.dart';
import 'package:ecommerce_fe/features/shop/domain/entities/remote_flash_sale_campaign.dart';
import 'package:ecommerce_fe/features/shop/presentation/views/flash_sale_screen.dart';
import 'package:ecommerce_fe/features/shop/presentation/views/lookbook_screen.dart';
import 'package:ecommerce_fe/features/shop/presentation/views/remote_flash_sale_screen.dart';
import 'package:ecommerce_fe/features/shop/presentation/views/shop_screen.dart';
import 'package:ecommerce_fe/features/support/presentation/views/help_center_screen.dart';
import 'package:ecommerce_fe/features/support/presentation/views/live_chat_screen.dart';
import 'package:ecommerce_fe/features/tracking/presentation/views/order_tracking_screen.dart';
import 'package:ecommerce_fe/features/wallet/presentation/views/remote_voucher_wallet_screen.dart';
import 'package:ecommerce_fe/features/wallet/presentation/views/voucher_wallet_screen.dart';
import 'package:ecommerce_fe/features/wishlist/presentation/views/wishlist_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Products extends RemoteProductRepository {
  _Products() : super(ApiClient());
  @override
  Future<List<RemoteFlashSaleCampaign>> getActiveFlashSales() async => [
    RemoteFlashSaleCampaign(
      id: 'audit-sale',
      title: 'Ưu đãi bộ sưu tập thời trang NÉORA',
      startsAt: DateTime.now().subtract(const Duration(hours: 1)),
      endsAt: DateTime.now().add(const Duration(hours: 1)),
      products: MockProductRepository.mockCatalog.take(3).toList(),
    ),
  ];
}

class _Offers extends RemoteCheckoutRepository {
  _Offers(ApiClient api) : super(api, RemoteCartRepository(api));
  @override
  Future<List<PromotionOffer>> loadPromotions() async => const [
    PromotionOffer(
      code: 'NEORA30K',
      title: 'Ưu đãi dành riêng cho bộ sưu tập NÉORA',
      type: 'FIXED',
      value: 30000,
      minSubtotal: 299000,
      available: true,
      remainingUses: 2,
    ),
  ];
}

void main() {
  final catalog = MockProductRepository.mockCatalog;
  final screens = <String, Widget Function(ProviderContainer)>{
    'home': (_) => HomeScreen(onOpenCart: () {}),
    'shop': (_) => const ShopScreen(),
    'lookbook': (_) => const LookbookScreen(),
    'lookbook-detail': (_) => const LookbookScreen(),
    'product': (_) => ProductDetailScreen(product: catalog.first),
    'cart-empty': (_) => const CartScreen(),
    'cart': (c) {
      _fillCart(c);
      return const CartScreen();
    },
    'checkout': (c) {
      _fillCart(c);
      return const CheckoutScreen();
    },
    'coupon-picker': (c) {
      _fillCart(c);
      return const CheckoutScreen();
    },
    'profile': (_) => const ProfileScreen(),
    'navigation': (_) => const MainNavScreen(),
    'notifications': (_) => const NotificationsScreen(),
    'wishlist': (_) => const WishlistScreen(),
    'history-empty': (_) => const RecentlyViewedScreen(),
    'history': (c) {
      for (final p in catalog.take(6)) {
        c.read(recentlyViewedViewModelProvider.notifier).recordView(p);
      }
      return const RecentlyViewedScreen();
    },
    'addresses': (_) => const AddressBookScreen(),
    'address-form': (_) => const AddEditAddressScreen(),
    'payments': (_) => const PaymentMethodsScreen(),
    'payment-form': (_) => const PaymentMethodsScreen(),
    'settings': (_) => const SettingsScreen(),
    'profile-form': (_) => const SettingsScreen(),
    'wallet': (_) => const VoucherWalletScreen(),
    'wallet-rules': (_) => const VoucherWalletScreen(),
    'offers-remote': (_) => const RemoteVoucherWalletScreen(),
    'flash-sale': (_) => const FlashSaleScreen(),
    'flash-remote': (_) => const RemoteFlashSaleScreen(),
    'orders': (_) => const OrderHistoryScreen(),
    'tracking': (_) => const OrderTrackingScreen(),
    'reviews': (_) => ProductReviewsScreen(product: catalog.first),
    'write-review': (c) => WriteReviewScreen(item: _order(c).items.first),
    'return': (c) => ReturnRequestScreen(order: _order(c)),
    'help': (_) => const HelpCenterScreen(),
    'chat': (_) => const LiveChatScreen(),
    'offline': (_) => const NoInternetScreen(),
    'filters': (_) => const Scaffold(body: NeoraFilterSheet(totalMatching: 33)),
    'size-guide': (_) => const Scaffold(body: SizeGuideSheet()),
    'confirmation': (_) => const OrderConfirmedScreen(
      orderId: 'NEORA-2026-123456',
      paymentMethod: 'Thanh toán khi nhận hàng',
      estimatedDelivery: 'Chưa có dự kiến giao hàng',
      totalAmount: '1.234.567₫',
    ),
    for (final status in [
      OrderStatus.pendingConfirmation,
      OrderStatus.delivered,
      OrderStatus.cancelled,
    ])
      'order-${status.name}': (c) => OrderDetailScreen(
        order: _order(c).copyWith(id: 'audit-${status.name}', status: status),
      ),
    for (final tab in AuthTab.values)
      'auth-${tab.name}': (c) {
        c.read(authViewModelProvider.notifier).switchTab(tab);
        return const AuthScreen();
      },
    for (var page = 0; page < 3; page++)
      'onboarding-$page': (c) {
        c.read(onboardingViewModelProvider.notifier).selectPage(page);
        return const OnboardingScreen();
      },
  };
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
  final configurations = [
    (name: 'small', size: const Size(320, 640), scale: 1.0, keyboard: 0.0),
    (name: 'large-text', size: const Size(360, 640), scale: 1.5, keyboard: 0.0),
    (name: 'regular', size: const Size(390, 844), scale: 1.0, keyboard: 0.0),
    (name: 'keyboard', size: const Size(360, 640), scale: 1.0, keyboard: 280.0),
  ];
  for (final config in configurations) {
    for (final entry in screens.entries) {
      if (config.keyboard > 0 &&
          !{
            'address-form',
            'checkout',
            'chat',
            'return',
            'write-review',
            'auth-login',
            'auth-register',
            'auth-forgot',
            'auth-reset',
            'payment-form',
            'profile-form',
          }.contains(entry.key)) {
        continue;
      }
      testWidgets('audit ${entry.key} ${config.name}', (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = config.size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
        tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
        tester.view.viewInsets = FakeViewPadding(bottom: config.keyboard);
        addTearDown(tester.view.reset);
        final container = ProviderContainer(
          overrides: [
            if (entry.key == 'flash-remote')
              productRepositoryProvider.overrideWithValue(_Products()),
            if (entry.key == 'offers-remote')
              checkoutRepositoryProvider.overrideWithValue(
                _Offers(ApiClient()),
              ),
          ],
        );
        addTearDown(container.dispose);
        final originalErrorHandler = FlutterError.onError;
        FlutterError.onError = (details) {
          debugPrint('AUDIT ${entry.key} ${config.name}: $details');
          originalErrorHandler?.call(details);
        };
        addTearDown(() => FlutterError.onError = originalErrorHandler);
        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(
              key: boundaryKey,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.lightTheme,
                locale: const Locale('vi'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(config.scale)),
                  child: child!,
                ),
                home: entry.value(container),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 900));
        Finder? opener;
        switch (entry.key) {
          case 'lookbook-detail':
            opener = find.textContaining('Xem outfit •');
          case 'coupon-picker':
            opener = find.byKey(const ValueKey('checkout-coupon-picker'));
          case 'payment-form':
            opener = find.text('THÊM THẺ THANH TOÁN');
          case 'profile-form':
            opener = find.text('Chỉnh sửa hồ sơ cá nhân');
          case 'wallet-rules':
            opener = find.byIcon(Icons.help_outline_rounded);
        }
        if (opener != null) {
          await tester.ensureVisible(opener.first);
          await tester.pump(const Duration(milliseconds: 200));
          await tester.tap(opener.first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          if (entry.key == 'profile-form') {
            expect(find.text('Chỉnh Sửa Hồ Sơ Cá Nhân'), findsOneWidget);
          }
        }
        Future<void> export(String position) async {
          if (!const bool.fromEnvironment('EXPORT_AUDIT')) return;
          await tester.runAsync(() async {
            final boundary =
                boundaryKey.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            final file = File(
              'build/ui-audit/${config.name}/${entry.key}-$position.png',
            );
            await file.parent.create(recursive: true);
            await file.writeAsBytes(data!.buffer.asUint8List());
            image.dispose();
          });
        }

        await export('top');
        final fixedPanel = entry.key == 'checkout'
            ? find.byKey(const ValueKey('checkout-payment-summary'))
            : find.byType(BottomActionPanel);
        final panelBefore = opener == null && fixedPanel.evaluate().isNotEmpty
            ? tester.getRect(fixedPanel.first)
            : null;
        for (final fraction in [.5, 1.0]) {
          final scrollables = tester
              .stateList<ScrollableState>(find.byType(Scrollable))
              .toList();
          for (final scrollable in scrollables) {
            final position = scrollable.position;
            if (position.axis == Axis.vertical &&
                position.hasContentDimensions &&
                position.maxScrollExtent.isFinite) {
              position.jumpTo(position.maxScrollExtent * fraction);
            }
          }
          await tester.pump(const Duration(milliseconds: 200));
          if (panelBefore != null) {
            expect(tester.getRect(fixedPanel.first), panelBefore);
          }
        }
        if (panelBefore != null) {
          final buttons = find.descendant(
            of: fixedPanel.first,
            matching: find.byWidgetPredicate(
              (widget) => widget is ButtonStyleButton,
            ),
          );
          for (final element in buttons.evaluate()) {
            expect(
              tester.getBottomLeft(find.byWidget(element.widget)).dy,
              lessThanOrEqualTo(config.size.height - config.keyboard),
            );
          }
        }
        await export('bottom');
        final exception = tester.takeException();
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await tester.pump();
        expect(exception, isNull);
      });
    }
  }
}

OrderEntity _order(ProviderContainer container) =>
    container.read(orderViewModelProvider).orders.first;
void _fillCart(ProviderContainer container) {
  for (final product in MockProductRepository.mockCatalog.take(8)) {
    container
        .read(cartViewModelProvider.notifier)
        .addToCart(
          product,
          product.availableSizes.first,
          product.colorNames.first,
        );
  }
}
