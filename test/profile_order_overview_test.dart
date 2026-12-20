import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_entity.dart';
import 'package:ecommerce_fe/features/orders/presentation/viewmodels/order_viewmodel.dart';
import 'package:ecommerce_fe/features/orders/presentation/views/order_detail_screen.dart';
import 'package:ecommerce_fe/features/orders/presentation/views/order_history_screen.dart';
import 'package:ecommerce_fe/features/profile/presentation/views/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('profile keeps order shortcuts together in one row', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          locale: Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProfileScreen(),
        ),
      ),
    );
    await tester.pump();

    for (final label in [
      'Chờ xác nhận',
      'Chờ lấy hàng',
      'Đã giao hàng',
      'Đánh giá',
    ]) {
      expect(find.text(label), findsWidgets);
    }
    final icons = [
      Icons.assignment_turned_in_outlined,
      Icons.inventory_2_outlined,
      Icons.task_alt_outlined,
      Icons.chat_bubble_outline_rounded,
    ];
    final firstIcon = tester.getTopLeft(find.byIcon(icons.first));
    for (final icon in icons) {
      final rect = tester.getRect(find.byIcon(icon));
      expect(rect.top, firstIcon.dy);
      expect(rect.left, greaterThanOrEqualTo(20));
      expect(rect.right, lessThanOrEqualTo(340));
    }
    expect(find.text('Tất cả đơn'), findsNothing);
    expect(find.text('Đang giao'), findsNothing);
    expect(find.text('Đã huỷ'), findsNothing);
    expect(find.textContaining('Đơn đang theo dõi'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Chờ lấy hàng'));
    await tester.tap(find.text('Chờ lấy hàng'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderHistoryScreen), findsOneWidget);
    expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 2);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Đánh giá'));
    await tester.tap(find.text('Đánh giá'));
    await tester.pumpAndSettle();
    expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 4);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });

  testWidgets('order detail fits a long server order id on a small screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final pendingOrder = container
        .read(orderViewModelProvider)
        .getOrdersByStatus(OrderStatus.pendingConfirmation)
        .first
        .copyWith(id: '123e4567-e89b-12d3-a456-426614174000');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: OrderDetailScreen(order: pendingOrder),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('#123e4567-e89b-12d3-a456-426614174000'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });
}
