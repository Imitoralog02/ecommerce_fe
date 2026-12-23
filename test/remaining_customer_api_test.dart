import 'dart:async';
import 'dart:convert';

import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/api_models.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_snapshot.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/home/di/featured_products_provider.dart';
import 'package:ecommerce_fe/features/home/domain/entities/product_entity.dart';
import 'package:ecommerce_fe/features/home/domain/repositories/catalog_query_repository.dart';
import 'package:ecommerce_fe/features/home/presentation/viewmodels/home_viewmodel.dart';
import 'package:ecommerce_fe/features/home/presentation/views/home_screen.dart';
import 'package:ecommerce_fe/features/home/presentation/widgets/neora_essentials_section.dart';
import 'package:ecommerce_fe/features/home/presentation/widgets/product_card_widget.dart';
import 'package:ecommerce_fe/features/search/di/catalog_search_providers.dart';
import 'package:ecommerce_fe/features/search/presentation/viewmodels/search_filter_viewmodel.dart';
import 'package:ecommerce_fe/features/search/presentation/widgets/neora_filter_sheet.dart';
import 'package:ecommerce_fe/features/shop/presentation/views/shop_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Storage implements SessionStorage {
  @override
  Future<String?> readRefresh() async => null;
  @override
  Future<void> writeRefresh(String? token) async {}
}

http.Response _json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, Object?> _product(String id) => {
  'id': id,
  'title': 'Sản phẩm $id',
  'category': 'Phụ kiện mới',
  'price': 350000,
  'availableSizes': ['M'],
  'colorNames': ['Đen'],
  'availableColors': ['#14120E'],
};

Map<String, Object?> _cart() => {
  'discount': 0,
  'shippingFee': 0,
  'items': [
    {
      'id': 'line-1',
      'product': _product('server'),
      'quantity': 1,
      'selectedSize': 'M',
      'selectedColor': 'Đen',
    },
  ],
};

Map<String, Object?> _wishlist() => {
  'items': [
    {'productId': 'server', 'product': _product('server'), 'available': true},
  ],
};

class _Catalog implements CatalogQueryRepository {
  Future<List<ProductEntity>> Function(String, String?)? search;
  int categoryCalls = 0;
  bool categoryError = false;
  @override
  Future<List<CatalogCategory>> getCategories() async {
    categoryCalls++;
    if (categoryError) throw const ApiException(503, 'offline');
    return const [CatalogCategory(name: 'Phụ kiện mới', productCount: 1)];
  }

  @override
  Future<List<ProductEntity>> searchProducts({
    String keyword = '',
    String? category,
  }) async => search == null
      ? [productFromApi(_product('server'))]
      : await search!(keyword, category);
}

class _Home extends HomeViewModel {
  @override
  HomeState build() =>
      HomeState(allProducts: MockProductRepository.mockCatalog);
}

Widget _app(ProviderContainer container, Widget home, {double scale = 1}) =>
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
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: home,
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final font in ['Inter', 'NotoSerif']) {
      await (FontLoader(
        font,
      )..addFont(rootBundle.load('assets/fonts/$font.ttf'))).load();
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'keyword/category parameters survive every page including Vietnamese and reserved characters',
    () async {
      final requests = <http.Request>[];
      final repository = RemoteProductRepository(
        ApiClient(
          storage: _Storage(),
          client: MockClient((request) async {
            requests.add(request);
            expect(request.url.path, '/api/v1/products');
            expect(request.url.queryParameters['keyword'], 'Áo & NÉORA + 100%');
            expect(request.url.queryParameters['category'], 'Phụ kiện mới');
            expect(request.url.queryParameters['size'], '100');
            final page = int.parse(request.url.queryParameters['page']!);
            return _json({
              'content': [_product('page-$page')],
              'totalPages': 2,
            });
          }),
        ),
      );
      final products = await repository.searchProducts(
        keyword: '  Áo & NÉORA + 100%  ',
        category: 'Phụ kiện mới',
      );
      expect(products.map((p) => p.id), ['page-0', 'page-1']);
      expect(requests.length, 2);
    },
  );

  test(
    'empty query omits keyword and category, categories use server names/counts',
    () async {
      final repository = RemoteProductRepository(
        ApiClient(
          storage: _Storage(),
          client: MockClient((request) async {
            if (request.url.path.endsWith('/categories')) {
              return _json([
                {'name': 'Phụ kiện mới', 'productCount': 7},
              ]);
            }
            expect(request.url.queryParameters.containsKey('keyword'), isFalse);
            expect(
              request.url.queryParameters.containsKey('category'),
              isFalse,
            );
            return _json({'content': [], 'totalPages': 0});
          }),
        ),
      );
      expect(await repository.searchProducts(keyword: '  '), isEmpty);
      final categories = await repository.getCategories();
      expect(categories.single.name, 'Phụ kiện mới');
      expect(categories.single.productCount, 7);
    },
  );

  test(
    'an error on a later search page fails instead of returning incomplete results',
    () async {
      final repository = RemoteProductRepository(
        ApiClient(
          storage: _Storage(),
          client: MockClient((request) async {
            return request.url.queryParameters['page'] == '0'
                ? _json({
                    'content': [_product('first')],
                    'totalPages': 2,
                  })
                : _json({'message': 'unavailable'}, 503);
          }),
        ),
      );
      await expectLater(
        repository.searchProducts(keyword: 'áo'),
        throwsA(isA<ApiException>()),
      );
    },
  );

  for (final kind in ['cart', 'wishlist']) {
    for (final outcome in ['success', 'failure', 'owner-change']) {
      test(
        '$kind bulk clear handles $outcome without a per-item delete',
        () async {
          final paths = <String>[];
          final cleared = Completer<http.Response>();
          final api = ApiClient(
            storage: _Storage(),
            client: MockClient((request) async {
              if (request.method == 'DELETE') {
                paths.add(request.url.path);
                return cleared.future;
              }
              return _json(kind == 'cart' ? _cart() : _wishlist());
            }),
          )..userId = 'owner-1';
          final cart = RemoteCartRepository(api);
          final wishlist = RemoteWishlistRepository(api);
          if (kind == 'cart') {
            await cart.refresh();
          } else {
            await wishlist.refresh();
          }
          final operation = kind == 'cart'
              ? cart.synchronize(const CartSnapshot())
              : wishlist.synchronize([]);
          final expectation = outcome == 'success'
              ? expectLater(operation, completes)
              : expectLater(operation, throwsA(isA<ApiException>()));
          await Future<void>.delayed(Duration.zero);
          if (outcome == 'owner-change') api.userId = 'owner-2';
          cleared.complete(
            outcome == 'failure'
                ? _json({'message': 'offline'}, 503)
                : http.Response('', 204),
          );
          await expectation;
          expect(paths, ['/api/v1/$kind']);
          expect(
            kind == 'cart'
                ? cart.load().items.length
                : wishlist.getItems().length,
            outcome == 'failure' ? 1 : 0,
          );
        },
      );
    }
  }

  test('cart clear is serialized before a following add', () async {
    final calls = <String>[];
    final clear = Completer<http.Response>();
    final api = ApiClient(
      storage: _Storage(),
      client: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.method == 'DELETE') return clear.future;
        return _json(_cart());
      }),
    );
    final cart = RemoteCartRepository(api);
    final initial = await cart.refresh();
    final clearing = cart.synchronize(const CartSnapshot());
    final adding = cart.synchronize(initial);
    await Future<void>.delayed(Duration.zero);
    expect(calls.where((c) => c.startsWith('POST')), isEmpty);
    clear.complete(http.Response('', 204));
    await clearing;
    expect((await adding).items.single.product.id, 'server');
    expect(calls, [
      'GET /api/v1/cart',
      'DELETE /api/v1/cart',
      'POST /api/v1/cart/items',
    ]);
  });

  testWidgets(
    'latest keyword wins over a late response and rapid typing is debounced',
    (tester) async {
      final old = Completer<List<ProductEntity>>();
      final latest = Completer<List<ProductEntity>>();
      final calls = <String>[];
      final catalog = _Catalog()
        ..search = (keyword, category) async {
          calls.add(keyword);
          return switch (keyword) {
            'old' => old.future,
            'latest' => latest.future,
            _ => [],
          };
        };
      final container = ProviderContainer(
        overrides: [catalogQueryRepositoryProvider.overrideWithValue(catalog)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container, const ShopScreen()));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'o');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'old');
      await tester.pump(const Duration(milliseconds: 301));
      await tester.pump();
      expect(calls, ['', 'old']);
      await tester.enterText(find.byType(TextField), 'latest');
      await tester.pump(const Duration(milliseconds: 301));
      await tester.pump();
      latest.complete([productFromApi(_product('latest'))]);
      await tester.pumpAndSettle();
      old.complete([productFromApi(_product('old'))]);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ProductCardWidget>(find.byType(ProductCardWidget))
            .product
            .id,
        'latest',
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final scale in [1.0, 1.5]) {
    testWidgets(
      'server categories, search error/retry and filter sheet at 320px scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var failed = true;
        final catalog = _Catalog()
          ..categoryError = true
          ..search = (keyword, category) async {
            if (failed) throw const ApiException(503, 'offline');
            return [productFromApi(_product('server'))];
          };
        final container = ProviderContainer(
          overrides: [
            catalogQueryRepositoryProvider.overrideWithValue(catalog),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          _app(container, const ShopScreen(), scale: scale),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ProductCardWidget), findsNothing);
        expect(
          find.text('Không tải được sản phẩm. Vui lòng thử lại.'),
          findsOneWidget,
        );
        failed = false;
        await tester.tap(find.text('Thử lại tìm kiếm'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductCardWidget), findsOneWidget);
        catalog.categoryError = false;
        await tester.tap(find.text('Không tải được danh mục. Thử lại'));
        await tester.pumpAndSettle();
        expect(find.text('Phụ kiện mới'), findsOneWidget);
        expect(catalog.categoryCalls, 2);
        await tester.tap(find.text('Phụ kiện mới'));
        await tester.pumpAndSettle();
        expect(
          container.read(searchFilterViewModelProvider).selectedCategory,
          'Phụ kiện mới',
        );
        await tester.pumpWidget(
          _app(
            container,
            const Scaffold(body: NeoraFilterSheet(totalMatching: 999)),
            scale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Áp dụng bộ lọc (1 sản phẩm)'), findsOneWidget);
        final filters = container.read(searchFilterViewModelProvider.notifier);
        filters.setPriceRange(const RangeValues(0, 200000));
        await tester.pumpAndSettle();
        expect(find.text('Áp dụng bộ lọc (0 sản phẩm)'), findsOneWidget);
        filters.setPriceRange(const RangeValues(0, 2000000));
        filters.toggleSize('S');
        await tester.pumpAndSettle();
        expect(find.text('Áp dụng bộ lọc (0 sản phẩm)'), findsOneWidget);
        filters.toggleSize('S');
        filters.toggleColor(Colors.red);
        await tester.pumpAndSettle();
        expect(find.text('Áp dụng bộ lọc (0 sản phẩm)'), findsOneWidget);
        filters.toggleColor(Colors.red);
        await tester.pumpAndSettle();
        expect(find.text('Áp dụng bộ lọc (1 sản phẩm)'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'Home uses the featured endpoint and retries with the actual catalog retained',
    (tester) async {
      var failed = true;
      final repository = RemoteProductRepository(
        ApiClient(
          storage: _Storage(),
          client: MockClient((request) async {
            expect(request.url.path, '/api/v1/products/featured');
            expect(request.url.queryParameters['size'], '8');
            return failed
                ? _json({'message': 'offline'}, 503)
                : _json([_product('featured')]);
          }),
        ),
      );
      final container = ProviderContainer(
        overrides: [
          productRepositoryProvider.overrideWithValue(repository),
          homeViewModelProvider.overrideWith(_Home.new),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container, HomeScreen(onOpenCart: () {})));
      await tester.pumpAndSettle();
      expect(container.read(featuredProductsProvider).hasError, isTrue);
      await tester.scrollUntilVisible(
        find.byType(NeoraEssentialsSection),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        tester
            .widget<NeoraEssentialsSection>(find.byType(NeoraEssentialsSection))
            .products,
        isNotEmpty,
      );
      failed = false;
      container.invalidate(featuredProductsProvider);
      await container.read(featuredProductsProvider.future);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<NeoraEssentialsSection>(find.byType(NeoraEssentialsSection))
            .products
            .single
            .id,
        'featured',
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
