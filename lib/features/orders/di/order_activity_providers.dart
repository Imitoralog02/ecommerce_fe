import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../domain/entities/order_activity.dart';
import '../domain/repositories/order_activity_repository.dart';
import '../presentation/viewmodels/order_viewmodel.dart';
import 'order_providers.dart';

final orderActivityRepositoryProvider = Provider<OrderActivityRepository?>((
  ref,
) {
  final repository = ref.watch(orderRepositoryProvider);
  return repository is OrderActivityRepository
      ? repository as OrderActivityRepository
      : null;
});

final orderEventsProvider = FutureProvider.autoDispose
    .family<List<OrderStatusEvent>, String>((ref, orderId) {
      // Re-fetch after order polling/cancellation and session replacement.
      ref.watch(authViewModelProvider.select((state) => state.isAuthenticated));
      ref.watch(
        orderViewModelProvider.select((state) => state.findById(orderId)),
      );
      final repository = ref.watch(orderActivityRepositoryProvider);
      return repository == null
          ? Future.value([])
          : repository.getEvents(orderId);
    }, retry: (retryCount, error) => null);

final codReceiptProvider = FutureProvider.autoDispose
    .family<CodReceipt, String>((ref, orderId) {
      ref.watch(authViewModelProvider.select((state) => state.isAuthenticated));
      ref.watch(
        orderViewModelProvider.select((state) => state.findById(orderId)),
      );
      final repository = ref.watch(orderActivityRepositoryProvider);
      if (repository == null) throw StateError('COD API is not configured');
      return repository.getCodReceipt(orderId);
    }, retry: (retryCount, error) => null);
