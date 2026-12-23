import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../home/di/home_providers.dart';
import '../domain/entities/remote_return.dart';

final returnApiRepositoryProvider = Provider<ReturnApiRepository?>(
  (ref) => null,
);
final returnEligibilityProvider = FutureProvider.autoDispose
    .family<ReturnEligibility, String>((ref, orderId) {
      ref.watch(authViewModelProvider.select((s) => s.isAuthenticated));
      return ref.watch(returnApiRepositoryProvider)!.eligibility(orderId);
    }, retry: (_, _) => null);
final returnHistoryProvider = FutureProvider.autoDispose
    .family<ReturnPage, ({String orderId, int page})>((ref, key) {
      ref.watch(authViewModelProvider.select((s) => s.isAuthenticated));
      return ref
          .watch(returnApiRepositoryProvider)!
          .list(key.orderId, page: key.page);
    }, retry: (_, _) => null);
final returnDetailProvider = FutureProvider.autoDispose
    .family<RemoteReturn, String>((ref, id) {
      ref.watch(authViewModelProvider.select((s) => s.isAuthenticated));
      return ref.watch(returnApiRepositoryProvider)!.get(id);
    }, retry: (_, _) => null);
final returnProductProvider = FutureProvider.autoDispose.family(
  (ref, String id) => ref.watch(productRepositoryProvider).getProductById(id),
  retry: (_, _) => null,
);
typedef ReturnImageKey = ({String requestId, String imageId, Object session});
final returnEvidenceProvider = FutureProvider.autoDispose
    .family<Uint8List, ReturnImageKey>((ref, key) {
      ref.watch(authViewModelProvider.select((s) => s.isAuthenticated));
      final repository = ref.watch(returnApiRepositoryProvider);
      if (repository == null || repository.sessionIdentity != key.session) {
        throw const ApiException(401, 'Phiên đăng nhập đã thay đổi.');
      }
      return repository.readEvidence(key.requestId, key.imageId);
    }, retry: (_, _) => null);
