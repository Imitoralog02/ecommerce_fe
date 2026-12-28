import 'dart:io';
import 'dart:ui' as ui;

import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/core/widgets/floating_liquid_glass_dock.dart';
import 'package:ecommerce_fe/features/cart/data/repositories/mock_cart_repository.dart';
import 'package:ecommerce_fe/features/cart/di/cart_providers.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_item_entity.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_snapshot.dart';
import 'package:ecommerce_fe/features/cart/presentation/viewmodels/cart_viewmodel.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/navigation/presentation/views/main_nav_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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

  for (final config in [
    (size: const Size(390, 844), scale: 1.0),
    (size: const Size(360, 640), scale: 1.5),
  ]) {
    testWidgets('cart tab actions and fixed summary at $config', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = config.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final items = MockProductRepository.mockCatalog.take(3).map((product) {
        return CartItemEntity(
          product: product,
          selectedSize: product.availableSizes.first,
          selectedColor: product.colorNames.first,
        );
      }).toList();
      final repository = MockCartRepository()..save(CartSnapshot(items: items));
      final container = ProviderContainer(
        overrides: [cartRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final previewKey = GlobalKey();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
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
            home: RepaintBoundary(
              key: previewKey,
              child: const MainNavScreen(initialIndex: 3),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      if (const bool.fromEnvironment('EXPORT_PREVIEWS') && config.scale == 1) {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
        });
        await tester.pump();
        await tester.runAsync(() async {
          final boundary =
              previewKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/editorial-previews/cart_tab.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      final summary = find.byKey(const ValueKey('cart-payment-summary'));
      final summaryBefore = tester.getRect(summary);
      final dock = tester.getRect(find.byType(FloatingLiquidGlassDock));
      expect(summaryBefore.bottom, lessThanOrEqualTo(dock.top));
      final increase = find.byTooltip('Tăng số lượng').first;
      await tester.ensureVisible(increase);
      await tester.pumpAndSettle();
      await tester.tap(increase);
      await tester.pumpAndSettle();
      expect(container.read(cartViewModelProvider).items.first.quantity, 2);
      expect(container.read(cartViewModelProvider).selectedItemCount, 4);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('cart-selected-price')))
            .data,
        container.read(cartViewModelProvider).formattedSubtotal,
      );

      await tester.tap(find.byTooltip('Giảm số lượng').first);
      await tester.pumpAndSettle();
      expect(container.read(cartViewModelProvider).items.first.quantity, 1);
      await tester.tap(find.byTooltip('Xóa sản phẩm').first);
      await tester.pumpAndSettle();
      expect(container.read(cartViewModelProvider).items.length, 2);
      expect(container.read(cartViewModelProvider).selectedItemCount, 2);

      await tester.drag(
        find.byKey(const ValueKey('populated_cart')),
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(summary), summaryBefore);
      expect(
        find.byKey(const ValueKey('cart-checkout')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    });
  }
}
