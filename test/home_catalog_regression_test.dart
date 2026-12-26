import 'dart:async';
import 'dart:convert';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/home/presentation/viewmodels/home_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Storage implements SessionStorage {
  @override
  Future<String?> readRefresh() async => 'saved-refresh';
  @override
  Future<void> writeRefresh(String? token) async {}
}

http.Response _catalog(String id) => http.Response(
  jsonEncode({
    'content': [
      {
        'id': id,
        'title': 'Hàng từ server',
        'price': 100000,
        'availableSizes': ['M'],
        'availableColors': ['#000000'],
        'colorNames': ['Đen'],
      },
    ],
    'totalPages': 1,
  }),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  test(
    'public catalog never sends a saved access token or waits for its refresh',
    () async {
      var refreshes = 0;
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          if (request.url.path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'accessToken': 'expired-access',
                'refreshToken': 'saved-refresh',
                'user': {'id': 'user'},
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/auth/refresh')) {
            refreshes++;
            return http.Response('{}', 401);
          }
          expect(request.headers.containsKey('Authorization'), isFalse);
          if (request.url.path.endsWith('/categories') ||
              request.url.path.endsWith('/active')) {
            return http.Response('[]', 200);
          }
          if (request.url.path.endsWith('/featured')) {
            return http.Response('[]', 200);
          }
          if (request.url.path.endsWith('/actual')) {
            return http.Response(
              jsonEncode({'id': 'actual', 'title': 'Public', 'price': 100000}),
              200,
            );
          }
          return _catalog('actual');
        }),
      );
      await api.authenticate('/auth/login', {});
      final repo = RemoteProductRepository(api);
      await repo.getAllProducts();
      await repo.getFeaturedProducts();
      await repo.getCategories();
      await repo.getActiveFlashSales();
      await repo.getProductById('actual');
      expect(refreshes, 0);
      expect(api.isAuthenticated, isTrue);
    },
  );
  test(
    'public catalog renders while saved-session refresh is still pending',
    () async {
      final refresh = Completer<http.Response>();
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient(
          (r) async => r.url.path.endsWith('/auth/refresh')
              ? refresh.future
              : _catalog('real-admin-product'),
        ),
      );
      final restoring = api.restoreSession();
      final container = ProviderContainer(
        overrides: [
          productRepositoryProvider.overrideWithValue(
            RemoteProductRepository(api),
          ),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(homeViewModelProvider).allProducts, isEmpty);
      await _tick();
      await _tick();
      expect(
        container.read(homeViewModelProvider).allProducts.single.id,
        'real-admin-product',
      );
      expect(container.read(homeViewModelProvider).isLoading, isFalse);
      expect(refresh.isCompleted, isFalse);
      refresh.complete(http.Response('{}', 401));
      await restoring;
    },
  );

  test(
    'failed refresh retains only the last real catalog and exposes retry error',
    () async {
      var fail = false;
      final api = ApiClient(
        client: MockClient(
          (_) async =>
              fail ? http.Response('{}', 503) : _catalog('actual-product'),
        ),
      );
      final container = ProviderContainer(
        overrides: [
          productRepositoryProvider.overrideWithValue(
            RemoteProductRepository(api),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(homeViewModelProvider);
      await _tick();
      await _tick();
      fail = true;
      await container.read(homeViewModelProvider.notifier).loadHomeData();
      final state = container.read(homeViewModelProvider);
      expect(state.allProducts.single.id, 'actual-product');
      expect(state.errorMessage, isNotNull);
      expect(state.usingSampleCatalog, isFalse);
    },
  );

  test('late earlier catalog cannot replace a more recent retry', () async {
    final earlier = Completer<http.Response>();
    var calls = 0;
    final api = ApiClient(
      client: MockClient(
        (_) async => ++calls == 1 ? earlier.future : _catalog('newer'),
      ),
    );
    final container = ProviderContainer(
      overrides: [
        productRepositoryProvider.overrideWithValue(
          RemoteProductRepository(api),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(homeViewModelProvider);
    await _tick();
    await container.read(homeViewModelProvider.notifier).loadHomeData();
    earlier.complete(_catalog('older'));
    await _tick();
    await _tick();
    expect(
      container.read(homeViewModelProvider).allProducts.single.id,
      'newer',
    );
  });
}
