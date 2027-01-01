import 'dart:async';
import 'dart:convert';

import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/api_models.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/features/address/domain/entities/address_entity.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_item_entity.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/checkout_quote.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/checkout_request.dart';
import 'package:ecommerce_fe/features/checkout/domain/entities/checkout_selection.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_entity.dart';
import 'package:ecommerce_fe/features/payment_methods/data/online_payment_repository.dart';
import 'package:ecommerce_fe/features/payment_methods/data/payment_attempt_store.dart';
import 'package:ecommerce_fe/features/payment_methods/di/online_payment_providers.dart';
import 'package:ecommerce_fe/features/payment_methods/domain/entities/online_payment.dart';
import 'package:ecommerce_fe/features/payment_methods/presentation/viewmodels/online_payment_viewmodel.dart';
import 'package:ecommerce_fe/features/payment_methods/presentation/views/online_payment_screen.dart';
import 'package:ecommerce_fe/features/payment_methods/presentation/widgets/online_payment_option.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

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

class _Gateway {
  _Gateway() {
    api = ApiClient(
      baseUrl: 'https://api.example/api/v1',
      storage: _Storage(),
      client: MockClient(handle),
    );
    repository = OnlinePaymentRepository(api, store);
  }
  late final ApiClient api;
  late final OnlinePaymentRepository repository;
  final store = MemoryPaymentAttemptStore();
  final requests = <http.Request>[];
  final keys = <String>[];
  bool enabled = true;
  String paymentType = 'SEPAY';
  Map<String, Object>? methodsResponse;
  String owner = 'owner-a';
  String orderStatus = 'PENDING',
      inventory = 'RESERVED',
      attemptStatus = 'PENDING';
  String currency = 'VND';
  double amount = 100000;
  DateTime created = DateTime.now().toUtc();
  List<Map<String, Object>> refunds = [];
  int checkoutStatus = 200;
  Completer<void>? pauseStatus;
  String? checkoutUrl;

  Map<String, Object> get order => {
    'id': 'online-order',
    'createdAt': created.toIso8601String(),
    'status': orderStatus,
    'inventoryState': inventory,
    'paymentType': paymentType,
    'shippingType': 'STANDARD',
    'subtotal': 100000,
    'shippingFee': 0,
    'discount': 0,
    'total': 100000,
    'items': <Object>[],
  };

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    if (path.endsWith('/auth/login')) {
      return _json({
        'accessToken': 'fixture-only',
        'refreshToken': 'fixture-refresh',
        'user': {'id': owner},
      });
    }
    if (path.endsWith('/payments/methods')) {
      return _json(
        methodsResponse ??
            {
              'cod': true,
              'sepay': enabled,
              'sepaySandbox': false,
              'sepayEnvironment': 'production',
            },
      );
    }
    if (path.endsWith('/payments/orders/online-order/checkout')) {
      keys.add(request.headers['Idempotency-Key']!);
      if (checkoutStatus != 200) {
        return _json({'message': 'unavailable'}, checkoutStatus);
      }
      return _json({
        'attemptId': 'attempt-1',
        'invoice': 'pay_fixture',
        'checkoutUrl':
            checkoutUrl ??
            'https://checkout.example/api/v1/payments/sepay/checkouts/${'a' * 64}',
        'expiresAt': created.add(const Duration(minutes: 15)).toIso8601String(),
      });
    }
    if (path.endsWith('/payments/orders/online-order')) {
      await pauseStatus?.future;
      return _json({
        'orderId': 'online-order',
        'attempts': [
          {
            'id': 'attempt-1',
            'invoice': 'pay_fixture',
            'status': attemptStatus,
            'amount': amount,
            'currency': currency,
            'expires_at': created
                .add(const Duration(minutes: 15))
                .toIso8601String(),
          },
        ],
        'refunds': refunds,
      });
    }
    if (path.endsWith('/orders') && request.method == 'POST' ||
        path.endsWith('/orders/online-order')) {
      return _json(order);
    }
    throw StateError('Unexpected request path: $path');
  }

  Future<void> login() => api.authenticate('/auth/login', {});
}

ProviderContainer _container(_Gateway gateway, {PaymentBrowser? browser}) =>
    ProviderContainer(
      overrides: [
        onlinePaymentRepositoryProvider.overrideWithValue(gateway.repository),
        paymentBrowserProvider.overrideWithValue(browser ?? (_) async => true),
      ],
    );

Future<void> _ready(ProviderContainer container, String id) async {
  for (var i = 0; i < 30; i++) {
    await Future<void>.delayed(Duration.zero);
    final value = container.read(onlinePaymentViewModelProvider(id));
    if (!value.loading && (value.snapshot != null || value.error != null)) {
      return;
    }
  }
  throw StateError('ViewModel did not settle');
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('methods follow backend readiness and are public', () async {
    final gateway = _Gateway()..enabled = false;
    final methods = await gateway.repository.methods();
    expect(methods.cod, isTrue);
    expect(methods.productionAvailable, isFalse);
    expect(methods.sepaySandbox, isFalse);
    expect(
      gateway.requests.single.headers.containsKey('Authorization'),
      isFalse,
    );
    gateway.enabled = true;
    expect((await gateway.repository.methods()).productionAvailable, isTrue);
  });

  test(
    'sandbox, legacy and conflicting readiness never enable a production charge',
    () async {
      final gateway = _Gateway();
      await gateway.login();
      for (final methods in <Map<String, Object>>[
        {'cod': true, 'sepaySandbox': true},
        {'cod': true, 'sepay': true, 'sepaySandbox': false},
        {
          'cod': true,
          'sepay': true,
          'sepaySandbox': false,
          'sepayEnvironment': 'sandbox',
        },
        {
          'cod': true,
          'sepay': true,
          'sepaySandbox': true,
          'sepayEnvironment': 'production',
        },
      ]) {
        gateway.methodsResponse = methods;
        final snapshot = await gateway.repository.snapshot('online-order');
        expect(snapshot.methods.productionAvailable, isFalse);
        expect(snapshot.canPay(DateTime.now()), isFalse);
        final container = _container(gateway);
        final provider = onlinePaymentViewModelProvider('online-order');
        final subscription = container.listen(provider, (_, _) {});
        await _ready(container, 'online-order');
        await container.read(provider.notifier).pay();
        subscription.close();
        container.dispose();
      }
      expect(gateway.keys, isEmpty);
    },
  );

  test('malformed production readiness is rejected', () async {
    final gateway = _Gateway();
    for (final methods in <Map<String, Object>>[
      {'cod': true, 'sepay': 'true', 'sepaySandbox': false},
      {
        'cod': true,
        'sepay': true,
        'sepaySandbox': false,
        'sepayEnvironment': 'unknown',
      },
    ]) {
      gateway.methodsResponse = methods;
      await expectLater(
        gateway.repository.methods(),
        throwsA(isA<ApiException>()),
      );
    }
  });

  test(
    'historical sandbox orders remain readable but cannot start payment',
    () async {
      final gateway = _Gateway()..paymentType = 'SEPAY_SANDBOX';
      await gateway.login();
      final snapshot = await gateway.repository.snapshot('online-order');
      expect(snapshot.order.isOnlinePayment, isTrue);
      expect(snapshot.order.paymentType, 'SEPAY_SANDBOX');
      expect(snapshot.order.paymentMethod, 'SePay Sandbox (thử nghiệm)');
      expect(snapshot.canPay(DateTime.now()), isFalse);
      final container = _container(gateway);
      final provider = onlinePaymentViewModelProvider('online-order');
      final subscription = container.listen(provider, (_, _) {});
      await _ready(container, 'online-order');
      await container.read(provider.notifier).pay();
      expect(gateway.keys, isEmpty);
      subscription.close();
      container.dispose();
    },
  );

  test(
    'production readiness is checked again before opening payment',
    () async {
      final gateway = _Gateway();
      await gateway.login();
      var launched = false;
      final container = _container(
        gateway,
        browser: (_) async {
          launched = true;
          return true;
        },
      );
      final provider = onlinePaymentViewModelProvider('online-order');
      final subscription = container.listen(provider, (_, _) {});
      await _ready(container, 'online-order');
      expect(container.read(provider).snapshot!.canPay(DateTime.now()), isTrue);
      gateway.enabled = false;
      await container.read(provider.notifier).pay();
      expect(launched, isFalse);
      expect(gateway.keys, isEmpty);
      subscription.close();
      container.dispose();
    },
  );

  test(
    'order mapping retains online method and inventory state across copy',
    () {
      final order = orderFromApi(_Gateway().order);
      expect(order.isOnlinePayment, isTrue);
      expect(order.paymentMethod, 'Thanh toán online qua SePay');
      expect(
        order.copyWith(status: OrderStatus.processing).inventoryState,
        'RESERVED',
      );
      expect(
        order.copyWith(status: OrderStatus.processing).isOnlinePayment,
        isTrue,
      );
    },
  );

  test(
    'attempt UUID persists per owner/order across restart and concurrent clicks',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final store = PreferencesPaymentAttemptStore(preferences);
      final keys = await Future.wait([
        store.keyFor('a', 'order'),
        store.keyFor('a', 'order'),
      ]);
      expect(keys.toSet(), hasLength(1));
      expect(Uuid.isValidUUID(fromString: keys.first), isTrue);
      expect(
        await PreferencesPaymentAttemptStore(preferences).keyFor('a', 'order'),
        keys.first,
      );
      expect(await store.keyFor('b', 'order'), isNot(keys.first));
      expect(await store.keyFor('a', 'other-order'), isNot(keys.first));
    },
  );

  test(
    'checkout retry reuses UUID and never submits price or browser result',
    () async {
      final gateway = _Gateway();
      await gateway.login();
      gateway.checkoutStatus = 503;
      await expectLater(
        gateway.repository.checkout('online-order'),
        throwsA(isA<ApiException>()),
      );
      gateway.checkoutStatus = 200;
      final result = await gateway.repository.checkout('online-order');
      expect(result.url.scheme, 'https');
      expect(gateway.keys.toSet(), hasLength(1));
      expect(Uuid.isValidUUID(fromString: gateway.keys.first), isTrue);
      final request = gateway.requests.last;
      expect(jsonDecode(request.body), isEmpty);
      expect(request.url.query, isEmpty);
    },
  );

  test('checkout rejects unsafe or unrelated URLs', () async {
    final gateway = _Gateway();
    await gateway.login();
    for (final url in [
      'http://checkout.example/api/v1/payments/sepay/checkouts/${'a' * 64}',
      'javascript:alert(1)',
      'https://checkout.example/other',
      'https://user:password@checkout.example/api/v1/payments/sepay/checkouts/${'a' * 64}',
      'https://checkout.example/api/v1/payments/sepay/checkouts/${'a' * 64}?success=true',
    ]) {
      gateway.checkoutUrl = url;
      await expectLater(
        gateway.repository.checkout('online-order'),
        throwsA(isA<ApiException>()),
      );
    }
  });

  test(
    'unpaid, unreserved, expired and disabled states cannot launch payment',
    () async {
      final gateway = _Gateway();
      await gateway.login();
      var result = await gateway.repository.snapshot('online-order');
      expect(result.canPay(DateTime.now()), isTrue);
      expect(result.payment.paid(result.order), isFalse);
      gateway.inventory = 'PENDING';
      result = await gateway.repository.snapshot('online-order');
      expect(result.label(DateTime.now()), 'Đang chờ giữ hàng');
      expect(result.canPay(DateTime.now()), isFalse);
      gateway.inventory = 'RESERVED';
      gateway.enabled = false;
      expect(
        (await gateway.repository.snapshot(
          'online-order',
        )).canPay(DateTime.now()),
        isFalse,
      );
      gateway.enabled = true;
      gateway.created = DateTime.now().subtract(const Duration(minutes: 16));
      result = await gateway.repository.snapshot('online-order');
      expect(result.canPay(DateTime.now()), isFalse);
      expect(result.label(DateTime.now()), 'Đã hết thời gian thanh toán');
    },
  );

  test(
    'paid requires matching backend amount/currency, then handles refund review separately',
    () async {
      final gateway = _Gateway()..attemptStatus = 'SUCCEEDED';
      await gateway.login();
      var result = await gateway.repository.snapshot('online-order');
      expect(result.payment.paid(result.order), isTrue);
      expect(result.label(DateTime.now()), contains('chờ xác nhận đơn'));
      gateway.amount = 1;
      result = await gateway.repository.snapshot('online-order');
      expect(result.payment.paid(result.order), isFalse);
      expect(result.canPay(DateTime.now()), isFalse);
      gateway.amount = 100000;
      gateway.currency = 'USD';
      result = await gateway.repository.snapshot('online-order');
      expect(result.payment.paid(result.order), isFalse);
      gateway.currency = 'VND';
      gateway.orderStatus = 'CANCELLED';
      gateway.refunds = [
        {'status': 'REVIEW_REQUIRED'},
      ];
      result = await gateway.repository.snapshot('online-order');
      expect(result.label(DateTime.now()), 'Đang chờ rà soát hoàn tiền');
      expect(result.payment.refunded, isFalse);
      gateway.refunds = [
        {'status': 'REFUNDED'},
      ];
      result = await gateway.repository.snapshot('online-order');
      expect(result.label(DateTime.now()), 'Đã ghi nhận hoàn tiền');
    },
  );

  test(
    'opening browser does not mark paid and duplicate taps create one request',
    () async {
      final gateway = _Gateway();
      await gateway.login();
      final browser = Completer<bool>();
      final urls = <Uri>[];
      final container = _container(
        gateway,
        browser: (url) {
          urls.add(url);
          return browser.future;
        },
      );
      addTearDown(container.dispose);
      final provider = onlinePaymentViewModelProvider('online-order');
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      await _ready(container, 'online-order');
      final first = container.read(provider.notifier).pay();
      final second = container.read(provider.notifier).pay();
      for (var i = 0; i < 20 && urls.isEmpty; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(gateway.keys, hasLength(1));
      expect(urls, hasLength(1));
      browser.complete(true);
      await Future.wait([first, second]);
      expect(
        container.read(provider).snapshot!.label(DateTime.now()),
        'Chờ thanh toán',
      );
      expect(
        gateway.requests.where(
          (r) =>
              r.method == 'POST' &&
              !r.url.path.endsWith('/checkout') &&
              !r.url.path.endsWith('/login'),
        ),
        isEmpty,
      );
    },
  );

  test(
    'readiness changed at click stops checkout without fallback success',
    () async {
      final gateway = _Gateway();
      await gateway.login();
      var launched = false;
      final container = _container(
        gateway,
        browser: (_) async {
          launched = true;
          return true;
        },
      );
      addTearDown(container.dispose);
      final provider = onlinePaymentViewModelProvider('online-order');
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      await _ready(container, 'online-order');
      gateway.enabled = false;
      await container.read(provider.notifier).pay();
      expect(gateway.keys, isEmpty);
      expect(launched, isFalse);
    },
  );

  test(
    'browser launch failure keeps the same attempt for a later explicit retry',
    () async {
      final gateway = _Gateway();
      await gateway.login();
      var calls = 0;
      final container = _container(gateway, browser: (_) async => ++calls > 1);
      addTearDown(container.dispose);
      final provider = onlinePaymentViewModelProvider('online-order');
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      await _ready(container, 'online-order');
      await container.read(provider.notifier).pay();
      expect(
        container.read(provider).error,
        contains('Không mở được trình duyệt'),
      );
      await container.read(provider.notifier).pay();
      expect(gateway.keys, hasLength(2));
      expect(gateway.keys.toSet(), hasLength(1));
      expect(
        container
            .read(provider)
            .snapshot!
            .payment
            .paid(container.read(provider).snapshot!.order),
        isFalse,
      );
    },
  );

  test(
    'account replacement while refreshing drops all previous payment evidence',
    () async {
      final gateway = _Gateway();
      await gateway.login();
      final container = _container(gateway);
      addTearDown(container.dispose);
      final provider = onlinePaymentViewModelProvider('online-order');
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      await _ready(container, 'online-order');
      gateway.pauseStatus = Completer<void>();
      final future = container.read(provider.notifier).refresh();
      for (var i = 0; i < 10; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      gateway.owner = 'owner-b';
      await gateway.login();
      gateway.pauseStatus!.complete();
      await future;
      expect(container.read(provider).snapshot, isNull);
      expect(container.read(provider).error, contains('Phiên đăng nhập'));
    },
  );

  test(
    'logout while provider status is pending discards response and does not launch',
    () async {
      final gateway = _Gateway();
      await gateway.login();
      var launched = false;
      final container = _container(
        gateway,
        browser: (_) async {
          launched = true;
          return true;
        },
      );
      addTearDown(container.dispose);
      final provider = onlinePaymentViewModelProvider('online-order');
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      await _ready(container, 'online-order');
      gateway.pauseStatus = Completer<void>();
      final future = container.read(provider.notifier).pay();
      for (var i = 0; i < 10; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      await gateway.api.clearSession();
      gateway.pauseStatus!.complete();
      await future;
      expect(container.read(provider).snapshot, isNull);
      expect(gateway.keys, isEmpty);
      expect(launched, isFalse);
    },
  );

  test(
    'online create order sends SEPAY, keeps selected server IDs and unpaid cart',
    () async {
      final gateway = _Gateway();
      await gateway.login();
      final cart = RemoteCartRepository(gateway.api);
      final repository = RemoteCheckoutRepository(gateway.api, cart);
      final product = MockProductRepository.mockCatalog.first;
      final order = await repository.placeOrder(
        CheckoutRequest(
          items: [
            CartItemEntity(
              serverId: 'line-1',
              product: product,
              selectedSize: 'M',
              selectedColor: 'Kem',
              quantity: 1,
              revision: 7,
            ),
          ],
          address: const AddressEntity(
            id: 'a',
            recipientName: 'QA',
            phoneNumber: '0900000000',
            streetAddress: 'QA address',
            ward: '',
            district: '',
            city: '',
          ),
          selection: const CheckoutSelection(
            shippingType: ShippingType.standard,
            paymentType: PaymentType.sepay,
          ),
          quote: const CheckoutQuote(
            subtotal: 100000,
            shippingFee: 0,
            discount: 0,
            total: 100000,
            fingerprint: 'server-quote',
          ),
        ),
      );
      expect(order.isOnlinePayment, isTrue);
      expect(order.status, OrderStatus.pendingConfirmation);
      final create = gateway.requests.singleWhere(
        (r) => r.method == 'POST' && r.url.path.endsWith('/orders'),
      );
      final body = jsonDecode(create.body) as Map;
      expect(body['paymentType'], 'SEPAY');
      expect(body['cartItemIds'], ['line-1']);
      expect(body['expectedCartItems'], [
        {'id': 'line-1', 'quantity': 1, 'revision': 7},
      ]);
      expect(
        gateway.requests.where((r) => r.url.path.contains('/cart')),
        isEmpty,
      );
    },
  );

  for (final config in [
    (width: 390.0, scale: 1.0),
    (width: 320.0, scale: 2.0),
  ]) {
    testWidgets('online payment state layout ${config.width}', (tester) async {
      final gateway = _Gateway();
      await gateway.login();
      final container = _container(gateway);
      tester.view.physicalSize = Size(config.width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(config.scale)),
              child: child!,
            ),
            home: const OnlinePaymentScreen(orderId: 'online-order'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chờ thanh toán'), findsOneWidget);
      expect(find.byKey(const ValueKey('open-sepay-checkout')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    });
  }

  testWidgets(
    'resuming checks backend confirmation without opening another checkout',
    (tester) async {
      final gateway = _Gateway();
      await gateway.login();
      var browserCalls = 0;
      final container = _container(
        gateway,
        browser: (_) async {
          browserCalls++;
          return true;
        },
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const OnlinePaymentScreen(orderId: 'online-order'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chờ thanh toán'), findsOneWidget);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      gateway.attemptStatus = 'SUCCEEDED';
      gateway.orderStatus = 'CONFIRMED';
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(find.text('Thanh toán đã được xác minh'), findsOneWidget);
      expect(find.byKey(const ValueKey('open-sepay-checkout')), findsNothing);
      expect(gateway.keys, isEmpty);
      expect(browserCalls, 0);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    },
  );

  testWidgets('disabled option is visible and cannot be selected', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        availablePaymentMethodsProvider.overrideWith(
          (ref) async =>
              const AvailablePaymentMethods(cod: true, sepaySandbox: false),
        ),
      ],
    );
    var clicked = false;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: OnlinePaymentOption(onSelected: () => clicked = true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sepay-payment-option')));
    expect(clicked, isFalse);
    expect(
      find.textContaining('Thanh toán online chưa sẵn sàng'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });
}
