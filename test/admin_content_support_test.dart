import 'dart:async';
import 'dart:convert';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/api_models.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/core/widgets/public_product_image.dart';
import 'package:ecommerce_fe/core/media/di/media_providers.dart';
import 'package:ecommerce_fe/features/home/di/home_providers.dart';
import 'package:ecommerce_fe/features/home/di/storefront_providers.dart';
import 'package:ecommerce_fe/features/notifications/domain/entities/notification_entity.dart';
import 'package:ecommerce_fe/features/notifications/di/notification_providers.dart';
import 'package:ecommerce_fe/features/notifications/presentation/views/notifications_screen.dart';
import 'package:ecommerce_fe/features/support/data/remote_support_repository.dart';
import 'package:ecommerce_fe/features/support/presentation/views/support_tickets_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Storage implements SessionStorage {
  @override
  Future<String?> readRefresh() async => null;
  @override
  Future<void> writeRefresh(String? value) async {}
}

http.Response _json(Object? value) => http.Response(
  jsonEncode(value),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
Map<String, Object?> _session() => {
  'accessToken': 'owner-token',
  'refreshToken': 'refresh',
  'user': {
    'id': 'owner',
    'email': 'owner@example.test',
    'role': 'CUSTOMER',
    'fullName': 'Khách',
  },
};
Map<String, Object?> _ticket() => {
  'id': 'ticket',
  'subject': 'Cần hỗ trợ size',
  'status': 'OPEN',
  'topic': 'PRODUCT',
  'messages': [
    {'id': 'one', 'actor_type': 'ADMIN', 'body': 'NÉORA đã nhận yêu cầu'},
  ],
  'imageIds': <String>[],
};
ApiClient _api(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(
      baseUrl: 'http://test/api/v1',
      storage: _Storage(),
      client: MockClient(handler),
    );
void main() {
  test(
    'catalog photos preserve assets and resolve only public catalog references',
    () {
      expect(
        publicCatalogImageUrl(
          '/api/v1/catalog-images/photo',
          baseUrl: 'http://server:8080/api/v1',
        ),
        'http://server:8080/api/v1/catalog-images/photo',
      );
      expect(
        publicCatalogImageUrl('assets/images/shirt.png'),
        'assets/images/shirt.png',
      );
      expect(publicCatalogImageUrl('media:private'), 'media:private');
    },
  );
  test(
    'real galleries deduplicate and do not attach owner credentials',
    () async {
      final requests = <http.Request>[];
      final api = _api((request) async {
        requests.add(request);
        return _json([
          '/api/v1/catalog-images/a',
          '/api/v1/catalog-images/b',
          '/api/v1/catalog-images/a',
        ]);
      });
      final container = ProviderContainer(
        overrides: [
          productRepositoryProvider.overrideWithValue(
            RemoteProductRepository(api),
          ),
        ],
      );
      addTearDown(container.dispose);
      expect(await container.read(catalogGalleryProvider('p').future), [
        '/api/v1/catalog-images/a',
        '/api/v1/catalog-images/b',
      ]);
      expect(requests.single.url.path, '/api/v1/products/p/images');
      expect(requests.single.headers['Authorization'], isNull);
    },
  );
  test('support create and replies keep the supplied UUID retry key', () async {
    final requests = <http.Request>[];
    final api = _api((request) async {
      requests.add(request);
      return _json(
        request.url.path.endsWith('/login') ? _session() : _ticket(),
      );
    });
    await api.authenticate('/auth/login', {});
    final repo = RemoteSupportRepository(api);
    await repo.create({
      'subject': 'Cần hỗ trợ',
      'topic': 'PRODUCT',
      'message': 'Kiểm tra',
      'imageIds': [],
    }, 'aabbccdd-1234-4567-89ab-123456789abc');
    await repo.reply(
      'ticket',
      'Cảm ơn',
      '11223344-1234-4567-89ab-123456789abc',
    );
    expect(
      requests[1].headers['Idempotency-Key'],
      'aabbccdd-1234-4567-89ab-123456789abc',
    );
    expect(requests[2].url.path, '/api/v1/support/tickets/ticket/messages');
    expect(requests[2].headers['Authorization'], 'Bearer owner-token');
  });
  test(
    'support rejects late responses after the account session changes',
    () async {
      final pending = Completer<http.Response>();
      final api = _api(
        (request) async => request.url.path.endsWith('/login')
            ? _json(_session())
            : pending.future,
      );
      await api.authenticate('/auth/login', {});
      final result = RemoteSupportRepository(api).detail('ticket');
      await Future<void>.delayed(Duration.zero);
      await api.clearSession();
      pending.complete(_json(_ticket()));
      await expectLater(result, throwsA(isA<ApiException>()));
    },
  );
  test('admin inbox campaigns map to promotion tab without an order link', () {
    final notification = notificationFromApi({
      'id': 'notice',
      'title': 'NÉORA',
      'message': 'Bộ sưu tập mới',
      'type': 'PROMOTION',
      'referenceId': null,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'read': false,
    });
    expect(notification.category, NotificationCategory.promotion);
    expect(notification.relatedOrderId, isNull);
    expect(notification.isAnnouncement, isTrue);
    expect(notification.copyWith(isRead: true).isAnnouncement, isTrue);
  });
  testWidgets(
    'support list opens the real conversation and submits customer messages',
    (tester) async {
      final sent = <http.Request>[];
      final api = _api((request) async {
        if (request.url.path.endsWith('/login')) return _json(_session());
        if (request.url.path.endsWith('/messages')) {
          sent.add(request);
          return _json(_ticket());
        }
        if (request.url.path.endsWith('/ticket')) return _json(_ticket());
        return _json({
          'content': [_ticket()],
          'totalPages': 1,
        });
      });
      await api.authenticate('/auth/login', {});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            productRepositoryProvider.overrideWithValue(
              RemoteProductRepository(api),
            ),
            mediaSessionProvider.overrideWith(
              (ref) => (
                authenticated: true,
                owner: 'owner',
                version: api.sessionVersion,
              ),
            ),
          ],
          child: const MaterialApp(home: SupportTicketsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cần hỗ trợ size'));
      await tester.pumpAndSettle();
      expect(find.text('NÉORA đã nhận yêu cầu'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Tôi cần size L');
      await tester.tap(find.text('Gửi tin nhắn'));
      await tester.pumpAndSettle();
      expect(
        sent.single.headers['Idempotency-Key'],
        matches(RegExp(r'^[0-9a-f-]{36}$')),
      );
      expect(jsonDecode(sent.single.body), {'body': 'Tôi cần size L'});
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'admin announcement opens the complete text and marks inbox read',
    (tester) async {
      var read = false;
      final notice = <String, Object?>{
        'id': 'notice',
        'title': 'Thông báo từ NÉORA',
        'message': 'Thông tin bộ sưu tập và hướng dẫn liên hệ cửa hàng.',
        'type': 'PROMOTION',
        'referenceId': null,
        'createdAt': '2026-12-22T10:00:00Z',
        'read': false,
      };
      final api = _api((request) async {
        if (request.url.path.endsWith('/login')) return _json(_session());
        if (request.method == 'PATCH') {
          read = true;
          return _json({...notice, 'read': true});
        }
        return _json([
          {...notice, 'read': read},
        ]);
      });
      await api.authenticate('/auth/login', {});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationRepositoryProvider.overrideWithValue(
              RemoteNotificationRepository(api),
            ),
          ],
          child: const MaterialApp(home: NotificationsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thông báo từ NÉORA'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(notice['message'] as String),
        ),
        findsOneWidget,
      );
      expect(read, isTrue);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    },
  );
  testWidgets(
    'new ticket form remains scrollable at 320px and 150 percent text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = _api(
        (request) async => _json(
          request.url.path.endsWith('/login')
              ? _session()
              : {'content': [], 'totalPages': 0},
        ),
      );
      await api.authenticate('/auth/login', {});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            productRepositoryProvider.overrideWithValue(
              RemoteProductRepository(api),
            ),
            mediaSessionProvider.overrideWith(
              (ref) => (
                authenticated: true,
                owner: 'owner',
                version: api.sessionVersion,
              ),
            ),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: const SupportTicketsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tạo yêu cầu hỗ trợ'));
      await tester.pumpAndSettle();
      expect(find.text('Gửi yêu cầu hỗ trợ'), findsOneWidget);
    },
  );
}
