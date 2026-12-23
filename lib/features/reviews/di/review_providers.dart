import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/mock_review_repository.dart';
import '../domain/repositories/review_repository.dart';
import '../domain/repositories/review_api_repository.dart';
import 'dart:typed_data';

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return MockReviewRepository();
});

final reviewApiRepositoryProvider = Provider<ReviewApiRepository?>(
  (ref) => null,
);
final publishedReviewImageProvider = FutureProvider.autoDispose
    .family<Uint8List, ({String reviewId, String imageId})>((ref, key) {
      final repository = ref.watch(reviewApiRepositoryProvider);
      if (repository == null) throw StateError('Review API is not configured');
      return repository.readPublishedImage(key.reviewId, key.imageId);
    }, retry: (count, error) => null);
