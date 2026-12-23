import 'dart:typed_data';
import '../entities/review_entity.dart';

enum ReviewFilter { all, images, fiveStars, measured }

extension ReviewFilterQuery on ReviewFilter {
  String get apiValue => switch (this) {
    ReviewFilter.all => 'ALL',
    ReviewFilter.images => 'WITH_IMAGES',
    ReviewFilter.fiveStars => 'FIVE_STARS',
    ReviewFilter.measured => 'MEASURED',
  };
}

class ReviewSummary {
  const ReviewSummary({
    required this.count,
    required this.average,
    required this.ratingCounts,
  });
  final int count;
  final double average;
  final Map<int, int> ratingCounts;
}

class ReviewPage {
  const ReviewPage({
    required this.content,
    required this.page,
    required this.totalPages,
    required this.totalElements,
    required this.summary,
  });
  final List<ReviewEntity> content;
  final int page, totalPages, totalElements;
  final ReviewSummary summary;
}

class ReviewSubmission {
  const ReviewSubmission({
    required this.productId,
    required this.orderId,
    required this.size,
    required this.color,
    required this.rating,
    required this.comment,
    required this.fit,
    this.heightCm,
    this.weightKg,
    this.images = const [],
    this.publishImages = false,
  });
  final String productId, orderId, size, color, comment, fit;
  final int rating;
  final int? heightCm, weightKg;
  final List<String> images;
  final bool publishImages;
}

abstract interface class ReviewApiRepository {
  Future<ReviewPage> getReviews(
    String productId, {
    int page = 0,
    ReviewFilter filter = ReviewFilter.all,
  });
  Future<ReviewEntity> submit(ReviewSubmission submission);
  Future<ReviewEntity> setHelpful(String id, bool helpful);
  Future<void> deleteReview(String id);
  Future<Uint8List> readPublishedImage(String reviewId, String imageId);
}
