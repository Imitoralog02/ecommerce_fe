import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/catalog_search_providers.dart';

class CatalogCategoryStatus extends ConsumerWidget {
  const CatalogCategoryStatus({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(catalogQueryRepositoryProvider) == null) {
      return const SizedBox.shrink();
    }
    final categories = ref.watch(catalogCategoriesProvider);
    if (categories.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Text('Đang tải danh mục…', style: TextStyle(fontSize: 12)),
      );
    }
    if (categories.hasError) {
      return TextButton.icon(
        onPressed: () => ref.invalidate(catalogCategoriesProvider),
        icon: const Icon(Icons.refresh, size: 18),
        label: const Text(
          'Không tải được danh mục. Thử lại',
          style: TextStyle(fontSize: 12),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
