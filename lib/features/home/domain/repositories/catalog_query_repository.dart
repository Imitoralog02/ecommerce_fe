import '../entities/product_entity.dart';

class CatalogCategory {
  const CatalogCategory({required this.name, required this.productCount});
  final String name;
  final int productCount;
}

abstract interface class CatalogQueryRepository {
  Future<List<ProductEntity>> searchProducts({
    String keyword = '',
    String? category,
  });
  Future<List<CatalogCategory>> getCategories();
}
