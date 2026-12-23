import 'dart:async';
import 'dart:convert';
import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/media/di/media_picker_providers.dart';
import 'package:ecommerce_fe/core/media/domain/media_picker_repository.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/orders/data/repositories/mock_order_repository.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_entity.dart';
import 'package:ecommerce_fe/features/returns/data/repositories/remote_return_repository.dart';
import 'package:ecommerce_fe/features/returns/di/return_api_providers.dart';
import 'package:ecommerce_fe/features/returns/domain/entities/remote_return.dart';
import 'package:ecommerce_fe/features/returns/presentation/views/remote_return_request_screen.dart';
import 'package:ecommerce_fe/features/returns/presentation/views/return_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _id = 'aabbccdd-1234-4567-89ab-123456789abc';
const _image = '11223344-1234-4567-89ab-123456789abc';
Map<String, Object?> _jsonRequest() => {
  'id': _id,
  'orderId': 'order',
  'reason': 'SIZE',
  'solution': 'REFUND',
  'note': 'Kiểm tra đường may',
  'status': 'SUBMITTED',
  'maxRefundAmount': 90000,
  'refundAmount': null,
  'resolutionReference': null,
  'createdAt': '2026-12-22T10:00:00Z',
  'updatedAt': '2026-12-22T10:00:00Z',
  'items': [
    {
      'productId': 'p',
      'title': 'Váy NÉORA',
      'selectedSize': 'M',
      'selectedColor': 'Đen',
      'quantity': 1,
      'targetSize': null,
    },
  ],
  'imageIds': [_image],
  'events': [
    {
      'sequence': 1,
      'status': 'SUBMITTED',
      'note': 'Đã tiếp nhận',
      'createdAt': '2026-12-22T10:00:00Z',
    },
  ],
};
http.Response _json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

class _Storage implements SessionStorage {
  @override
  Future<String?> readRefresh() async => null;
  @override
  Future<void> writeRefresh(String? token) async {}
}

RemoteReturn _receipt({ReturnStatus status = ReturnStatus.submitted}) =>
    RemoteReturn(
      id: _id,
      orderId: 'order',
      reason: 'SIZE',
      solution: 'REFUND',
      note: 'Kiểm tra đường may',
      status: status,
      maxRefundAmount: 90000,
      createdAt: DateTime(2026, 12, 22),
      items: const [
        ReturnLine(
          productId: 'p',
          title: 'Váy NÉORA',
          size: 'M',
          color: 'Đen',
          quantity: 1,
        ),
      ],
      images: List.filled(5, 'return-image:$_id/$_image'),
      events: [
        ReturnEvent(1, status, 'Đã kiểm tra yêu cầu', DateTime(2026, 12, 22)),
      ],
    );

class _Returns implements ReturnApiRepository {
  Object session = 'owner';
  @override
  Object get sessionIdentity => session;
  ReturnEligibility options = const ReturnEligibility(
    true,
    'Có thể gửi yêu cầu',
    null,
    [],
  );
  List<RemoteReturn> rows = [];
  int? error;
  int pages = 1;
  ReturnSubmission? sent;
  List<String> keys = [];
  List<int> requestedPages = [];
  Completer<RemoteReturn>? pending;
  bool failSubmit = false;
  int imageReads = 0;
  @override
  Future<ReturnEligibility> eligibility(String orderId) async => options;
  @override
  Future<ReturnPage> list(String orderId, {int page = 0}) async {
    requestedPages.add(page);
    if (error != null) throw ApiException(error!, 'Lỗi tải yêu cầu kiểm thử');
    return ReturnPage(rows, page, pages);
  }

  @override
  Future<RemoteReturn> get(String id) async {
    if (error != null) throw ApiException(error!, 'Lỗi tải yêu cầu kiểm thử');
    return rows.first;
  }

  @override
  Future<RemoteReturn> submit(
    ReturnSubmission submission,
    String requestKey,
  ) async {
    sent = submission;
    keys.add(requestKey);
    if (failSubmit) throw const ApiException(503, 'Vui lòng thử lại');
    return pending == null ? _receipt() : pending!.future;
  }

  @override
  Future<RemoteReturn> cancel(String id) async {
    rows = [_receipt(status: ReturnStatus.cancelled)];
    return rows.first;
  }

  @override
  Future<Uint8List> readEvidence(String requestId, String imageId) async {
    imageReads++;
    if (error == 401) throw const ApiException(401, 'Vui lòng đăng nhập');
    return base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
    );
  }
}

class _Picker extends MediaPickerRepository {
  MediaPickerPurpose? purpose;
  @override
  bool get isSimulated => false;
  @override
  Future<String?> pickImage(
    MediaPickerPurpose value, {
    String? suggestedAsset,
    MediaPickerSource source = MediaPickerSource.gallery,
  }) async {
    purpose = value;
    return 'media:$_image';
  }
}

Widget _app(ProviderContainer c, Widget child, {double scale = 1.5}) =>
    UncontrolledProviderScope(
      container: c,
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
        home: child,
      ),
    );
OrderEntity _order() => MockOrderRepository(
  MockProductRepository.mockCatalog,
).getOrders().first.copyWith(id: 'order', status: OrderStatus.delivered);
void _options(_Returns repo, OrderEntity order) {
  repo.options = ReturnEligibility(
    true,
    'Có thể gửi yêu cầu',
    DateTime(2027, 1, 20),
    order.items
        .map(
          (i) => ReturnOption(
            i.product.id,
            i.selectedSize,
            i.selectedColor,
            i.quantity,
          ),
        )
        .toList(),
  );
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, 240, scrollable: _outerScroll());
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _outerScroll() => find
    .descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    for (final font in ['Inter', 'NotoSerif']) {
      await (FontLoader(
        font,
      )..addFont(rootBundle.load('assets/fonts/$font.ttf'))).load();
    }
  });
  test(
    'repository maps actual statuses, private snapshots, amounts and history',
    () async {
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          expect(request.url.path, '/api/v1/returns');
          expect(request.url.queryParameters, {
            'orderId': 'o &',
            'page': '2',
            'size': '20',
          });
          return _json({
            'content': [_jsonRequest()],
            'page': 2,
            'totalPages': 3,
          });
        }),
      );
      final page = await RemoteReturnRepository(api).list('o &', page: 2);
      expect(page.page, 2);
      expect(page.content.single.status, ReturnStatus.submitted);
      expect(page.content.single.images, ['return-image:$_id/$_image']);
      expect(page.content.single.events.single.sequence, 1);
      expect(page.content.single.maxRefundAmount, 90000);
      expect(page.content.single.refundAmount, isNull);
    },
  );
  test(
    'submission sends purchased variant, quantity and stable idempotency header without client status or price',
    () async {
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.headers['Idempotency-Key'], _id);
          final d = jsonDecode(request.body) as Map;
          expect(d.keys.toSet(), {
            'orderId',
            'reason',
            'solution',
            'note',
            'imageIds',
            'items',
          });
          expect(d['imageIds'], [_image]);
          expect(d['items'], [
            {
              'productId': 'p',
              'selectedSize': 'M',
              'selectedColor': 'Đen',
              'quantity': 1,
              'targetSize': null,
            },
          ]);
          return _json(_jsonRequest(), 201);
        }),
      );
      await RemoteReturnRepository(api).submit(
        const ReturnSubmission(
          orderId: 'order',
          items: [
            ReturnLine(productId: 'p', size: 'M', color: 'Đen', quantity: 1),
          ],
          reason: 'SIZE',
          solution: 'REFUND',
          note: ' Test ',
          images: ['media:$_image'],
        ),
        _id,
      );
    },
  );
  test('unsafe image references never reach the API', () async {
    int calls = 0;
    final api = ApiClient(
      storage: _Storage(),
      client: MockClient((r) async {
        calls++;
        return _json({});
      }),
    );
    await expectLater(
      RemoteReturnRepository(api).submit(
        const ReturnSubmission(
          orderId: 'o',
          items: [],
          reason: 'SIZE',
          solution: 'REFUND',
          note: '',
          images: ['https://example.test/private.jpg'],
        ),
        _id,
      ),
      throwsA(isA<ApiException>()),
    );
    expect(calls, 0);
  });
  test(
    'eligibility maps authoritative remaining quantity and actual deadline',
    () async {
      final repo = RemoteReturnRepository(
        ApiClient(
          storage: _Storage(),
          client: MockClient((request) async {
            expect(request.url.path, '/api/v1/returns/eligibility');
            expect(request.url.queryParameters['orderId'], 'order');
            return _json({
              'eligible': false,
              'message': 'Đã có yêu cầu',
              'deadline': '2026-12-22T10:00:00Z',
              'items': [
                {
                  'productId': 'p',
                  'selectedSize': 'M',
                  'selectedColor': 'Đen',
                  'purchasedQuantity': 2,
                  'remainingQuantity': 0,
                },
              ],
            });
          }),
        ),
      );
      final e = await repo.eligibility('order');
      expect(e.eligible, isFalse);
      expect(e.items.single.remaining, 0);
      expect(e.deadline!.toUtc(), DateTime.utc(2026, 12, 22, 10));
    },
  );
  test('detail cancel and binary evidence use owner endpoints', () async {
    final methods = <String>[];
    final api = ApiClient(
      storage: _Storage(),
      client: MockClient((r) async {
        methods.add('${r.method} ${r.url.path}');
        if (r.url.path.endsWith('/images/$_image')) {
          return http.Response.bytes(
            [1, 2, 3],
            200,
            headers: {'content-type': 'image/jpeg'},
          );
        }
        return _json(_jsonRequest());
      }),
    );
    final repo = RemoteReturnRepository(api);
    await repo.get(_id);
    await repo.cancel(_id);
    expect(await repo.readEvidence(_id, _image), [1, 2, 3]);
    expect(methods, [
      'GET /api/v1/returns/$_id',
      'POST /api/v1/returns/$_id/cancel',
      'GET /api/v1/returns/$_id/images/$_image',
    ]);
  });
  test(
    'evidence provider refuses a cached key from a different session',
    () async {
      final repo = _Returns()..session = 'other';
      final c = ProviderContainer(
        overrides: [returnApiRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await expectLater(
        c.read(
          returnEvidenceProvider((
            requestId: _id,
            imageId: _image,
            session: 'old',
          )).future,
        ),
        throwsA(isA<ApiException>()),
      );
      expect(repo.imageReads, 0);
    },
  );
  for (final error in [null, 503]) {
    testWidgets('history at 320px 150 percent: ${error ?? 'empty'}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = _Returns()..error = error;
      final c = ProviderContainer(
        overrides: [returnApiRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(_app(c, ReturnHistoryScreen(order: _order())));
      await tester.pumpAndSettle();
      expect(
        find.text(
          error == null
              ? 'Chưa có yêu cầu đổi trả cho đơn này.'
              : 'Lỗi tải yêu cầu kiểm thử',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('history paginates real API results and can retry errors', (
    tester,
  ) async {
    final repo = _Returns()
      ..rows = [_receipt()]
      ..pages = 2;
    final c = ProviderContainer(
      overrides: [returnApiRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      _app(c, ReturnHistoryScreen(order: _order()), scale: 1),
    );
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Trang sau'));
    expect(repo.requestedPages, contains(1));
    await _tapVisible(tester, find.text('Trang trước'));
    expect(repo.requestedPages.last, 0);
  });
  testWidgets(
    'private detail wraps five photos and shows real status history at 320px 150 percent',
    (tester) async {
      tester.view.physicalSize = const Size(320, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = _Returns()..rows = [_receipt(status: ReturnStatus.received)];
      final c = ProviderContainer(
        overrides: [returnApiRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(_app(c, const ReturnDetailScreen(id: _id)));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Lịch sử xử lý'),
        300,
        scrollable: _outerScroll(),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Đã kiểm tra yêu cầu\n22/12/2026 00:00'),
        findsOneWidget,
      );
      expect(find.text('Hủy yêu cầu'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('owner can cancel submitted request and sees the server status', (
    tester,
  ) async {
    final repo = _Returns()..rows = [_receipt()];
    final c = ProviderContainer(
      overrides: [returnApiRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      _app(c, const ReturnDetailScreen(id: _id), scale: 1),
    );
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Hủy yêu cầu'));
    await tester.tap(find.widgetWithText(TextButton, 'Hủy yêu cầu'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Đã hủy').first,
      -400,
      scrollable: _outerScroll(),
    );
    expect(find.text('Đã hủy'), findsWidgets);
    expect(find.text('Hủy yêu cầu'), findsNothing);
  });
  testWidgets('expired eligibility disables creating a request', (
    tester,
  ) async {
    final repo = _Returns()
      ..options = const ReturnEligibility(false, 'Quá hạn 30 ngày', null, []);
    final c = ProviderContainer(
      overrides: [returnApiRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(_app(c, ReturnHistoryScreen(order: _order())));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(find.textContaining('Quá hạn 30 ngày'), findsOneWidget);
  });
  testWidgets(
    'form keeps same product variants separate and validates exchange target',
    (tester) async {
      final base = _order();
      final first = base.items.first;
      final order = base.copyWith(
        items: [
          first,
          first.copyWith(selectedSize: first.selectedSize == 'XL' ? 'S' : 'XL'),
        ],
      );
      final repo = _Returns();
      _options(repo, order);
      final c = ProviderContainer(
        overrides: [returnApiRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        _app(c, RemoteReturnRequestScreen(order: order), scale: 1),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
            .map((w) => w.value)
            .toList(),
        [true, false],
      );
      await tester.tap(find.text('Gửi yêu cầu đổi / trả'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Vui lòng chọn size khác'), findsOneWidget);
      expect(repo.sent, isNull);
    },
  );
  testWidgets(
    'form uses real picker and retries identical request key without duplicate submission',
    (tester) async {
      tester.view.physicalSize = const Size(320, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final order = _order();
      final repo = _Returns()..failSubmit = true;
      _options(repo, order);
      final picker = _Picker();
      final c = ProviderContainer(
        overrides: [
          returnApiRepositoryProvider.overrideWithValue(repo),
          mediaPickerRepositoryProvider.overrideWithValue(picker),
        ],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(_app(c, RemoteReturnRequestScreen(order: order)));
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Trả hàng và hoàn tiền'));
      await _tapVisible(tester, find.byIcon(Icons.add_a_photo_outlined));
      await tester.tap(find.text('Chọn từ thư viện'));
      await tester.pumpAndSettle();
      expect(picker.purpose, MediaPickerPurpose.returnEvidence);
      await tester.tap(find.text('Gửi yêu cầu đổi / trả'));
      await tester.pumpAndSettle();
      expect(repo.sent!.images, ['media:$_image']);
      expect(repo.sent!.items.single.quantity, 1);
      await tester.tap(find.text('Gửi yêu cầu đổi / trả'));
      await tester.pumpAndSettle();
      expect(repo.keys, hasLength(2));
      expect(repo.keys.first, repo.keys.last);
      expect(
        repo.keys.first,
        matches(
          RegExp(
            r'^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$',
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('changed session prevents posting an old draft', (tester) async {
    final order = _order();
    final repo = _Returns();
    _options(repo, order);
    final c = ProviderContainer(
      overrides: [returnApiRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      _app(c, RemoteReturnRequestScreen(order: order), scale: 1),
    );
    await tester.pumpAndSettle();
    repo.session = 'new-owner';
    await tester.tap(find.text('Gửi yêu cầu đổi / trả'));
    await tester.pumpAndSettle();
    expect(repo.sent, isNull);
    expect(find.textContaining('Phiên đăng nhập đã thay đổi'), findsOneWidget);
  });
  testWidgets(
    'successful submission blocks repeated taps and closes after acknowledgement',
    (tester) async {
      final order = _order();
      final repo = _Returns()..pending = Completer<RemoteReturn>();
      _options(repo, order);
      final c = ProviderContainer(
        overrides: [returnApiRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        _app(
          c,
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RemoteReturnRequestScreen(order: order),
                  ),
                ),
                child: const Text('Mở yêu cầu'),
              ),
            ),
          ),
          scale: 1,
        ),
      );
      await tester.tap(find.text('Mở yêu cầu'));
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Trả hàng và hoàn tiền'));
      await tester.tap(find.text('Gửi yêu cầu đổi / trả'));
      await tester.pump();
      expect(repo.keys, hasLength(1));
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      repo.pending!.complete(_receipt());
      await tester.pumpAndSettle();
      expect(find.text('Đã tiếp nhận yêu cầu'), findsOneWidget);
      await tester.tap(find.text('Đã hiểu'));
      await tester.pumpAndSettle();
      expect(find.byType(RemoteReturnRequestScreen), findsNothing);
      expect(find.text('Mở yêu cầu'), findsOneWidget);
      expect(repo.keys, hasLength(1));
    },
  );
}
