import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/di/home_providers.dart';
import '../../home/domain/entities/product_entity.dart';
import '../../home/domain/repositories/catalog_query_repository.dart';

const demoCatalogCategories = [
  'Tất cả',
  'Đầm',
  'Sơ mi',
  'Áo thun',
  'Áo len',
  'Hoodie',
  'Túi',
  'Giày',
];

final catalogQueryRepositoryProvider = Provider<CatalogQueryRepository?>((ref) {
  final repository = ref.watch(productRepositoryProvider);
  return repository is CatalogQueryRepository
      ? repository as CatalogQueryRepository
      : null;
});

typedef CatalogSearchQuery = ({String keyword, String category});

final catalogSearchProvider = FutureProvider.autoDispose
    .family<List<ProductEntity>, CatalogSearchQuery>((ref, query) {
      final repository = ref.watch(catalogQueryRepositoryProvider);
      if (repository == null) throw StateError('Catalog API is not configured');
      return repository.searchProducts(
        keyword: query.keyword.trim(),
        category: query.category == 'Tất cả' ? null : query.category,
      );
    }, retry: (retryCount, error) => null);

final catalogCategoriesProvider =
    FutureProvider.autoDispose<List<CatalogCategory>>((ref) {
      return ref.watch(catalogQueryRepositoryProvider)?.getCategories() ??
          Future.value([]);
    }, retry: (retryCount, error) => null);

final catalogCategoryNamesProvider = Provider.autoDispose<List<String>>((ref) {
  if (ref.watch(catalogQueryRepositoryProvider) == null) {
    return demoCatalogCategories;
  }
  final categories = ref.watch(catalogCategoriesProvider).asData?.value ?? [];
  return [
    'Tất cả',
    ...categories
        .map((category) => category.name)
        .where((name) => name.isNotEmpty && name != 'Tất cả')
        .toSet(),
  ];
});
