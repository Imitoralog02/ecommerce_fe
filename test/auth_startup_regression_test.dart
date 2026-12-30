import 'dart:async';
import 'dart:convert';

import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:ecommerce_fe/features/cart/di/cart_providers.dart';
import 'package:ecommerce_fe/features/cart/domain/entities/cart_snapshot.dart';
import 'package:ecommerce_fe/features/navigation/presentation/views/main_nav_screen.dart';
import 'package:ecommerce_fe/features/settings/presentation/viewmodels/settings_viewmodel.dart';
import 'package:ecommerce_fe/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Storage implements SessionStorage {
  _Storage([this.token]);
  String? token;
  int writes = 0;
  bool unavailable = false;
  @override
  Future<String?> readRefresh() async {
    if (unavailable) throw StateError('Storage unavailable');
    return token;
  }

  @override
  Future<void> writeRefresh(String? value) async {
    writes++;
    if (unavailable) throw StateError('Storage unavailable');
    token = value;
  }
}

class _DelayedReadStorage extends _Storage {
  final read = Completer<String?>();
  @override
  Future<String?> readRefresh() => read.future;
}

class _DelayedWriteStorage extends _Storage {
  _DelayedWriteStorage() : super('saved');
  final gate = Completer<void>();
  @override
  Future<void> writeRefresh(String? value) async {
    if (value != null) await gate.future;
    await super.writeRefresh(value);
  }
}

class _CartSpy extends RemoteCartRepository {
  _CartSpy(super.api);
  int refreshes = 0;
  @override
  Future<CartSnapshot> refresh() async {
    refreshes++;
    return const CartSnapshot();
  }
}

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
Map<String, Object> _tokens(String owner) => {
  'accessToken': '$owner-access',
  'refreshToken': '$owner-refresh',
  'user': {'id': owner},
};
Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  test(
    'created account succeeds before cleanup and never writes its tokens',
    () async {
      final cleanup = Completer<http.Response>();
      final storage = _Storage()..unavailable = true;
      var cleanups = 0;
      final api = ApiClient(
        storage: storage,
        client: MockClient((request) async {
          if (request.url.path.endsWith('/auth/register')) {
            return _json(_tokens('created'), 201);
          }
          expect(request.url.path, '/api/v1/auth/logout');
          expect(jsonDecode(request.body), {'refreshToken': 'created-refresh'});
          cleanups++;
          return cleanup.future;
        }),
      );
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(RemoteAuthRepository(api)),
        ],
      );
      addTearDown(container.dispose);
      final vm = container.read(authViewModelProvider.notifier)
        ..switchTab(AuthTab.register)
        ..updateFullName('Nguyễn Lan')
        ..updateEmail('lan@example.test')
        ..updatePassword('Password123')
        ..updateConfirmPassword('Password123');
      expect(await vm.submit().timeout(const Duration(seconds: 1)), isTrue);
      await _tick();
      expect(cleanups, 1);
      expect(cleanup.isCompleted, isFalse);
      expect(storage.writes, 0);
      expect(api.isAuthenticated, isFalse);
      expect(api.userId, isNull);
      expect(
        container.read(authViewModelProvider).successCode,
        AuthSuccessCode.registrationComplete,
      );
      expect(container.read(authViewModelProvider).currentTab, AuthTab.login);
      cleanup.complete(_json({'message': 'upstream unavailable'}, 503));
      await _tick();
      expect(container.read(authViewModelProvider).errorCode, isNull);
      expect(container.read(authViewModelProvider).isLoading, isFalse);
    },
  );

  test(
    'real registration failure propagates and does not run cleanup',
    () async {
      var requests = 0;
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          requests++;
          expect(request.url.path, '/api/v1/auth/register');
          return _json({'message': 'Email đã được sử dụng'}, 409);
        }),
      );
      await expectLater(
        RemoteAuthRepository(api).register(
          fullName: 'Lan',
          email: 'lan@example.test',
          password: 'Password123',
        ),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 409)),
      );
      expect(requests, 1);
    },
  );

  test('cleanup failure cannot clear a subsequent login', () async {
    final cleanup = Completer<http.Response>();
    final storage = _Storage();
    final api = ApiClient(
      storage: storage,
      client: MockClient((request) async {
        if (request.url.path.endsWith('/register')) {
          return _json(_tokens('created'), 201);
        }
        if (request.url.path.endsWith('/logout')) return cleanup.future;
        return _json(_tokens('signed-in'));
      }),
    );
    await RemoteAuthRepository(api).register(
      fullName: 'Lan',
      email: 'lan@example.test',
      password: 'Password123',
    );
    await api.authenticate('/auth/login', {});
    cleanup.complete(_json({'message': 'down'}, 503));
    await _tick();
    expect(api.userId, 'signed-in');
    expect(api.isAuthenticated, isTrue);
    expect(storage.token, 'signed-in-refresh');
  });

  test('concurrent restoration shares one refresh request', () async {
    final response = Completer<http.Response>();
    var calls = 0;
    final api = ApiClient(
      storage: _Storage('saved'),
      client: MockClient((_) {
        calls++;
        return response.future;
      }),
    );
    final first = api.restoreSession();
    final second = api.restoreSession();
    await _tick();
    expect(calls, 1);
    response.complete(_json(_tokens('restored')));
    await Future.wait([first, second]);
    expect(api.userId, 'restored');
  });

  for (final lateStatus in [200, 401]) {
    test(
      'late restore HTTP $lateStatus cannot replace or clear a newer login',
      () async {
        final response = Completer<http.Response>();
        final storage = _Storage('saved');
        final api = ApiClient(
          storage: storage,
          client: MockClient((request) {
            if (request.url.path.endsWith('/refresh')) return response.future;
            return Future.value(_json(_tokens('new-user')));
          }),
        );
        final restoring = api.restoreSession();
        await _tick();
        await api.authenticate('/auth/login', {});
        response.complete(
          lateStatus == 200
              ? _json(_tokens('old-user'))
              : _json({'message': 'expired'}, 401),
        );
        await restoring;
        expect(api.userId, 'new-user');
        expect(storage.token, 'new-user-refresh');
        expect(api.isAuthenticated, isTrue);
      },
    );
  }

  test('late secure-storage read cannot overwrite a manual login', () async {
    final storage = _DelayedReadStorage();
    final api = ApiClient(
      storage: storage,
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/auth/login');
        return _json(_tokens('new-user'));
      }),
    );
    final restoring = api.restoreSession();
    await api.authenticate('/auth/login', {});
    storage.read.complete('old-saved-token');
    await restoring;
    expect(api.userId, 'new-user');
    expect(storage.token, 'new-user-refresh');
  });

  test(
    'old protected request cannot refresh or retry under a newer account',
    () async {
      final delayed = Completer<http.Response>();
      var login = 0;
      var cartCalls = 0;
      final storage = _Storage();
      final api = ApiClient(
        storage: storage,
        client: MockClient((request) async {
          if (request.url.path.endsWith('/login')) {
            return _json(_tokens('user-${++login}'));
          }
          expect(request.url.path, '/api/v1/cart');
          cartCalls++;
          return delayed.future;
        }),
      );
      await api.authenticate('/auth/login', {});
      final cart = api.get('/cart');
      final rejected = expectLater(
        cart,
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 401)),
      );
      await _tick();
      await api.authenticate('/auth/login', {});
      delayed.complete(_json({'message': 'expired'}, 401));
      await rejected;
      expect(cartCalls, 1);
      expect(api.userId, 'user-2');
      expect(storage.token, 'user-2-refresh');
    },
  );

  test('logging out fences a pending restoration response', () async {
    final response = Completer<http.Response>();
    final storage = _Storage('saved');
    final api = ApiClient(
      storage: storage,
      client: MockClient((request) {
        if (request.url.path.endsWith('/refresh')) return response.future;
        return Future.value(http.Response('', 204));
      }),
    );
    final restoring = api.restoreSession();
    await _tick();
    await api.logout();
    response.complete(_json(_tokens('old-user')));
    await restoring;
    expect(api.isAuthenticated, isFalse);
    expect(api.userId, isNull);
    expect(storage.token, isNull);
  });

  test(
    'logout waits behind a pending token write and leaves storage cleared',
    () async {
      final storage = _DelayedWriteStorage();
      final api = ApiClient(
        storage: storage,
        client: MockClient((request) async {
          return request.url.path.endsWith('/refresh')
              ? _json(_tokens('restored'))
              : http.Response('', 204);
        }),
      );
      final restoring = api.restoreSession();
      await _tick();
      expect(api.isAuthenticated, isTrue);
      final loggingOut = api.logout();
      expect(api.isAuthenticated, isFalse);
      storage.gate.complete();
      await Future.wait([restoring, loggingOut]);
      expect(storage.token, isNull);
      expect(api.isAuthenticated, isFalse);
    },
  );

  test(
    'invalid stored token is cleared but offline token is retained',
    () async {
      for (final status in [401, 503]) {
        final storage = _Storage('saved');
        final api = ApiClient(
          storage: storage,
          client: MockClient((_) async => _json({'message': 'failed'}, status)),
        );
        await api.restoreSession();
        expect(api.isAuthenticated, isFalse);
        expect(storage.token, status == 401 ? isNull : 'saved');
      }
    },
  );

  test('secure-storage read failure leaves startup as guest', () async {
    final api = ApiClient(
      storage: _Storage()..unavailable = true,
      client: MockClient((_) async {
        fail('No request expected');
      }),
    );
    await api.restoreSession();
    expect(api.isAuthenticated, isFalse);
  });

  test('registration supersedes a pending automatic restoration', () async {
    final response = Completer<http.Response>();
    final api = ApiClient(
      storage: _Storage('saved'),
      client: MockClient((request) async {
        if (request.url.path.endsWith('/refresh')) return response.future;
        if (request.url.path.endsWith('/register')) {
          return _json(_tokens('created'), 201);
        }
        return http.Response('', 204);
      }),
    );
    final restoring = api.restoreSession();
    await _tick();
    await RemoteAuthRepository(api).register(
      fullName: 'Lan',
      email: 'lan@example.test',
      password: 'Password123',
    );
    response.complete(_json(_tokens('old-user')));
    await restoring;
    expect(api.isAuthenticated, isFalse);
    expect(api.userId, isNull);
  });

  testWidgets(
    'home paints while secure storage is pending and tolerates disposal',
    (tester) async {
      SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});
      final storage = _DelayedReadStorage();
      final api = ApiClient(
        storage: storage,
        client: MockClient((_) async {
          fail('No refresh request without a saved token');
        }),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(RemoteAuthRepository(api)),
          ],
          child: const NeoraApp(),
        ),
      );
      await tester.pump();
      expect(find.byType(MainNavScreen), findsOneWidget);
      expect(storage.read.isCompleted, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      storage.read.complete(null);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  for (final status in [200, 503]) {
    testWidgets(
      'home paints before restore HTTP $status completes and updates session safely',
      (tester) async {
        SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});
        final response = Completer<http.Response>();
        final storage = _Storage('saved');
        var refreshes = 0;
        final api = ApiClient(
          storage: storage,
          client: MockClient((request) {
            if (request.url.path.endsWith('/refresh')) {
              refreshes++;
              return response.future;
            }
            expect(request.url.path, '/api/v1/me');
            return Future.value(
              _json({
                'id': 'restored',
                'fullName': 'Restored User',
                'email': 'restored@example.test',
                'phone': '',
              }),
            );
          }),
        );
        final cart = _CartSpy(api);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                RemoteAuthRepository(api),
              ),
              cartRepositoryProvider.overrideWithValue(cart),
            ],
            child: const NeoraApp(),
          ),
        );
        await tester.pump();
        expect(find.byType(MainNavScreen), findsOneWidget);
        expect(response.isCompleted, isFalse);
        expect(refreshes, 1);
        expect(cart.refreshes, 0);
        response.complete(
          status == 200
              ? _json(_tokens('restored'))
              : _json({'message': 'offline'}, 503),
        );
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(NeoraApp)),
        );
        expect(
          container.read(authViewModelProvider).isAuthenticated,
          status == 200,
        );
        expect(find.byType(MainNavScreen), findsOneWidget);
        if (status == 200) {
          expect(cart.refreshes, greaterThan(0));
          expect(
            container.read(settingsViewModelProvider).profile.email,
            'restored@example.test',
          );
        } else {
          expect(storage.token, 'saved');
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
