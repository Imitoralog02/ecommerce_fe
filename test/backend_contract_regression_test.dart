import 'dart:async';
import 'dart:convert';

import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/api_models.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/address/di/address_providers.dart';
import 'package:ecommerce_fe/features/address/domain/entities/address_entity.dart';
import 'package:ecommerce_fe/features/address/domain/repositories/address_repository.dart';
import 'package:ecommerce_fe/features/cart/data/repositories/mock_cart_repository.dart';
import 'package:ecommerce_fe/features/cart/di/cart_providers.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_item_entity.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_snapshot.dart';
import 'package:ecommerce_fe/features/cart/presentation/viewmodels/cart_viewmodel.dart';
import 'package:ecommerce_fe/features/cart/presentation/views/cart_screen.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/checkout_quote.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/checkout_request.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/checkout_selection.dart';
import 'package:ecommerce_fe/features/checkout/presentation/viewmodels/checkout_viewmodel.dart';
import 'package:ecommerce_fe/features/home/domain/entities/product_entity.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_entity.dart';
import 'package:ecommerce_fe/features/wishlist/data/repositories/mock_wishlist_repository.dart';
import 'package:ecommerce_fe/features/wishlist/di/wishlist_providers.dart';
import 'package:ecommerce_fe/features/wishlist/presentation/views/wishlist_screen.dart';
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

http.Response _json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const _product = ProductEntity(
  id: 'p1',
  pieceNumber: '01',
  title: 'Áo thử',
  subCategory: '',
  category: 'Áo',
  price: 100000,
  composition: '',
  description: '',
  availableSizes: ['M'],
  colorNames: ['Đen'],
  imageType: '',
);
const _item = CartItemEntity(
  serverId: 'line-1',
  product: _product,
  selectedSize: 'M',
  selectedColor: 'Đen',
  revision: 7,
);
const _address = AddressEntity(
  id: 'a1',
  recipientName: 'Lan',
  phoneNumber: '0901234567',
  streetAddress: '1 Đường A',
  ward: '',
  district: '',
  city: 'Hà Nội',
);

Map<String, Object?> _productJson() => {
  'id': 'p1',
  'title': 'Áo thử',
  'price': 100000,
  'availableSizes': ['M'],
  'colorNames': ['Đen'],
};
Map<String, Object?> _cartJson({bool available = true, int? revision = 7}) => {
  'items': [
    {
      'id': 'line-1',
      'product': _productJson(),
      'selectedSize': 'M',
      'selectedColor': 'Đen',
      'quantity': 1,
      'available': available,
      'revision': ?revision,
    },
  ],
  'discount': 0,
  'shippingFee': 0,
};
CheckoutRequest _request({
  CartItemEntity item = _item,
  String? fingerprint = 'confirmed',
}) => CheckoutRequest(
  items: [item],
  address: _address,
  selection: const CheckoutSelection(
    shippingType: ShippingType.standard,
    paymentType: PaymentType.cashOnDelivery,
  ),
  quote: CheckoutQuote(
    subtotal: 100000,
    shippingFee: 0,
    discount: 0,
    total: 100000,
    fingerprint: fingerprint,
  ),
);

class _Addresses implements AddressRepository {
  @override
  AddressBookSnapshot load() =>
      const AddressBookSnapshot(addresses: [_address], selectedAddressId: 'a1');
  @override
  void save(AddressBookSnapshot value) {}
}

class _Cart extends RemoteCartRepository {
  _Cart(super.api);
  int refreshes = 0;
  CartSnapshot snapshot = const CartSnapshot(items: [_item]);
  @override
  CartSnapshot load() => snapshot;
  @override
  Future<CartSnapshot> refresh() async {
    refreshes++;
    return load();
  }
}

class _Checkout extends RemoteCheckoutRepository {
  _Checkout(super.api, super.cart);
  final requests = <CheckoutRequest>[];
  int quotes = 0;
  @override
  Future<OrderEntity?> recoverPendingOrder() async => null;
  @override
  Future<Map<String, dynamic>> quote(
    ShippingType shipping, {
    String? couponCode,
    List<String>? cartItemIds,
  }) async {
    quotes++;
    return {
      'subtotal': 100000,
      'shippingFee': 0,
      'discount': 0,
      'total': 100000,
      'quoteFingerprint': 'quote-$quotes',
    };
  }

  @override
  Future<OrderEntity> placeOrder(CheckoutRequest request) async {
    requests.add(request);
    throw ApiException(requests.length == 1 ? 409 : 503, 'Test response');
  }
}

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('vi'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: child,
);

void main() {
  test(
    'successful cart refresh clears a previous sync error before quoting',
    () async {
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          if (request.method == 'PUT') {
            return _json({'message': 'Cart changed'}, 409);
          }
          if (request.url.path.endsWith('/orders/quote')) {
            return _json({
              'subtotal': 100000,
              'shippingFee': 0,
              'discount': 0,
              'total': 100000,
              'quoteFingerprint': 'refreshed',
            });
          }
          return _json(_cartJson());
        }),
      );
      final cart = RemoteCartRepository(api);
      final initial = await cart.refresh();
      await expectLater(
        cart.synchronize(
          CartSnapshot(items: [initial.items.single.copyWith(quantity: 2)]),
        ),
        throwsA(isA<ApiException>()),
      );
      await expectLater(cart.settle(), throwsA(isA<ApiException>()));
      await cart.refresh();
      final quote = await RemoteCheckoutRepository(
        api,
        cart,
      ).quote(ShippingType.standard);
      expect(quote['quoteFingerprint'], 'refreshed');
    },
  );

  test(
    'cart keeps revision and availability, excludes unavailable rows from totals',
    () {
      final snapshot = cartFromApi(_cartJson(available: false));
      final row = snapshot.items.single;
      expect(row.revision, 7);
      expect(row.available, isFalse);
      expect(row.copyWith(quantity: 2).revision, 7);
      expect(row.copyWith(quantity: 2).available, isFalse);
      final state = CartState(items: [row]);
      expect(state.subtotal, 0);
      expect(state.totalItemCount, 0);
      expect(state.canCheckout, isFalse);
      expect(cartFromApi(_cartJson(revision: null)).items.single.revision, 0);
    },
  );

  test(
    'wishlist retains unavailable IDs, deletes them and preserves data on network error',
    () async {
      var removed = false;
      var offline = false;
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          if (offline) throw http.ClientException('offline');
          if (request.method == 'DELETE') {
            expect(request.url.path, '/api/v1/wishlist/items/retired');
            removed = true;
          }
          return _json({
            'items': [
              if (!removed)
                {'productId': 'retired', 'product': null, 'available': false},
              {'productId': 'p1', 'product': _productJson(), 'available': true},
            ],
          });
        }),
      );
      final repository = RemoteWishlistRepository(api);
      final rows = await repository.refresh();
      expect(rows.map((row) => row.id), ['retired', 'p1']);
      expect(rows.first.isAvailable, isFalse);
      expect(rows.last.isAvailable, isTrue);
      await repository.synchronize([rows.last]);
      expect(repository.getItems().single.id, 'p1');
      offline = true;
      await expectLater(repository.refresh(), throwsA(isA<ApiException>()));
      expect(repository.getItems().single.isAvailable, isTrue);
    },
  );

  test(
    'order sends displayed fingerprint and exact item revision without requesting a new quote',
    () async {
      final requests = <http.Request>[];
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          requests.add(request);
          expect(request.url.path, '/api/v1/orders');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['quoteFingerprint'], 'displayed-price');
          expect(body['cartItemIds'], ['line-1']);
          expect(body['expectedCartItems'], [
            {'id': 'line-1', 'quantity': 1, 'revision': 7},
          ]);
          expect(request.headers['idempotency-key'], isNotEmpty);
          return _json({'message': 'Báo giá đã thay đổi'}, 409);
        }),
      )..userId = 'u1';
      final repository = RemoteCheckoutRepository(
        api,
        RemoteCartRepository(api),
      );
      await expectLater(
        repository.placeOrder(_request(fingerprint: 'displayed-price')),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 409)),
      );
      expect(requests, hasLength(1));
    },
  );

  test(
    'repository refuses missing fingerprint or unavailable items before posting',
    () async {
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          fail('Must not call the server');
        }),
      )..userId = 'u1';
      final repository = RemoteCheckoutRepository(
        api,
        RemoteCartRepository(api),
      );
      await expectLater(
        repository.placeOrder(_request(fingerprint: null)),
        throwsA(isA<ApiException>()),
      );
      await expectLater(
        repository.placeOrder(_request(item: _item.copyWith(available: false))),
        throwsA(isA<ApiException>()),
      );
    },
  );

  test(
    '409 refreshes quote and cart but waits for another explicit confirmation',
    () async {
      final api = ApiClient(storage: _Storage())..userId = 'u1';
      final cart = _Cart(api);
      final checkout = _Checkout(api, cart);
      final container = ProviderContainer(
        overrides: [
          cartRepositoryProvider.overrideWithValue(cart),
          addressRepositoryProvider.overrideWithValue(_Addresses()),
          checkoutRepositoryProvider.overrideWithValue(checkout),
        ],
      );
      addTearDown(container.dispose);
      final vm = container.read(checkoutViewModelProvider.notifier);
      await vm.refreshQuote();
      expect(await vm.placeOrder(), isNull);
      expect(checkout.requests, hasLength(1));
      expect(checkout.requests.single.quote.fingerprint, 'quote-1');
      expect(
        container.read(checkoutViewModelProvider).serverQuote?.fingerprint,
        'quote-2',
      );
      expect(
        container.read(checkoutViewModelProvider).errorMessage,
        contains('xác nhận'),
      );
      await vm.placeOrder();
      expect(checkout.requests, hasLength(2));
      expect(checkout.requests.last.quote.fingerprint, 'quote-2');
    },
  );

  test(
    'fresh unavailable cart prevents posting and updates the visible cart',
    () async {
      final api = ApiClient(storage: _Storage())..userId = 'u1';
      final cart = _Cart(api);
      final checkout = _Checkout(api, cart);
      final container = ProviderContainer(
        overrides: [
          cartRepositoryProvider.overrideWithValue(cart),
          addressRepositoryProvider.overrideWithValue(_Addresses()),
          checkoutRepositoryProvider.overrideWithValue(checkout),
        ],
      );
      addTearDown(container.dispose);
      container.read(cartViewModelProvider);
      final vm = container.read(checkoutViewModelProvider.notifier);
      await vm.refreshQuote();
      cart.snapshot = CartSnapshot(items: [_item.copyWith(available: false)]);
      expect(await vm.placeOrder(), isNull);
      expect(checkout.requests, isEmpty);
      expect(container.read(cartViewModelProvider).canCheckout, isFalse);
      expect(
        container.read(checkoutViewModelProvider).errorMessage,
        contains('không còn bán'),
      );
    },
  );

  test('late quote response cannot overwrite a newer quote', () async {
    final pending = <Completer<http.Response>>[];
    final api = ApiClient(
      storage: _Storage(),
      client: MockClient((request) {
        final completer = Completer<http.Response>();
        pending.add(completer);
        return completer.future;
      }),
    );
    final checkout = RemoteCheckoutRepository(api, RemoteCartRepository(api));
    final container = ProviderContainer(
      overrides: [checkoutRepositoryProvider.overrideWithValue(checkout)],
    );
    addTearDown(container.dispose);
    final vm = container.read(checkoutViewModelProvider.notifier);
    container
        .read(cartViewModelProvider.notifier)
        .acceptServerSnapshot(const CartSnapshot(items: [_item]));
    final oldRequest = vm.refreshQuote();
    final newRequest = vm.refreshQuote();
    await Future<void>.delayed(Duration.zero);
    pending[1].complete(
      _json({
        'subtotal': 2,
        'shippingFee': 0,
        'discount': 0,
        'total': 2,
        'quoteFingerprint': 'new',
      }),
    );
    await newRequest;
    pending[0].complete(
      _json({
        'subtotal': 1,
        'shippingFee': 0,
        'discount': 0,
        'total': 1,
        'quoteFingerprint': 'old',
      }),
    );
    await oldRequest;
    expect(
      container.read(checkoutViewModelProvider).serverQuote?.fingerprint,
      'new',
    );
    expect(container.read(checkoutViewModelProvider).isQuoting, isFalse);
  });

  test('checkout quotes only checked cart lines', () async {
    final api = ApiClient(
      storage: _Storage(),
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/orders/quote');
        expect((jsonDecode(request.body) as Map)['cartItemIds'], ['line-1']);
        return _json({
          'subtotal': 100000,
          'shippingFee': 0,
          'discount': 0,
          'total': 100000,
          'quoteFingerprint': 'selected',
        });
      }),
    );
    final repository = MockCartRepository()
      ..save(
        CartSnapshot(
          items: [
            _item,
            _item.copyWith(serverId: 'line-2', selectedSize: 'L'),
          ],
        ),
      );
    final container = ProviderContainer(
      overrides: [
        cartRepositoryProvider.overrideWithValue(repository),
        checkoutRepositoryProvider.overrideWithValue(
          RemoteCheckoutRepository(api, RemoteCartRepository(api)),
        ),
      ],
    );
    addTearDown(container.dispose);
    final cart = container.read(cartViewModelProvider.notifier);
    cart.selectAll(false);
    cart.selectItem(container.read(cartViewModelProvider).items.first, true);
    await container.read(checkoutViewModelProvider.notifier).refreshQuote();
    expect(
      container.read(checkoutViewModelProvider).serverQuote?.fingerprint,
      'selected',
    );
  });

  test('quote cannot be submitted while a refresh is pending', () async {
    final pending = Completer<http.Response>();
    final api = ApiClient(
      storage: _Storage(),
      client: MockClient((request) => pending.future),
    )..userId = 'u1';
    final checkout = RemoteCheckoutRepository(api, RemoteCartRepository(api));
    final container = ProviderContainer(
      overrides: [checkoutRepositoryProvider.overrideWithValue(checkout)],
    );
    addTearDown(container.dispose);
    final vm = container.read(checkoutViewModelProvider.notifier);
    container
        .read(cartViewModelProvider.notifier)
        .acceptServerSnapshot(const CartSnapshot(items: [_item]));
    final refresh = vm.refreshQuote();
    expect(container.read(checkoutViewModelProvider).isQuoting, isTrue);
    expect(await vm.placeOrder(), isNull);
    pending.complete(
      _json({
        'subtotal': 1,
        'shippingFee': 0,
        'discount': 0,
        'total': 1,
        'quoteFingerprint': 'fresh',
      }),
    );
    await refresh;
    expect(container.read(checkoutViewModelProvider).isQuoting, isFalse);
  });

  testWidgets('unavailable wishlist item has removal but no purchase action', (
    tester,
  ) async {
    final repository = MockWishlistRepository([
      _product.copyWith(isFavorite: true, isAvailable: false),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [wishlistRepositoryProvider.overrideWithValue(repository)],
        child: _app(const WishlistScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sản phẩm không còn bán'), findsOneWidget);
    expect(find.byIcon(Icons.shopping_bag_outlined), findsNothing);
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();
    expect(repository.getItems(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'unavailable cart item disables checkout, can be removed and is not counted',
    (tester) async {
      final repository = MockCartRepository()
        ..save(CartSnapshot(items: [_item.copyWith(available: false)]));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [cartRepositoryProvider.overrideWithValue(repository)],
          child: _app(const CartScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final cta = find.byKey(const ValueKey('cart-checkout'));
      expect(tester.widget<ElevatedButton>(cta).onPressed, isNull);
      final context = tester.element(find.byType(CartScreen));
      final container = ProviderScope.containerOf(context);
      container.read(cartViewModelProvider.notifier).incrementQuantity(0);
      expect(container.read(cartViewModelProvider).items.single.quantity, 1);
      expect(container.read(cartViewModelProvider).subtotal, 0);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 1500));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Xóa sản phẩm').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('Xóa sản phẩm').hitTestable());
      await tester.pumpAndSettle();
      expect(repository.load().items, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
