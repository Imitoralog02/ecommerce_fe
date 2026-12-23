import 'dart:async';
import 'dart:convert';
import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/media/data/device_media_picker_repository.dart';
import 'package:ecommerce_fe/core/media/data/remote_media_repository.dart';
import 'package:ecommerce_fe/core/media/di/media_picker_providers.dart';
import 'package:ecommerce_fe/core/media/di/media_providers.dart';
import 'package:ecommerce_fe/core/media/domain/media_picker_repository.dart';
import 'package:ecommerce_fe/core/media/domain/media_repository.dart';
import 'package:ecommerce_fe/core/media/presentation/media_library_screen.dart';
import 'package:ecommerce_fe/core/media/presentation/media_reference_image.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/home/di/home_providers.dart';
import 'package:ecommerce_fe/features/home/domain/entities/product_entity.dart';
import 'package:ecommerce_fe/features/reviews/presentation/viewmodels/review_viewmodel.dart';
import 'package:ecommerce_fe/features/returns/presentation/viewmodels/return_request_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _id = 'aabbccdd-1234-4567-89ab-123456789abc';
Map<String, Object?> _metadata() => {
  'id': _id,
  'purpose': 'REVIEW',
  'contentType': 'image/jpeg',
  'sizeBytes': 3,
  'width': 12,
  'height': 10,
  'createdAt': '2026-12-21T10:00:00Z',
};
http.Response _json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json'},
);

class _Storage implements SessionStorage {
  @override
  Future<String?> readRefresh() async => null;
  @override
  Future<void> writeRefresh(String? token) async {}
}

Future<void> _login(ApiClient api) => api.authenticate('/auth/login', {
  'email': 'test@example.test',
  'password': 'Test1234',
});
http.Response _tokens([String access = 'access']) => _json({
  'accessToken': access,
  'refreshToken': 'refresh',
  'user': {'id': 'owner'},
});

class _Picker extends ImagePicker {
  XFile? file;
  PlatformException? error;
  Completer<XFile?>? pending;
  int calls = 0;
  ImageSource? source;
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    calls++;
    this.source = source;
    expect(maxWidth, 1600);
    expect(maxHeight, 1600);
    expect(requestFullMetadata, isFalse);
    if (error != null) throw error!;
    return pending == null ? file : pending!.future;
  }

  @override
  Future<LostDataResponse> retrieveLostData() async => LostDataResponse.empty();
}

class _Media implements MediaRepository {
  @override
  String? ownerId = 'owner';
  @override
  int sessionVersion = 1;
  @override
  bool isAuthenticated = true;
  List<MediaImageInfo> images = [];
  Uint8List imageBytes = Uint8List(0);
  int uploads = 0, reads = 0;
  int? failure;
  MediaPickerPurpose? lastPurpose;
  @override
  Future<List<MediaImageInfo>> listImages() async {
    if (failure != null) throw ApiException(failure!, 'Không tải được kho ảnh');
    return images;
  }

  @override
  Future<MediaImageInfo> uploadImage(
    Uint8List bytes,
    MediaPickerPurpose purpose,
  ) async {
    if (failure != null) throw ApiException(failure!, 'Không tải được ảnh');
    uploads++;
    lastPurpose = purpose;
    final info = MediaImageInfo(
      id: _id,
      purpose: purpose.name,
      sizeBytes: bytes.length,
      width: 1,
      height: 1,
      createdAt: DateTime.utc(2026),
    );
    images = [info];
    return info;
  }

  @override
  Future<Uint8List> readImage(String id) async {
    reads++;
    return imageBytes;
  }

  @override
  Future<void> deleteImage(String id) async {
    if (failure != null) throw ApiException(failure!, 'Không xóa được ảnh');
    images = images.where((image) => image.id != id).toList();
  }
}

class _Auth extends AuthViewModel {
  @override
  AuthState build() => const AuthState(isAuthenticated: true);
  void signedOut() => state = const AuthState();
}

class _UnavailableProducts extends MockProductRepository {
  @override
  Future<ProductEntity?> getProductById(String id) =>
      throw StateError('Image selection must not require a catalog lookup');
}

Widget _app(ProviderContainer container, {double scale = 1}) =>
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
        home: const MediaLibraryScreen(),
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
    'multipart upload retries with refreshed authentication and binary read uses session',
    () async {
      var posts = 0;
      final bytes = Uint8List.fromList([0, 255, 10, 20]);
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          if (request.url.path.endsWith('/auth/login')) return _tokens('old');
          if (request.url.path.endsWith('/auth/refresh')) return _tokens('new');
          if (request.method == 'POST') {
            posts++;
            expect(request.url.path, '/api/v1/media/images');
            expect(
              request.headers['content-type'],
              startsWith('multipart/form-data; boundary='),
            );
            final body = utf8.decode(request.bodyBytes, allowMalformed: true);
            expect(body, contains('name="purpose"'));
            expect(body, contains('RETURN_EVIDENCE'));
            expect(body, contains('name="file"; filename="photo.jpg"'));
            expect(request.bodyBytes, contains(255));
            expect(
              request.headers['authorization'],
              posts == 1 ? 'Bearer old' : 'Bearer new',
            );
            return posts == 1
                ? _json({'message': 'expired'}, 401)
                : _json(_metadata(), 201);
          }
          expect(request.headers['authorization'], 'Bearer new');
          if (request.method == 'DELETE') return http.Response('', 204);
          if (request.url.path.endsWith(_id)) {
            return http.Response.bytes(
              bytes,
              200,
              headers: {'content-type': 'image/jpeg'},
            );
          }
          return _json([_metadata()]);
        }),
      );
      await _login(api);
      final repo = RemoteMediaRepository(api);
      expect(
        (await repo.uploadImage(
          bytes,
          MediaPickerPurpose.returnEvidence,
        )).reference,
        'media:$_id',
      );
      expect(await repo.readImage(_id), bytes);
      expect((await repo.listImages()).single.id, _id);
      await repo.deleteImage(_id);
      expect(posts, 2);
    },
  );

  for (final operation in ['upload', 'read']) {
    test(
      '$operation response cannot cross logout/session replacement',
      () async {
        final response = Completer<http.Response>();
        final api = ApiClient(
          storage: _Storage(),
          client: MockClient(
            (request) async => request.url.path.endsWith('/auth/login')
                ? _tokens()
                : response.future,
          ),
        );
        await _login(api);
        final repository = RemoteMediaRepository(api);
        final future = operation == 'upload'
            ? repository.uploadImage(
                Uint8List.fromList([1]),
                MediaPickerPurpose.review,
              )
            : repository.readImage(_id);
        final checked = expectLater(
          future,
          throwsA(
            isA<ApiException>().having((error) => error.status, 'status', 401),
          ),
        );
        await api.clearSession();
        response.complete(_json(_metadata()));
        await checked;
      },
    );
  }

  test(
    'invalid-size files and unsupported visual search never upload',
    () async {
      var uploads = 0;
      final api = ApiClient(
        storage: _Storage(),
        client: MockClient((request) async {
          if (request.url.path.endsWith('/auth/login')) return _tokens();
          uploads++;
          return _json(_metadata());
        }),
      );
      await _login(api);
      final repository = RemoteMediaRepository(api);
      await expectLater(
        repository.uploadImage(Uint8List(0), MediaPickerPurpose.review),
        throwsA(isA<ApiException>()),
      );
      await expectLater(
        repository.uploadImage(
          Uint8List(8 * 1024 * 1024 + 1),
          MediaPickerPurpose.review,
        ),
        throwsA(isA<ApiException>()),
      );
      await expectLater(
        repository.uploadImage(Uint8List(1), MediaPickerPurpose.visualSearch),
        throwsA(isA<ApiException>()),
      );
      expect(uploads, 0);
    },
  );

  for (final source in MediaPickerSource.values) {
    test(
      'device $source returns uploaded reference instead of a temporary file path',
      () async {
        final media = _Media();
        final picker = _Picker()
          ..file = XFile.fromData(
            Uint8List.fromList([1, 2, 3]),
            name: 'photo.png',
          );
        final repository = DeviceMediaPickerRepository(media, picker: picker);
        expect(
          await repository.pickImage(MediaPickerPurpose.review, source: source),
          'media:$_id',
        );
        expect(
          picker.source,
          source == MediaPickerSource.gallery
              ? ImageSource.gallery
              : ImageSource.camera,
        );
        expect(media.lastPurpose, MediaPickerPurpose.review);
        expect(repository.hasRecoveredSelection, isFalse);
      },
    );
  }
  test(
    'cancelling picker is silent and no session never opens the picker',
    () async {
      final media = _Media();
      final picker = _Picker();
      final repository = DeviceMediaPickerRepository(media, picker: picker);
      expect(await repository.pickImage(MediaPickerPurpose.attachment), isNull);
      expect(media.uploads, 0);
      media.isAuthenticated = false;
      await expectLater(
        repository.pickImage(MediaPickerPurpose.attachment),
        throwsA(isA<ApiException>()),
      );
      expect(picker.calls, 1);
    },
  );
  test('permission denial becomes an actionable message', () async {
    final picker = _Picker()
      ..error = PlatformException(code: 'photo_access_denied');
    await expectLater(
      DeviceMediaPickerRepository(
        _Media(),
        picker: picker,
      ).pickImage(MediaPickerPurpose.review),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('Cài đặt'),
        ),
      ),
    );
  });
  test(
    'account change while native picker is open prevents upload to the new account',
    () async {
      final media = _Media();
      final picker = _Picker()..pending = Completer<XFile?>();
      final repository = DeviceMediaPickerRepository(media, picker: picker);
      final picking = repository.pickImage(MediaPickerPurpose.review);
      final checked = expectLater(
        picking,
        throwsA(
          isA<ApiException>().having((error) => error.status, 'status', 401),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      media.ownerId = 'different';
      media.sessionVersion++;
      picker.pending!.complete(
        XFile.fromData(Uint8List.fromList([1]), name: 'photo.jpg'),
      );
      await checked;
      expect(media.uploads, 0);
      expect(repository.hasRecoveredSelection, isFalse);
    },
  );
  test(
    'failed upload can be retried by its owner without reopening picker',
    () async {
      final media = _Media()..failure = 503;
      final picker = _Picker()
        ..file = XFile.fromData(Uint8List.fromList([1, 2]), name: 'photo.jpg');
      final repository = DeviceMediaPickerRepository(media, picker: picker);
      await expectLater(
        repository.pickImage(MediaPickerPurpose.attachment),
        throwsA(isA<ApiException>()),
      );
      expect(repository.hasRecoveredSelection, isTrue);
      media.failure = null;
      expect(await repository.uploadRecoveredSelection(), 'media:$_id');
      expect(picker.calls, 1);
      expect(repository.hasRecoveredSelection, isFalse);
    },
  );

  test(
    'attachment ViewModels use device photos without catalog and enforce five return photos',
    () async {
      final media = _Media();
      final picker = _Picker()
        ..file = XFile.fromData(Uint8List.fromList([1, 2]), name: 'photo.jpg');
      final container = ProviderContainer(
        overrides: [
          mediaPickerRepositoryProvider.overrideWithValue(
            DeviceMediaPickerRepository(media, picker: picker),
          ),
          productRepositoryProvider.overrideWithValue(_UnavailableProducts()),
        ],
      );
      addTearDown(container.dispose);
      final reviewProvider = reviewViewModelProvider('product');
      final reviewListener = container.listen(reviewProvider, (_, _) {});
      addTearDown(reviewListener.close);
      expect(
        await container.read(reviewProvider.notifier).pickReviewImage(),
        'media:$_id',
      );
      final returns = returnRequestViewModelProvider((
        orderId: 'order',
        firstItemId: 'product',
      ));
      final returnListener = container.listen(returns, (_, _) {});
      addTearDown(returnListener.close);
      for (var index = 0; index < 6; index++) {
        await container.read(returns.notifier).pickEvidencePhoto();
      }
      expect(container.read(returns).evidencePhotos.length, 5);
      expect(picker.calls, 6);
      expect(media.lastPurpose, MediaPickerPurpose.returnEvidence);
    },
  );

  for (final scale in [1.0, 1.5]) {
    for (final state in ['empty', 'error', 'populated']) {
      testWidgets('private media library $state at 320px text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final media = _Media();
        media.imageBytes = (await rootBundle.load(
          'assets/branding/neora-mark.png',
        )).buffer.asUint8List();
        if (state == 'error') media.failure = 503;
        if (state == 'populated') {
          await media.uploadImage(
            Uint8List.fromList([1]),
            MediaPickerPurpose.attachment,
          );
        }
        final picker = _Picker()
          ..file = XFile.fromData(
            Uint8List.fromList([1, 2, 3]),
            name: 'photo.png',
          );
        final container = ProviderContainer(
          overrides: [
            mediaRepositoryProvider.overrideWithValue(media),
            mediaPickerRepositoryProvider.overrideWithValue(
              DeviceMediaPickerRepository(media, picker: picker),
            ),
            authViewModelProvider.overrideWith(_Auth.new),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(_app(container, scale: scale));
        await tester.pumpAndSettle();
        if (state == 'error') {
          expect(find.text('Không tải được kho ảnh'), findsOneWidget);
          media.failure = null;
          await tester.tap(find.text('Thử lại'));
          await tester.pumpAndSettle();
        }
        if (state != 'populated') {
          expect(find.text('Bạn chưa tải ảnh nào lên.'), findsOneWidget);
          await tester.tap(find.text('Thêm ảnh'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Chọn từ thư viện'));
          await tester.pumpAndSettle();
          expect(media.uploads, 1);
        }
        expect(find.byType(MediaReferenceImage), findsOneWidget);
        await tester.tap(find.byTooltip('Xóa ảnh'));
        await tester.pumpAndSettle();
        expect(find.text('Xóa ảnh này?'), findsOneWidget);
        await tester.tap(find.text('Xóa ảnh'));
        await tester.pumpAndSettle();
        expect(media.images, isEmpty);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
  testWidgets('logout removes private images and blocks further reads', (
    tester,
  ) async {
    final media = _Media();
    media.imageBytes = (await rootBundle.load(
      'assets/branding/neora-mark.png',
    )).buffer.asUint8List();
    await media.uploadImage(
      Uint8List.fromList([1]),
      MediaPickerPurpose.attachment,
    );
    final container = ProviderContainer(
      overrides: [
        mediaRepositoryProvider.overrideWithValue(media),
        authViewModelProvider.overrideWith(_Auth.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container));
    await tester.pumpAndSettle();
    expect(find.byType(MediaReferenceImage), findsOneWidget);
    (container.read(authViewModelProvider.notifier) as _Auth).signedOut();
    await tester.pumpAndSettle();
    expect(find.byType(MediaReferenceImage), findsNothing);
    expect(find.text('Thêm ảnh'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
