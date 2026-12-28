import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/navigation/app_router.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/core/widgets/floating_liquid_glass_dock.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:ecommerce_fe/features/chatbot/data/remote_chatbot_repository.dart';
import 'package:ecommerce_fe/features/chatbot/domain/chatbot_repository.dart';
import 'package:ecommerce_fe/features/chatbot/presentation/chatbot_screen.dart';
import 'package:ecommerce_fe/features/chatbot/presentation/chatbot_viewmodel.dart';
import 'package:ecommerce_fe/features/navigation/presentation/views/main_nav_screen.dart';
import 'package:ecommerce_fe/features/shop/presentation/views/shop_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

class _Bot implements ChatbotRepository {
  final List<List<ChatbotMessage>> requests = [];
  Future<ChatbotReply> Function(List<ChatbotMessage>)? handler;

  @override
  Future<ChatbotReply> reply(List<ChatbotMessage> conversation) async {
    requests.add(conversation);
    return handler != null
        ? handler!(conversation)
        : const ChatbotReply(
            'Bạn nhận 100 xu mỗi ngày, tương đương 100đ demo.',
            actions: [ChatbotDestination.shop, ChatbotDestination.orders],
          );
  }
}

class _Auth extends AuthViewModel {
  @override
  AuthState build() =>
      const AuthState(isAuthenticated: true, email: 'alice@example.test');
  void switchAccount() =>
      state = const AuthState(isAuthenticated: true, email: 'bob@example.test');
}

Future<void> _tick() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

Widget _app(ProviderContainer container, Widget home, {double scale = 1}) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routes: {
          AppRoutes.auth: (_) => const Scaffold(body: Text('Login required')),
        },
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: home,
      ),
    );

Future<void> _finish(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(const SizedBox.shrink());
  container.dispose();
  await tester.pump();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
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

  test(
    'remote chat sends public text history, never bearer credentials or arbitrary actions',
    () async {
      final requests = <http.Request>[];
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'accessToken': 'private-access',
                'refreshToken': 'private-refresh',
                'user': {'id': 'alice'},
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'answer': 'Ví demo nhận 100.000đ.',
              'actions': [
                'WALLET',
                'https://untrusted.test',
                'WALLET',
                'RUN_COMMAND',
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      await api.authenticate('/auth/login', {});
      final reply = await RemoteChatbotRepository(
        api,
      ).reply(const [ChatbotMessage(id: 1, isUser: true, text: 'Ví là gì?')]);
      final request = requests.last;
      expect(request.url.path, '/api/v1/chatbot/messages');
      expect(request.headers.containsKey('Authorization'), isFalse);
      expect(request.url.query, isEmpty);
      expect(jsonDecode(request.body), {
        'messages': [
          {'role': 'user', 'text': 'Ví là gì?'},
        ],
      });
      expect(reply.actions, [ChatbotDestination.wallet]);
      expect(reply.answer, contains('100.000đ'));
    },
  );

  test(
    'remote malformed answers fail instead of fabricating a response',
    () async {
      final api = ApiClient(
        client: MockClient((_) async => http.Response('{"answer":""}', 200)),
      );
      await expectLater(
        RemoteChatbotRepository(
          api,
        ).reply(const [ChatbotMessage(id: 1, text: 'Hi', isUser: true)]),
        throwsA(isA<ApiException>()),
      );
    },
  );

  test(
    'empty, oversized and rapid repeated sends are rejected; late replies after clear are discarded',
    () async {
      final pending = Completer<ChatbotReply>();
      final bot = _Bot()..handler = (_) => pending.future;
      final container = ProviderContainer(
        overrides: [chatbotRepositoryProvider.overrideWithValue(bot)],
      );
      addTearDown(container.dispose);
      final vm = container.read(chatbotViewModelProvider.notifier);
      expect(vm.send('  '), isFalse);
      expect(vm.send('x' * 1001), isFalse);
      expect(vm.send('Tôi cần chọn size'), isTrue);
      expect(vm.send('Tôi cần chọn size'), isFalse);
      expect(bot.requests, hasLength(1));
      vm.clear();
      pending.complete(const ChatbotReply('Late response'));
      await _tick();
      expect(container.read(chatbotViewModelProvider).messages, hasLength(1));
      expect(container.read(chatbotViewModelProvider).isSending, isFalse);
    },
  );

  test(
    'retry keeps one user bubble and never substitutes canned AI answers',
    () async {
      final bot = _Bot()
        ..handler = (_) async =>
            throw const ApiException(503, 'missing', 'CHATBOT_NOT_CONFIGURED');
      final container = ProviderContainer(
        overrides: [chatbotRepositoryProvider.overrideWithValue(bot)],
      );
      addTearDown(container.dispose);
      final vm = container.read(chatbotViewModelProvider.notifier);
      vm.send('Ví NÉORA');
      await _tick();
      expect(
        container.read(chatbotViewModelProvider).error,
        contains('chưa được bật'),
      );
      expect(
        container
            .read(chatbotViewModelProvider)
            .messages
            .where((m) => !m.isUser),
        hasLength(1),
      );
      bot.handler = null;
      vm.retry();
      await _tick();
      expect(container.read(chatbotViewModelProvider).messages, hasLength(3));
      expect(
        container
            .read(chatbotViewModelProvider)
            .messages
            .where((m) => m.isUser),
        hasLength(1),
      );
      expect(bot.requests, hasLength(2));
      expect(bot.requests.last.single.text, 'Ví NÉORA');
    },
  );

  test(
    'account change clears conversation and fences earlier in-flight responses',
    () async {
      final pending = Completer<ChatbotReply>();
      final bot = _Bot()..handler = (_) => pending.future;
      final container = ProviderContainer(
        overrides: [
          chatbotRepositoryProvider.overrideWithValue(bot),
          authViewModelProvider.overrideWith(_Auth.new),
        ],
      );
      addTearDown(container.dispose);
      container
          .read(chatbotViewModelProvider.notifier)
          .send('My private question');
      (container.read(authViewModelProvider.notifier) as _Auth).switchAccount();
      expect(container.read(chatbotViewModelProvider).messages, hasLength(1));
      pending.complete(const ChatbotReply('Alice reply'));
      await _tick();
      expect(container.read(chatbotViewModelProvider).messages, hasLength(1));
    },
  );

  test(
    'history and in-memory conversation stay bounded across many turns',
    () async {
      final bot = _Bot();
      final container = ProviderContainer(
        overrides: [chatbotRepositoryProvider.overrideWithValue(bot)],
      );
      addTearDown(container.dispose);
      final vm = container.read(chatbotViewModelProvider.notifier);
      for (var index = 0; index < 45; index++) {
        expect(vm.send('Câu hỏi $index'), isTrue);
        await _tick();
        expect(bot.requests.last.length, lessThanOrEqualTo(9));
        expect(bot.requests.last.first.isUser, isTrue);
        expect(bot.requests.last.last.isUser, isTrue);
        expect(bot.requests.last.any((m) => m.id == 0), isFalse);
      }
      expect(
        container.read(chatbotViewModelProvider).messages.length,
        lessThanOrEqualTo(80),
      );
    },
  );

  testWidgets(
    'guest can open chatbot tab; conversation persists across shop navigation and private actions require login',
    (tester) async {
      final bot = _Bot();
      final container = ProviderContainer(
        overrides: [
          chatbotRepositoryProvider.overrideWithValue(bot),
          authRepositoryProvider.overrideWithValue(
            RemoteAuthRepository(ApiClient(storage: _Storage())),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container, const MainNavScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chatbot'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatbotScreen), findsOneWidget);
      expect(find.text('Login required'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('chatbot-input')),
        'Điểm danh nhận bao nhiêu?',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('chatbot-send')));
      await tester.pumpAndSettle();
      expect(bot.requests, hasLength(1));
      expect(container.read(chatbotViewModelProvider).messages, hasLength(3));
      expect(
        container.read(chatbotViewModelProvider).messages.last.isUser,
        isFalse,
      );
      expect(
        find.text(
          'Bạn nhận 100 xu mỗi ngày, tương đương 100đ demo.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('chatbot-input')))
            .controller!
            .text,
        isEmpty,
      );
      final orders = find.widgetWithText(OutlinedButton, 'Xem đơn hàng');
      await tester.ensureVisible(orders);
      await tester.pumpAndSettle();
      await tester.tap(orders);
      await tester.pumpAndSettle();
      expect(find.text('Login required'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final shop = find.widgetWithText(OutlinedButton, 'Khám phá sản phẩm');
      await tester.ensureVisible(shop);
      await tester.pumpAndSettle();
      await tester.tap(shop);
      await tester.pumpAndSettle();
      expect(find.byType(ShopScreen), findsOneWidget);
      await tester.tap(find.text('Chatbot'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Bạn nhận 100 xu mỗi ngày, tương đương 100đ demo.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(bot.requests, hasLength(1));
      await _finish(tester, container);
    },
  );

  testWidgets(
    'unavailable AI offers retry and new conversation clears visible text',
    (tester) async {
      final bot = _Bot()
        ..handler = (_) async =>
            throw const ApiException(503, 'missing', 'CHATBOT_NOT_CONFIGURED');
      final container = ProviderContainer(
        overrides: [chatbotRepositoryProvider.overrideWithValue(bot)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container, const ChatbotScreen()));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('chatbot-input')),
        'Mã ưu đãi',
      );
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chatbot-error')), findsOneWidget);
      bot.handler = null;
      final retry = find.text('Thử lại');
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(bot.requests, hasLength(2));
      expect(find.byKey(const ValueKey('chatbot-error')), findsNothing);
      await tester.tap(find.byTooltip('Hội thoại mới'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bắt đầu mới'));
      await tester.pumpAndSettle();
      expect(container.read(chatbotViewModelProvider).messages, hasLength(1));
      await _finish(tester, container);
    },
  );

  testWidgets('account switch clears an unsent composer draft', (tester) async {
    final container = ProviderContainer(
      overrides: [
        chatbotRepositoryProvider.overrideWithValue(_Bot()),
        authViewModelProvider.overrideWith(_Auth.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container, const ChatbotScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('chatbot-input')),
      'Alice unsent draft',
    );
    (container.read(authViewModelProvider.notifier) as _Auth).switchAccount();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('chatbot-input')))
          .controller!
          .text,
      isEmpty,
    );
    await _finish(tester, container);
  });

  for (final config in [
    (size: const Size(390, 844), scale: 1.0, keyboard: 0.0),
    (size: const Size(320, 640), scale: 1.5, keyboard: 0.0),
    (size: const Size(360, 640), scale: 2.0, keyboard: 280.0),
  ]) {
    testWidgets('chatbot six-tab layout at $config', (tester) async {
      tester.view.physicalSize = config.size;
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = FakeViewPadding(bottom: config.keyboard);
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        overrides: [chatbotRepositoryProvider.overrideWithValue(_Bot())],
      );
      addTearDown(container.dispose);
      final key = GlobalKey();
      await tester.pumpWidget(
        _app(
          container,
          RepaintBoundary(
            key: key,
            child: const MainNavScreen(initialIndex: 5),
          ),
          scale: config.scale,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FloatingLiquidGlassDock>(
              find.byType(FloatingLiquidGlassDock),
            )
            .selectedIndex,
        5,
      );
      final composer = tester.getRect(
        find.byKey(const ValueKey('chatbot-composer')),
      );
      expect(
        composer.bottom,
        lessThanOrEqualTo(config.size.height - config.keyboard),
      );
      expect(
        find.byKey(const ValueKey('chatbot-send')).hitTestable(),
        findsOneWidget,
      );
      if (const bool.fromEnvironment('EXPORT_PREVIEWS') && config.scale == 1) {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/editorial-previews/neora_chatbot.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      expect(tester.takeException(), isNull);
      await _finish(tester, container);
    });
  }
}
