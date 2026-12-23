import 'dart:async';
import 'dart:convert';
import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/media/di/media_picker_providers.dart';
import 'package:ecommerce_fe/core/media/domain/media_picker_repository.dart';
import 'package:ecommerce_fe/core/media/presentation/media_reference_image.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/orders/data/repositories/mock_order_repository.dart';
import 'package:ecommerce_fe/features/orders/domain/entities/order_entity.dart';
import 'package:ecommerce_fe/features/reviews/data/repositories/remote_review_repository.dart';
import 'package:ecommerce_fe/features/reviews/di/review_providers.dart';
import 'package:ecommerce_fe/features/reviews/domain/entities/review_entity.dart';
import 'package:ecommerce_fe/features/reviews/presentation/viewmodels/review_viewmodel.dart';
import 'package:ecommerce_fe/features/reviews/presentation/views/product_reviews_screen.dart';
import 'package:ecommerce_fe/features/reviews/presentation/views/write_review_screen.dart';
import 'package:ecommerce_fe/features/wallet/presentation/viewmodels/wallet_viewmodel.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _id = 'aabbccdd-1234-4567-89ab-123456789abc';
const _photo = '11223344-1234-4567-89ab-123456789abc';
Map<String, Object?> _reviewJson() => {
  'id': _id,
  'buyerLabel': 'Khách hàng NÉORA',
  'verifiedPurchase': true,
  'rating': 5,
  'comment': 'Chất vải rất mềm và mặc vừa vặn',
  'fit': 'TRUE_TO_SIZE',
  'purchasedSize': 'M',
  'purchasedColor': 'Đen',
  'heightCm': null,
  'weightKg': null,
  'createdAt': '2026-12-21T10:00:00Z',
  'imageIds': [_photo],
  'helpfulCount': 2,
  'helpfulByMe': false,
  'mine': true,
};
Map<String, Object?> _pageJson() => {
  'content': [_reviewJson()],
  'page': 0,
  'size': 20,
  'totalElements': 1,
  'totalPages': 1,
  'summary': {
    'count': 1,
    'averageRating': 5.0,
    'ratingCounts': {'1': 0, '2': 0, '3': 0, '4': 0, '5': 1},
  },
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
  Future<void> writeRefresh(String? value) async {}
}

ReviewEntity _entity({String id = _id, bool mine = false, int photos = 0}) =>
    ReviewEntity(
      id: id,
      userName: 'Khách hàng NÉORA',
      userAvatar: '',
      rating: 5,
      date: '21/12/2026',
      purchasedSize: 'Size M',
      purchasedColor: 'Đen',
      buyerHeight: '',
      buyerWeight: '',
      fitFeedback: 'Vừa vặn hoàn hảo',
      comment: 'Chất liệu và đường may rất đẹp',
      isOwn: mine,
      verifiedPurchase: true,
      reviewImages: List.filled(photos, 'assets/images/real/p_dress.jpg'),
    );

class _Reviews implements ReviewApiRepository {
  List<ReviewEntity> rows = [];
  int? error;
  int calls = 0;
  ReviewSubmission? submission;
  Future<ReviewPage> Function(int, ReviewFilter)? pending;
  Uint8List bytes = Uint8List(0);
  @override
  Future<ReviewPage> getReviews(
    String productId, {
    int page = 0,
    ReviewFilter filter = ReviewFilter.all,
  }) async {
    calls++;
    if (error != null) throw ApiException(error!, 'Lỗi kiểm thử');
    if (pending != null) return pending!(page, filter);
    return ReviewPage(
      content: rows,
      page: 0,
      totalPages: rows.isEmpty ? 0 : 1,
      totalElements: rows.length,
      summary: ReviewSummary(
        count: rows.length,
        average: rows.isEmpty ? 0 : 5,
        ratingCounts: {5: rows.length},
      ),
    );
  }

  @override
  Future<ReviewEntity> submit(ReviewSubmission input) async {
    if (error != null) throw ApiException(error!, 'Không gửi được đánh giá');
    submission = input;
    final review = _entity(mine: true);
    rows = [review];
    return review;
  }

  @override
  Future<void> deleteReview(String id) async {
    rows = rows.where((row) => row.id != id).toList();
  }

  @override
  Future<ReviewEntity> setHelpful(String id, bool helpful) async => _entity(
    id: id,
  ).copyWith(isHelpful: helpful, helpfulCount: helpful ? 1 : 0);
  @override
  Future<Uint8List> readPublishedImage(String reviewId, String imageId) async =>
      bytes;
}

class _Picker extends MediaPickerRepository {
  @override
  bool get isSimulated => false;
  @override
  Future<String?> pickImage(
    MediaPickerPurpose purpose, {
    String? suggestedAsset,
    MediaPickerSource source = MediaPickerSource.gallery,
  }) async => 'media:$_photo';
}

Widget _app(ProviderContainer container, Widget child, {double scale = 1}) =>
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
        home: child,
      ),
    );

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
    'repository maps real aggregate, private/public photo identities and server flags',
    () async {
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          expect(request.url.path, '/api/v1/products/p%20%26/reviews');
          expect(request.url.queryParameters, {
            'page': '2',
            'size': '20',
            'filter': 'WITH_IMAGES',
          });
          return _json(_pageJson());
        }),
      );
      final page = await RemoteReviewRepository(
        api,
      ).getReviews('p &', page: 2, filter: ReviewFilter.images);
      expect(page.summary.count, 1);
      expect(page.summary.ratingCounts[5], 1);
      expect(page.content.single.reviewImages, ['review-image:$_id/$_photo']);
      expect(page.content.single.isOwn, isTrue);
      expect(page.content.single.verifiedPurchase, isTrue);
      expect(page.content.single.buyerHeight, isEmpty);
    },
  );
  test(
    'submission sends order/variant, explicit image consent and no client author or rewards',
    () async {
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          expect(request.method, 'POST');
          final data = jsonDecode(request.body) as Map;
          expect(data['orderId'], 'order');
          expect(data['selectedSize'], 'M');
          expect(data['selectedColor'], 'Đen');
          expect(data['imageIds'], [_photo]);
          expect(data['publishImages'], true);
          expect(data['heightCm'], isNull);
          expect(data.containsKey('userId'), isFalse);
          expect(data.containsKey('userName'), isFalse);
          expect(data.containsKey('reward'), isFalse);
          return _json(_reviewJson(), 201);
        }),
      );
      await RemoteReviewRepository(api).submit(
        const ReviewSubmission(
          productId: 'p',
          orderId: 'order',
          size: 'M',
          color: 'Đen',
          rating: 5,
          comment: 'Chất liệu thật sự rất tốt',
          fit: 'TRUE_TO_SIZE',
          images: ['media:$_photo'],
          publishImages: true,
        ),
      );
    },
  );
  test(
    'asset or external image cannot be submitted as an uploaded private image',
    () async {
      var calls = 0;
      final repo = RemoteReviewRepository(
        ApiClient(
          storage: _Storage(),
          client: MockClient((request) async {
            calls++;
            return _json(_reviewJson());
          }),
        ),
      );
      await expectLater(
        repo.submit(
          const ReviewSubmission(
            productId: 'p',
            orderId: 'o',
            size: 'M',
            color: 'Đen',
            rating: 5,
            comment: 'Đây là nhận xét hợp lệ',
            fit: 'SMALL',
            images: ['https://example.test/photo.jpg'],
            publishImages: true,
          ),
        ),
        throwsA(isA<ApiException>()),
      );
      expect(calls, 0);
    },
  );
  test('votes and owner deletion use idempotent endpoint methods', () async {
    final methods = <String>[];
    final repository = RemoteReviewRepository(
      ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          methods.add('${request.method} ${request.url.path}');
          return request.url.path.endsWith('/helpful')
              ? _json(_reviewJson())
              : http.Response('', 204);
        }),
      ),
    );
    await repository.setHelpful(_id, true);
    await repository.setHelpful(_id, false);
    await repository.deleteReview(_id);
    expect(methods, [
      'PUT /api/v1/reviews/$_id/helpful',
      'DELETE /api/v1/reviews/$_id/helpful',
      'DELETE /api/v1/reviews/$_id',
    ]);
  });
  test(
    'typing login fields does not repeatedly reload an open review page',
    () async {
      final api = _Reviews();
      final container = ProviderContainer(
        overrides: [reviewApiRepositoryProvider.overrideWithValue(api)],
      );
      addTearDown(container.dispose);
      final listener = container.listen(
        reviewViewModelProvider('p'),
        (_, _) {},
      );
      addTearDown(listener.close);
      await Future<void>.delayed(Duration.zero);
      final calls = api.calls;
      container.read(authViewModelProvider.notifier).updateEmail('typing');
      await container.pump();
      container
          .read(authViewModelProvider.notifier)
          .updateEmail('typing@example.test');
      await container.pump();
      await Future<void>.delayed(Duration.zero);
      expect(api.calls, calls);
    },
  );

  test('late filter response cannot replace newer filter results', () async {
    final old = Completer<ReviewPage>(), latest = Completer<ReviewPage>();
    final api = _Reviews()
      ..pending = (page, filter) =>
          filter == ReviewFilter.all ? old.future : latest.future;
    final container = ProviderContainer(
      overrides: [reviewApiRepositoryProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);
    final provider = reviewViewModelProvider('p');
    final listener = container.listen(provider, (_, _) {});
    addTearDown(listener.close);
    await Future<void>.delayed(Duration.zero);
    container.read(provider.notifier).selectFilter(ReviewFilter.fiveStars);
    latest.complete(
      ReviewPage(
        content: [_entity(id: 'new')],
        page: 0,
        totalPages: 1,
        totalElements: 1,
        summary: const ReviewSummary(
          count: 1,
          average: 5,
          ratingCounts: {5: 1},
        ),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    old.complete(
      ReviewPage(
        content: [_entity(id: 'old')],
        page: 0,
        totalPages: 1,
        totalElements: 1,
        summary: const ReviewSummary(
          count: 1,
          average: 5,
          ratingCounts: {5: 1},
        ),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(container.read(provider).reviews.single.id, 'new');
  });
  test(
    'load more keeps global counts and deduplicates repeated page entries',
    () async {
      final api = _Reviews()
        ..pending = (page, filter) async => ReviewPage(
          content: [_entity(id: page == 0 ? 'one' : 'two')],
          page: page,
          totalPages: 2,
          totalElements: 2,
          summary: const ReviewSummary(
            count: 2,
            average: 5,
            ratingCounts: {5: 2},
          ),
        );
      final container = ProviderContainer(
        overrides: [reviewApiRepositoryProvider.overrideWithValue(api)],
      );
      addTearDown(container.dispose);
      final provider = reviewViewModelProvider('p');
      final listener = container.listen(provider, (_, _) {});
      addTearDown(listener.close);
      await Future<void>.delayed(Duration.zero);
      await container.read(provider.notifier).refresh(loadMore: true);
      expect(container.read(provider).reviews.map((row) => row.id), [
        'one',
        'two',
      ]);
      expect(
        container
            .read(provider)
            .totalCount(MockProductRepository.mockCatalog.first),
        2,
      );
    },
  );
  for (final scale in [1.0, 1.5]) {
    for (final state in ['empty', 'error', 'photos']) {
      testWidgets('real review $state UI fits 320px scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final api = _Reviews();
        if (state == 'error') api.error = 503;
        if (state == 'photos') api.rows = [_entity(mine: true, photos: 5)];
        final container = ProviderContainer(
          overrides: [reviewApiRepositoryProvider.overrideWithValue(api)],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          _app(
            container,
            ProductReviewsScreen(
              product: MockProductRepository.mockCatalog.first,
            ),
            scale: scale,
          ),
        );
        await tester.pumpAndSettle();
        if (state == 'error') {
          expect(
            find.textContaining('Không tải được đánh giá'),
            findsOneWidget,
          );
          api.error = null;
          await tester.tap(find.text('Thử lại'));
          await tester.pumpAndSettle();
        }
        if (state != 'photos') {
          expect(find.text('Chưa có đánh giá phù hợp.'), findsOneWidget);
        }
        if (state == 'photos') {
          final scroll = tester.state<ScrollableState>(
            find.byType(Scrollable).first,
          );
          scroll.position.jumpTo(scroll.position.maxScrollExtent);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Xóa'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Xóa đánh giá'));
          await tester.pumpAndSettle();
          expect(api.rows, isEmpty);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
  testWidgets(
    'public review image renders for a guest without access to private media',
    (tester) async {
      final api = _Reviews()
        ..bytes = (await rootBundle.load(
          'assets/branding/neora-mark.png',
        )).buffer.asUint8List();
      final container = ProviderContainer(
        overrides: [reviewApiRepositoryProvider.overrideWithValue(api)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        _app(
          container,
          const Scaffold(
            body: SizedBox(
              width: 100,
              height: 100,
              child: MediaReferenceImage('review-image:$_id/$_photo'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'real submission needs explicit photo consent and never awards demo coins',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final order = MockOrderRepository(MockProductRepository.mockCatalog)
          .getOrders()
          .firstWhere((order) => order.status == OrderStatus.delivered);
      final api = _Reviews();
      final container = ProviderContainer(
        overrides: [
          reviewApiRepositoryProvider.overrideWithValue(api),
          mediaPickerRepositoryProvider.overrideWithValue(_Picker()),
        ],
      );
      addTearDown(container.dispose);
      final coins = container.read(walletViewModelProvider).coinBalance;
      await tester.pumpWidget(
        _app(
          container,
          WriteReviewScreen(order: order, item: order.items.first),
          scale: 1.5,
        ),
      );
      await tester.pumpAndSettle();
      final comment = find.byWidgetPredicate(
        (widget) => widget is TextField && widget.maxLines == 4,
      );
      await tester.enterText(comment, 'Chất vải mềm và mặc rất vừa vặn.');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Thêm ảnh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thêm ảnh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chọn từ thư viện'));
      await tester.pumpAndSettle();
      expect(
        find.text('Tôi đồng ý công khai những ảnh này cùng đánh giá'),
        findsOneWidget,
      );
      await tester.tap(find.text('GỬI ĐÁNH GIÁ'));
      await tester.pumpAndSettle();
      expect(api.submission, isNull);
      final consent = find.text(
        'Tôi đồng ý công khai những ảnh này cùng đánh giá',
      );
      await tester.ensureVisible(consent);
      await tester.pumpAndSettle();
      await tester.tap(consent);
      await tester.pumpAndSettle();
      await tester.tap(find.text('GỬI ĐÁNH GIÁ'));
      await tester.pumpAndSettle();
      expect(find.text('Đã gửi đánh giá'), findsOneWidget);
      expect(api.submission?.publishImages, isTrue);
      expect(api.submission?.heightCm, isNull);
      expect(container.read(walletViewModelProvider).coinBalance, coins);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );
}
