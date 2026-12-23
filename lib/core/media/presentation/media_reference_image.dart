import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../di/media_providers.dart';
import '../../../features/reviews/di/review_providers.dart';
import '../../../features/returns/di/return_api_providers.dart';

class MediaReferenceImage extends ConsumerWidget {
  const MediaReferenceImage(
    this.reference, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });
  final String reference;
  final BoxFit fit;
  final double? width, height;
  Widget _placeholder() => SizedBox(
    width: width,
    height: height,
    child: const Center(child: Icon(Icons.image_not_supported_outlined)),
  );
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (reference.startsWith('assets/')) {
      return Image.asset(
        reference,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    if (reference.startsWith('review-image:')) {
      final ids = reference.substring(13).split('/');
      if (ids.length != 2 ||
          ids.any((id) => !RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id))) {
        return _placeholder();
      }
      final key = (reviewId: ids[0], imageId: ids[1]);
      final image = ref.watch(publishedReviewImageProvider(key));
      return image.when(
        data: (bytes) => Image.memory(
          bytes,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (_, _, _) => _placeholder(),
        ),
        loading: () => SizedBox(
          width: width,
          height: height,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        error: (_, _) => GestureDetector(
          onTap: () => ref.invalidate(publishedReviewImageProvider(key)),
          child: _placeholder(),
        ),
      );
    }
    if (reference.startsWith('return-image:')) {
      final ids = reference.substring(13).split('/');
      final repository = ref.watch(returnApiRepositoryProvider);
      ref.watch(mediaSessionProvider);
      if (repository == null ||
          ids.length != 2 ||
          ids.any((id) => !RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id))) {
        return _placeholder();
      }
      final key = (
        requestId: ids[0],
        imageId: ids[1],
        session: repository.sessionIdentity,
      );
      return ref
          .watch(returnEvidenceProvider(key))
          .when(
            skipLoadingOnRefresh: false,
            skipLoadingOnReload: false,
            data: (bytes) => Image.memory(
              bytes,
              key: ValueKey(key),
              fit: fit,
              width: width,
              height: height,
              errorBuilder: (_, _, _) => _placeholder(),
            ),
            loading: () => SizedBox(
              width: width,
              height: height,
              child: const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            error: (_, _) => GestureDetector(
              onTap: () => ref.invalidate(returnEvidenceProvider(key)),
              child: _placeholder(),
            ),
          );
    }
    final session = ref.watch(mediaSessionProvider);
    final repository = ref.watch(mediaRepositoryProvider);
    if (!reference.startsWith('media:') ||
        !session.authenticated ||
        repository?.ownerId == null) {
      return _placeholder();
    }
    final key = (
      id: reference.substring(6),
      owner: repository!.ownerId!,
      sessionVersion: repository.sessionVersion,
    );
    final image = ref.watch(privateImageBytesProvider(key));
    return image.when(
      skipLoadingOnRefresh: false,
      skipLoadingOnReload: false,
      data: (bytes) => Image.memory(
        bytes,
        key: ValueKey(key),
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => _placeholder(),
      ),
      loading: () => SizedBox(
        width: width,
        height: height,
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (_, _) => GestureDetector(
        onTap: () => ref.invalidate(privateImageBytesProvider(key)),
        child: Tooltip(
          message: 'Không tải được ảnh. Chạm để thử lại',
          child: _placeholder(),
        ),
      ),
    );
  }
}
