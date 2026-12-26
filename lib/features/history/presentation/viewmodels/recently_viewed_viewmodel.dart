import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../home/domain/entities/product_entity.dart';
import '../../di/history_providers.dart';
import '../../domain/repositories/recently_viewed_repository.dart';

class RecentlyViewedState {
  final List<ProductEntity> items;
  final bool isRefreshing;
  final String? errorMessage;

  const RecentlyViewedState({
    this.items = const [],
    this.isRefreshing = false,
    this.errorMessage,
  });

  RecentlyViewedState copyWith({List<ProductEntity>? items}) {
    return RecentlyViewedState(items: items ?? this.items);
  }
}

class RecentlyViewedViewModel extends Notifier<RecentlyViewedState> {
  int _revision = 0;
  @override
  RecentlyViewedState build() {
    Future.microtask(refresh);
    return RecentlyViewedState(
      items: ref.read(recentlyViewedRepositoryProvider).load(),
    );
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    final repository = ref.read(recentlyViewedRepositoryProvider);
    if (repository is! RecentlyViewedRefresher) return;
    final revision = ++_revision;
    final items = state.items;
    state = RecentlyViewedState(items: items, isRefreshing: true);
    try {
      final current = await (repository as RecentlyViewedRefresher).refresh(
        items,
      );
      if (!ref.mounted || revision != _revision) return;
      _save(current);
    } catch (_) {
      if (!ref.mounted || revision != _revision) return;
      state = RecentlyViewedState(
        items: items,
        errorMessage:
            'Chưa cập nhật được lịch sử. Đang giữ dữ liệu đã lưu trên thiết bị.',
      );
    }
  }

  void _save(List<ProductEntity> items) {
    _revision++;
    ref.read(recentlyViewedRepositoryProvider).save(items);
    state = RecentlyViewedState(items: items);
  }

  void recordView(ProductEntity product) {
    final currentList = List<ProductEntity>.from(state.items);
    // Remove if already exists so we can move it to the front
    currentList.removeWhere((p) => p.id == product.id);
    currentList.insert(0, product);
    _save(currentList.take(50).toList());
  }

  void removeItem(String productId) {
    final currentList = List<ProductEntity>.from(state.items);
    currentList.removeWhere((p) => p.id == productId);
    _save(currentList);
  }

  void clearAll() {
    _save(const []);
  }
}

final recentlyViewedViewModelProvider =
    NotifierProvider<RecentlyViewedViewModel, RecentlyViewedState>(
      RecentlyViewedViewModel.new,
    );
