import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../features/auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../network/api_client.dart';
import '../domain/media_repository.dart';

final mediaRepositoryProvider = Provider<MediaRepository?>((ref) => null);

final mediaSessionProvider = Provider((ref) {
  final auth = ref.watch(authViewModelProvider);
  final repository = ref.watch(mediaRepositoryProvider);
  return (
    authenticated: auth.isAuthenticated && repository?.isAuthenticated == true,
    owner: repository?.ownerId,
    version: repository?.sessionVersion ?? -1,
  );
});

final mediaImagesProvider = FutureProvider.autoDispose<List<MediaImageInfo>>((
  ref,
) {
  final session = ref.watch(mediaSessionProvider);
  final repository = ref.watch(mediaRepositoryProvider);
  if (!session.authenticated || repository == null) {
    throw const ApiException(401, 'Vui lòng đăng nhập để xem ảnh của bạn.');
  }
  return repository.listImages();
}, retry: (count, error) => null);

typedef PrivateImageKey = ({String id, String owner, int sessionVersion});
final privateImageBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, PrivateImageKey>((ref, key) {
      final session = ref.watch(mediaSessionProvider);
      final repository = ref.watch(mediaRepositoryProvider);
      if (!session.authenticated ||
          repository == null ||
          session.owner != key.owner ||
          session.version != key.sessionVersion) {
        throw const ApiException(401, 'Phiên đăng nhập đã thay đổi.');
      }
      return repository.readImage(key.id);
    }, retry: (count, error) => null);
