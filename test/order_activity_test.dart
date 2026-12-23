import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/api_models.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/features/orders/data/repositories/mock_order_repository.dart';
import 'package:ecommerce_fe/features/orders/di/order_activity_providers.dart';
import 'package:ecommerce_fe/features/orders/di/order_providers.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_activity.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_entity.dart';
import 'package:ecommerce_fe/features/orders/domain/repositories/order_activity_repository.dart';
import 'package:ecommerce_fe/features/orders/presentation/viewmodels/order_viewmodel.dart';
import 'package:ecommerce_fe/features/orders/presentation/views/order_detail_screen.dart';
import 'package:ecommerce_fe/features/orders/presentation/widgets/order_activity_cards.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/tracking/presentation/views/order_tracking_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object?> _payment({
  String status = 'COLLECTED',
  bool legacy = false,
}) => {
  'orderId': 'order-1',
  'amountDue': 459000,
  'amountCollected': status == 'COLLECTED' ? 459000 : 0,
  'currency': 'VND',
  'status': status,
  'collectionReference': status == 'COLLECTED' ? 'COD-RECEIPT-001' : null,
  'collectedBy': status == 'COLLECTED' ? 'admin-1' : null,
  'collectedAt': status == 'COLLECTED' ? '2026-12-21T08:15:00Z' : null,
  'legacyUnverified': legacy,
};

Map<String, Object?> _event(int sequence, String status) => {
  'eventId': 'event-$sequence',
  'sequence': sequence,
  'eventType': 'ORDER_$status',
  'fromStatus': sequence == 1 ? null : 'CONFIRMED',
  'toStatus': status,
  'actorType': 'SYSTEM',
  'actorId': 'order-worker',
  'reasonCode': 'STATUS_CHANGED',
  'occurredAt': '2026-12-21T08:0$sequence:00Z',
};

http.Response _json(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

class _Activity implements OrderActivityRepository {
  List<OrderStatusEvent> events = [
    orderEventFromApi(_event(1, 'CONFIRMED')),
    orderEventFromApi(_event(2, 'PROCESSING')),
  ];
  CodReceipt receipt = codReceiptFromApi(_payment());
  int? eventError, receiptError;
  int eventCalls = 0, receiptCalls = 0;
  Completer<void>? pending;
  @override
  Future<List<OrderStatusEvent>> getEvents(String orderId) async {
    eventCalls++;
    await pending?.future;
    if (eventError != null) throw ApiException(eventError!, 'Test error');
    return events;
  }

  @override
  Future<CodReceipt> getCodReceipt(String orderId) async {
    receiptCalls++;
    await pending?.future;
    if (receiptError != null) throw ApiException(receiptError!, 'Test error');
    return receipt;
  }
}

Widget _app(ProviderContainer container, Widget child, {double scale = 1}) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: child,
      ),
    );

Widget _cards() => const Scaffold(
  body: SingleChildScrollView(
    padding: EdgeInsets.all(16),
    child: Column(
      children: [
        OrderEventsCard(orderId: 'order-1'),
        SizedBox(height: 16),
        CodReceiptCard(orderId: 'order-1'),
      ],
    ),
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'real repository reads encoded endpoints and sorts events by server sequence',
    () async {
      final paths = <String>[];
      final api = ApiClient(
        client: MockClient((request) async {
          paths.add(request.url.toString());
          return request.url.path.endsWith('/events')
              ? _json([_event(2, 'PROCESSING'), _event(1, 'CONFIRMED')])
              : _json(_payment()..['orderId'] = 'order 1');
        }),
      );
      final repository = RemoteOrderRepository(api);
      final events = await repository.getEvents('order 1');
      final receipt = await repository.getCodReceipt('order 1');
      expect(events.map((event) => event.sequence), [1, 2]);
      expect(events.map((event) => event.toStatus), [
        'CONFIRMED',
        'PROCESSING',
      ]);
      expect(paths.first, contains('/orders/order%201/events'));
      expect(paths.last, contains('/orders/order%201/payment'));
      expect(receipt.isVerifiedCollected, isTrue);
      expect(receipt.collectedAt!.isUtc, isTrue);
    },
  );

  for (final endpoint in ['events', 'payment']) {
    test('$endpoint response cannot cross a session owner change', () async {
      final response = Completer<http.Response>();
      final api = ApiClient(client: MockClient((_) => response.future))
        ..userId = 'owner-a';
      final repository = RemoteOrderRepository(api);
      final future = endpoint == 'events'
          ? repository.getEvents('order-1')
          : repository.getCodReceipt('order-1');
      final assertion = expectLater(
        future,
        throwsA(
          isA<ApiException>().having((error) => error.status, 'status', 401),
        ),
      );
      api.userId = 'owner-b';
      response.complete(
        _json(endpoint == 'events' ? [_event(1, 'PENDING')] : _payment()),
      );
      await assertion;
    });
  }

  test('a receipt for another order is rejected', () async {
    final repository = RemoteOrderRepository(
      ApiClient(
        client: MockClient(
          (_) async => _json(_payment()..['orderId'] = 'another'),
        ),
      ),
    );
    await expectLater(
      repository.getCodReceipt('order-1'),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 502)),
    );
  });

  test(
    'legacy, missing evidence and pending/void states never imply verified collection',
    () {
      expect(codReceiptFromApi(_payment()).isVerifiedCollected, isTrue);
      for (final payload in [
        _payment(legacy: true),
        _payment()..remove('legacyUnverified'),
        _payment()..['collectionReference'] = null,
        _payment()..['collectedBy'] = null,
        _payment()..['collectedAt'] = null,
        _payment()..['amountCollected'] = 1,
        _payment(status: 'NOT_COLLECTED'),
        _payment(status: 'VOID'),
        _payment(status: 'UNKNOWN'),
      ]) {
        expect(codReceiptFromApi(payload).isVerifiedCollected, isFalse);
      }
    },
  );

  test('order updates re-fetch the shared activity providers', () async {
    final repository = _Activity();
    final container = ProviderContainer(
      overrides: [
        orderActivityRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    final order = container
        .read(orderViewModelProvider)
        .orders
        .firstWhere((order) => order.status == OrderStatus.pendingConfirmation);
    final subscription = container.listen(
      orderEventsProvider(order.id),
      (_, _) {},
    );
    addTearDown(subscription.close);
    await container.read(orderEventsProvider(order.id).future);
    final calls = repository.eventCalls;
    container.read(orderViewModelProvider.notifier).cancelOrder(order.id);
    await container.pump();
    await container.read(orderEventsProvider(order.id).future);
    expect(repository.eventCalls, greaterThan(calls));
  });

  testWidgets(
    'partial failure retries independently without losing the journal',
    (tester) async {
      final repository = _Activity()..receiptError = 503;
      final container = ProviderContainer(
        overrides: [
          orderActivityRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container, _cards()));
      await tester.pumpAndSettle();
      expect(find.text('Đã xác nhận đơn hàng'), findsOneWidget);
      expect(find.text('Đang chuẩn bị hàng'), findsOneWidget);
      expect(
        find.textContaining('Không tải được thông tin COD'),
        findsOneWidget,
      );
      final eventsBefore = repository.eventCalls;
      repository.receiptError = null;
      await tester.ensureVisible(find.byTooltip('Tải lại COD'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tải lại COD'));
      await tester.pumpAndSettle();
      expect(find.text('Đã thu COD'), findsOneWidget);
      expect(repository.eventCalls, eventsBefore);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );

  for (final status in [401, 403, 404]) {
    testWidgets(
      'authorization/not-found $status does not show payment evidence',
      (tester) async {
        final repository = _Activity()
          ..receiptError = status
          ..eventError = status;
        final container = ProviderContainer(
          overrides: [
            orderActivityRepositoryProvider.overrideWithValue(repository),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(_app(container, _cards()));
        await tester.pumpAndSettle();
        expect(find.text('Đã thu COD'), findsNothing);
        expect(find.text('COD-RECEIPT-001'), findsNothing);
        expect(repository.eventCalls, 1);
        expect(repository.receiptCalls, 1);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      },
    );
  }

  for (final state in ['NOT_COLLECTED', 'VOID', 'LEGACY', 'LEGACY_VOID']) {
    testWidgets('receipt correctly presents $state and an empty journal', (
      tester,
    ) async {
      final repository = _Activity()
        ..events = []
        ..receipt = codReceiptFromApi(
          _payment(
            status: switch (state) {
              'LEGACY' => 'NOT_COLLECTED',
              'LEGACY_VOID' => 'VOID',
              _ => state,
            },
            legacy: state.startsWith('LEGACY'),
          ),
        );
      final container = ProviderContainer(
        overrides: [
          orderActivityRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container, _cards()));
      await tester.pumpAndSettle();
      expect(
        find.text('Chưa có nhật ký trạng thái cho đơn hàng này.'),
        findsOneWidget,
      );
      expect(find.text('Đã thu COD'), findsNothing);
      expect(
        find.text(switch (state) {
          'VOID' || 'LEGACY_VOID' => 'Đã hủy thu COD',
          'LEGACY' => 'COD chưa được xác minh',
          _ => 'Chưa thu COD',
        }),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    });
  }

  for (final scale in [1.0, 1.5]) {
    testWidgets(
      'real activity cards fit order detail and tracking at text scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final orders = MockOrderRepository(MockProductRepository.mockCatalog);
        final order = orders.getOrders().first.copyWith(
          id: 'ord_${List.filled(8, 'a1b2c3d4').join()}',
          paymentMethod: 'Thanh toán khi nhận hàng (COD)',
        );
        orders.saveOrder(order);
        final repository = _Activity()
          ..receipt = codReceiptFromApi(
            _payment()
              ..['orderId'] = order.id
              ..['amountDue'] = order.totalAmount
              ..['amountCollected'] = order.totalAmount
              ..['collectionReference'] =
                  'COD-${List.filled(15, 'LONGREF').join()}'
              ..['collectedBy'] = 'admin-${List.filled(10, '123456').join()}',
          );
        final container = ProviderContainer(
          overrides: [
            orderRepositoryProvider.overrideWithValue(orders),
            orderActivityRepositoryProvider.overrideWithValue(repository),
          ],
        );
        addTearDown(container.dispose);
        final key = GlobalKey();
        if (const bool.fromEnvironment('EXPORT_ORDER_ACTIVITY')) {
          for (final font in ['Inter', 'NotoSerif', 'MaterialIcons']) {
            await (FontLoader(font)..addFont(
                  rootBundle.load(
                    font == 'MaterialIcons'
                        ? 'fonts/MaterialIcons-Regular.otf'
                        : 'assets/fonts/$font.ttf',
                  ),
                ))
                .load();
          }
        }
        await tester.pumpWidget(
          _app(
            container,
            RepaintBoundary(
              key: key,
              child: OrderDetailScreen(order: order),
            ),
            scale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CodReceiptCard), findsOneWidget);
        expect(find.byType(OrderEventsCard), findsOneWidget);
        if (const bool.fromEnvironment('EXPORT_ORDER_ACTIVITY')) {
          for (final section in ['cod', 'events']) {
            await tester.ensureVisible(
              section == 'cod'
                  ? find.byType(CodReceiptCard)
                  : find.byType(OrderEventsCard),
            );
            await tester.pumpAndSettle();
            await tester.runAsync(() async {
              final boundary =
                  key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              final picture = await boundary.toImage();
              final bytes = await picture.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File('build/order-activity/$section-$scale.png');
              await file.parent.create(recursive: true);
              await file.writeAsBytes(bytes!.buffer.asUint8List());
              picture.dispose();
            });
          }
        }
        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (const bool.fromEnvironment('EXPORT_ORDER_ACTIVITY')) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final picture = await boundary.toImage();
            final bytes = await picture.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/order-activity/detail-$scale.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            picture.dispose();
          });
        }
        await tester.pumpWidget(
          _app(container, OrderTrackingScreen(orderId: order.id), scale: scale),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OrderEventsCard), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      },
    );
  }
}
