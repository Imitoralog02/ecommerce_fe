import 'dart:async';
import 'dart:convert';
import 'package:ecommerce_fe/features/history/data/repositories/shared_preferences_recently_viewed_repository.dart';
import 'package:ecommerce_fe/features/history/di/history_providers.dart';
import 'package:ecommerce_fe/features/history/presentation/viewmodels/recently_viewed_viewmodel.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/home/domain/entities/product_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Catalog extends MockProductRepository {
  final items = <String, ProductEntity>{};
  Future<ProductEntity?> Function(String)? pending;
  @override
  Future<ProductEntity?> getProductById(String id) async {
    if (pending != null) return pending!(id);
    return items[id];
  }
}

ProductEntity _newProduct([String id = 'new-admin-uuid']) =>
    MockProductRepository.mockCatalog.first.copyWith(
      id: id,
      title: 'Hàng tạo mới từ admin',
      price: 123456,
      imagePaths: [
        'https://example.test/one.jpg',
        'https://example.test/two.jpg',
      ],
    );
Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'fresh device has no invented views and admin-created snapshots survive restart',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final catalog = _Catalog();
      final repo = SharedPreferencesRecentlyViewedRepository(prefs, catalog);
      expect(repo.load(), isEmpty);
      expect(await repo.refresh([]), isEmpty);
      final product = _newProduct();
      repo.save([product]);
      await _tick();
      final restored = SharedPreferencesRecentlyViewedRepository(
        prefs,
        catalog,
      ).load().single;
      expect(restored.id, product.id);
      expect(restored.price, 123456);
      expect(restored.galleryImagePaths, product.galleryImagePaths);
      repo.save([]);
      expect(
        SharedPreferencesRecentlyViewedRepository(prefs, catalog).load(),
        isEmpty,
      );
    },
  );
  test(
    'revalidation updates current products and removes hidden/missing entries',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final catalog = _Catalog();
      final repo = SharedPreferencesRecentlyViewedRepository(prefs, catalog);
      final a = _newProduct('a'), b = _newProduct('b');
      repo.save([a, b]);
      catalog.items['a'] = a.copyWith(price: 99999);
      final refreshed = await repo.refresh(repo.load());
      repo.save(refreshed);
      expect(refreshed.single.id, 'a');
      expect(refreshed.single.price, 99999);
      expect(repo.load().single.id, 'a');
    },
  );
  test(
    'legacy IDs resolve against the real catalog rather than demo IDs',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'demo_recently_viewed_v1',
        jsonEncode(['new-admin-uuid', 'missing']),
      );
      final catalog = _Catalog()..items['new-admin-uuid'] = _newProduct();
      final repo = SharedPreferencesRecentlyViewedRepository(prefs, catalog);
      expect((await repo.refresh(repo.load())).single.id, 'new-admin-uuid');
      repo.save([]);
      expect(await repo.refresh([]), isEmpty);
    },
  );
  test('deduplication/cap and corrupt storage never seed demo data', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = SharedPreferencesRecentlyViewedRepository(prefs, _Catalog());
    await prefs.setString(
      SharedPreferencesRecentlyViewedRepository.storageKey,
      'invalid json',
    );
    expect(repo.load(), isEmpty);
    repo.save([
      _newProduct(),
      _newProduct(),
      ...List.generate(60, (i) => _newProduct('p$i')),
    ]);
    expect(repo.load(), hasLength(50));
    expect(repo.load().map((p) => p.id).toSet(), hasLength(50));
  });
  test('late revalidation cannot resurrect cleared history', () async {
    final prefs = await SharedPreferences.getInstance();
    final response = Completer<ProductEntity?>();
    final catalog = _Catalog()..pending = (_) => response.future;
    final repo = SharedPreferencesRecentlyViewedRepository(prefs, catalog)
      ..save([_newProduct()]);
    final container = ProviderContainer(
      overrides: [recentlyViewedRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(recentlyViewedViewModelProvider);
    await _tick();
    expect(
      container.read(recentlyViewedViewModelProvider).isRefreshing,
      isTrue,
    );
    container.read(recentlyViewedViewModelProvider.notifier).clearAll();
    response.complete(_newProduct());
    await _tick();
    await _tick();
    expect(container.read(recentlyViewedViewModelProvider).items, isEmpty);
    expect(repo.load(), isEmpty);
  });
}
