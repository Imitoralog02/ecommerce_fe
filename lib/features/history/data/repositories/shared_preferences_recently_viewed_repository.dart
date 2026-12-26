import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../data/local/demo_entity_codec.dart';
import '../../../home/domain/entities/product_entity.dart';
import '../../../home/domain/repositories/product_repository.dart';
import '../../domain/repositories/recently_viewed_repository.dart';

/// Device-local history of public product snapshots, never a source of checkout prices.
class SharedPreferencesRecentlyViewedRepository
    implements RecentlyViewedRepository, RecentlyViewedRefresher {
  SharedPreferencesRecentlyViewedRepository(this.preferences, this.products);

  static const storageKey = 'recently_viewed_products_v2';
  static const maxItems = 50;
  final SharedPreferences preferences;
  final ProductRepository products;

  @override
  List<ProductEntity> load() {
    final raw = preferences.getString(storageKey);
    if (raw == null) return const [];
    try {
      final data = jsonDecode(raw);
      if (data is! List) return const [];
      final restored = <ProductEntity>[];
      final seen = <String>{};
      for (final row in data.take(maxItems)) {
        try {
          // Reuse only the public snapshot codec; no mock catalog is consulted.
          final product = DemoEntityCodec.productFromJson(row);
          if (product.id.isNotEmpty && seen.add(product.id)) {
            restored.add(product);
          }
        } catch (_) {
          /* One corrupt snapshot must not discard the other entries. */
        }
      }
      return List.unmodifiable(restored);
    } catch (_) {
      return const [];
    }
  }

  @override
  void save(List<ProductEntity> items) {
    final seen = <String>{};
    final snapshots = items
        .where((p) => p.id.isNotEmpty && seen.add(p.id))
        .take(maxItems)
        .map(DemoEntityCodec.productToJson)
        .toList();
    preferences.setString(storageKey, jsonEncode(snapshots));
  }

  @override
  Future<List<ProductEntity>> refresh(List<ProductEntity> items) async {
    var ids = items.map((p) => p.id).toList();
    if (!preferences.containsKey(storageKey) && ids.isEmpty) {
      // Migrate persisted legacy IDs using the real catalog; never seed its demo defaults.
      try {
        final legacy = jsonDecode(
          preferences.getString('demo_recently_viewed_v1') ?? '[]',
        );
        if (legacy is List) ids = legacy.whereType<String>().toList();
      } catch (_) {
        /* No usable legacy history. */
      }
    }
    ids = ids.where((id) => id.isNotEmpty).toSet().take(maxItems).toList();
    final current = <ProductEntity>[];
    for (var start = 0; start < ids.length; start += 5) {
      final batch = await Future.wait(
        ids.skip(start).take(5).map(products.getProductById),
      );
      current.addAll(
        batch.whereType<ProductEntity>().where((p) => p.isAvailable),
      );
    }
    return current;
  }
}
