import 'dart:convert';
import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/pending_checkout_store.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/auth/di/auth_providers.dart';
import 'package:ecommerce_fe/features/auth/presentation/views/auth_screen.dart';
import 'package:ecommerce_fe/features/cart/presentation/views/cart_screen.dart';
import 'package:ecommerce_fe/features/cart/presentation/viewmodels/cart_viewmodel.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/checkout_quote.dart';
import 'package:ecommerce_fe/features/checkout/presentation/viewmodels/checkout_viewmodel.dart';
import 'package:ecommerce_fe/features/checkout/presentation/views/checkout_screen.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Storage implements SessionStorage {
  @override
  Future<String?> readRefresh() async => null;
  @override
  Future<void> writeRefresh(String? token) async {}
}

class _ExpiredSubmission extends CheckoutViewModel {
  _ExpiredSubmission(this.api);
  final ApiClient api;
  @override
  CheckoutState build() => const CheckoutState(
    serverQuote: CheckoutQuote(
      subtotal: 1,
      shippingFee: 0,
      discount: 0,
      total: 1,
      fingerprint: 'quote',
    ),
  );
  @override
  Future<void> refreshQuote() async {}
  @override
  Future<OrderEntity?> placeOrder() async {
    try {
      await api.get('/expired');
    } on ApiException {
      return null;
    }
    throw StateError('Expected expired session');
  }
}

Future<ApiClient> _api({int refreshStatus = 401}) async {
  final api = ApiClient(
    baseUrl: 'http://example.test/api/v1',
    storage: _Storage(),
    client: MockClient((request) async {
      if (request.url.path.endsWith('/auth/login')) {
        return http.Response(
          jsonEncode({
            'accessToken': 'access',
            'refreshToken': 'refresh',
            'user': {'id': 'qa-user'},
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/expired') ||
          request.url.path.endsWith('/auth/refresh')) {
        return http.Response(
          '{"message":"expired"}',
          request.url.path.endsWith('/auth/refresh') ? refreshStatus : 401,
        );
      }
      return http.Response('{}', 200);
    }),
  );
  await api.authenticate('/auth/login', {});
  return api;
}

Widget _host(ProviderContainer container, Widget child) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: child,
      ),
    );
void main() {
  testWidgets(
    'temporary refresh outage keeps the session and does not open login',
    (tester) async {
      final api = await _api(refreshStatus: 503);
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(RemoteAuthRepository(api)),
          checkoutRepositoryProvider.overrideWithValue(
            RemoteCheckoutRepository(api, RemoteCartRepository(api)),
          ),
          checkoutViewModelProvider.overrideWith(() => _ExpiredSubmission(api)),
        ],
      );
      addTearDown(container.dispose);
      container.read(cartViewModelProvider.notifier).restoreVideoOrder();
      await tester.pumpWidget(_host(container, const CheckoutScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Đặt hàng →'));
      await tester.pumpAndSettle();
      expect(api.isAuthenticated, isTrue);
      expect(find.byType(AuthScreen), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
    },
  );
  for (final outcome in ['ABANDONED', 'ORDER_FOUND', 'unreachable']) {
    test(
      'pending resolution $outcome fences a late request without submitting a new order',
      () async {
        final routes = <String>[];
        final store = MemoryPendingCheckoutStore();
        await store.write(
          'qa-user',
          const PendingCheckout(key: 'pending-request', fingerprint: 'body'),
        );
        final order = {
          'id': 'late-order',
          'status': 'CONFIRMED',
          'inventoryState': 'RESERVED',
          'createdAt': '2026-12-29T00:00:00Z',
          'items': <Object>[],
          'subtotal': 1,
          'shippingFee': 0,
          'discount': 0,
          'total': 1,
          'recipientName': 'QA',
          'phone': '0900000000',
          'addressLine': 'QA fixture',
          'shippingType': 'STANDARD',
          'paymentType': 'CASH_ON_DELIVERY',
        };
        final api = ApiClient(
          baseUrl: 'http://example.test/api/v1',
          storage: _Storage(),
          client: MockClient((request) async {
            routes.add(request.url.path);
            if (request.url.path.endsWith('/auth/login')) {
              return http.Response(
                jsonEncode({
                  'accessToken': 'access',
                  'refreshToken': 'refresh',
                  'user': {'id': 'qa-user'},
                }),
                200,
              );
            }
            if (request.method == 'GET') return http.Response('{}', 404);
            return http.Response(
              jsonEncode({'outcome': outcome, 'order': order}),
              outcome == 'unreachable' ? 503 : 200,
            );
          }),
        );
        await api.authenticate('/auth/login', {});
        final repository = RemoteCheckoutRepository(
          api,
          RemoteCartRepository(api),
          pendingStore: store,
        );
        if (outcome == 'unreachable') {
          await expectLater(
            repository.resolvePendingOrder(),
            throwsA(isA<ApiException>()),
          );
          expect(repository.hasPendingOrder, isTrue);
        } else {
          final result = await repository.resolvePendingOrder();
          expect(result?.id, outcome == 'ORDER_FOUND' ? 'late-order' : null);
          expect(repository.hasPendingOrder, isFalse);
        }
        expect(routes.where((route) => route == '/api/v1/orders'), isEmpty);
        expect(routes.where((route) => route.endsWith('/abandon')).length, 1);
      },
    );
  }
  test('pending checkout markers stay isolated by account', () async {
    final api = await _api();
    final store = MemoryPendingCheckoutStore();
    await store.write(
      'different-user',
      const PendingCheckout(key: 'other-request', fingerprint: 'private'),
    );
    final repository = RemoteCheckoutRepository(
      api,
      RemoteCartRepository(api),
      pendingStore: store,
    );
    expect(repository.hasPendingOrder, isFalse);
    expect(await repository.resolvePendingOrder(), isNull);
    expect(store.read('different-user')?.key, 'other-request');
  });
  testWidgets(
    'expired checkout sends customer to login instead of only a failure snackbar',
    (tester) async {
      final api = await _api();
      final remote = RemoteCheckoutRepository(api, RemoteCartRepository(api));
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(RemoteAuthRepository(api)),
          checkoutRepositoryProvider.overrideWithValue(remote),
          checkoutViewModelProvider.overrideWith(() => _ExpiredSubmission(api)),
        ],
      );
      addTearDown(container.dispose);
      container.read(cartViewModelProvider.notifier).restoreVideoOrder();
      await tester.pumpWidget(_host(container, const CheckoutScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Đặt hàng →'));
      await tester.pumpAndSettle();
      expect(api.isAuthenticated, isFalse);
      expect(find.byType(AuthScreen), findsOneWidget);
    },
  );
  testWidgets(
    'an empty server cart still offers recovery of a persisted pending checkout',
    (tester) async {
      final api = await _api();
      final store = MemoryPendingCheckoutStore();
      await store.write(
        'qa-user',
        const PendingCheckout(key: 'pending-request', fingerprint: 'body'),
      );
      final container = ProviderContainer(
        overrides: [
          checkoutRepositoryProvider.overrideWithValue(
            RemoteCheckoutRepository(
              api,
              RemoteCartRepository(api),
              pendingStore: store,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(cartViewModelProvider.notifier).clearCart();
      await tester.pumpWidget(_host(container, const CartScreen()));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('checkout-pending-recovery')),
        findsOneWidget,
      );
    },
  );
}
