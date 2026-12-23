import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/product_entity.dart';
import 'home_providers.dart';

final featuredProductsProvider =
    FutureProvider.autoDispose<List<ProductEntity>>((ref) {
      return ref.watch(productRepositoryProvider).getFeaturedProducts();
    }, retry: (retryCount, error) => null);
