import '../../domain/entities/search_suggestions.dart';
import '../../../../data/local/demo_preferences_store.dart';
import '../../../home/domain/repositories/product_repository.dart';
import '../../domain/entities/visual_search_result.dart';
import '../../domain/repositories/search_repository.dart';

class MockSearchRepository implements SearchRepository {
  MockSearchRepository(this._productRepository, [this._store]) {
    final saved = _store?.read(_recentKey);
    if (saved is List) {
      _recent = saved.whereType<String>().toList();
    }
    if (_store?.read(_historyVersionKey) != 2) {
      // Older versions appended these defaults to the user's actual searches.
      // Remove only the complete known suffix, not individual matching queries.
      final offset = _recent.length - _legacySeeds.length;
      if (offset >= 0 &&
          List.generate(
            _legacySeeds.length,
            (index) => _recent[offset + index] == _legacySeeds[index],
          ).every((matches) => matches)) {
        _recent = _recent.take(offset).toList();
      }
      _store?.write(_recentKey, _recent);
      _store?.write(_historyVersionKey, 2);
    }
  }

  final ProductRepository _productRepository;
  final DemoPreferencesStore? _store;
  static const _recentKey = 'demo_recent_searches_v1';
  static const _historyVersionKey = 'recent_searches_version';

  List<String> _recent = const [];

  static const _legacySeeds = [
    'Đầm hoa midi',
    'Hoodie lavender',
    'Túi da khoá vàng',
    'Sneaker trắng',
  ];

  @override
  SearchSuggestions loadSuggestions() => SearchSuggestions(
    recentSearches: List.unmodifiable(_recent),
    trendingSearches: const [],
  );

  @override
  void saveRecentSearches(List<String> searches) {
    _recent = List<String>.from(searches);
    _store?.write(_recentKey, _recent);
    _store?.write(_historyVersionKey, 2);
  }

  @override
  Future<VisualSearchResult> searchByImage(String imagePath) async {
    final products = await _productRepository.getFeaturedProducts();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final matching = products
        .where((product) => product.imagePath == imagePath)
        .toList();
    return VisualSearchResult(
      detectedLabel: matching.isEmpty
          ? 'Không có sản phẩm phù hợp'
          : matching.first.title,
      confidence: matching.isEmpty ? 0 : 1,
      products: List.unmodifiable(matching),
    );
  }
}
