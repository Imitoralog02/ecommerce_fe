import 'dart:typed_data';
import 'package:intl/intl.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_models.dart';
import '../../domain/entities/review_entity.dart';
import '../../domain/repositories/review_api_repository.dart';

class RemoteReviewRepository implements ReviewApiRepository {
  RemoteReviewRepository(this.api);
  final ApiClient api;
  ReviewEntity _review(dynamic value) {
    final data = asMap(value);
    final id = data['id'] as String;
    return ReviewEntity(
      id: id,
      userName: data['buyerLabel'] as String? ?? 'Khách hàng NÉORA',
      userAvatar: '',
      rating: (data['rating'] as num).toDouble(),
      date: DateFormat(
        'dd/MM/yyyy',
      ).format(DateTime.parse(data['createdAt'] as String).toLocal()),
      purchasedSize: 'Size ${data['purchasedSize']}',
      purchasedColor: data['purchasedColor'] as String,
      buyerHeight: data['heightCm'] == null ? '' : '${data['heightCm']}cm',
      buyerWeight: data['weightKg'] == null ? '' : '${data['weightKg']}kg',
      fitFeedback: switch (data['fit']) {
        'SMALL' => 'Hơi chật',
        'LARGE' => 'Hơi rộng',
        _ => 'Vừa vặn hoàn hảo',
      },
      comment: data['comment'] as String,
      sellerReply: data['shopReply'] as String?,
      reviewImages: asList(
        data['imageIds'],
      ).map((image) => 'review-image:$id/$image').toList(),
      helpfulCount: (data['helpfulCount'] as num).toInt(),
      isHelpful: data['helpfulByMe'] == true,
      isOwn: data['mine'] == true,
      verifiedPurchase: data['verifiedPurchase'] == true,
    );
  }

  @override
  Future<ReviewPage> getReviews(
    String productId, {
    int page = 0,
    ReviewFilter filter = ReviewFilter.all,
  }) async {
    final data = asMap(
      await api.get(
        '/products/${Uri.encodeComponent(productId)}/reviews',
        query: {'page': '$page', 'size': '20', 'filter': filter.apiValue},
      ),
    );
    final summary = asMap(data['summary']);
    return ReviewPage(
      content: asList(data['content']).map(_review).toList(),
      page: (data['page'] as num).toInt(),
      totalPages: (data['totalPages'] as num).toInt(),
      totalElements: (data['totalElements'] as num).toInt(),
      summary: ReviewSummary(
        count: (summary['count'] as num).toInt(),
        average: (summary['averageRating'] as num).toDouble(),
        ratingCounts: asMap(
          summary['ratingCounts'],
        ).map((key, value) => MapEntry(int.parse(key), (value as num).toInt())),
      ),
    );
  }

  @override
  Future<ReviewEntity> submit(ReviewSubmission submission) async {
    final imageIds = submission.images.map((image) {
      if (!RegExp(r'^media:[a-fA-F0-9-]{36}$').hasMatch(image)) {
        throw const ApiException(
          400,
          'Vui lòng tải ảnh lên kho trước khi gửi đánh giá.',
        );
      }
      return image.substring(6);
    }).toList();
    return _review(
      await api.post(
        '/products/${Uri.encodeComponent(submission.productId)}/reviews',
        {
          'orderId': submission.orderId,
          'selectedSize': submission.size,
          'selectedColor': submission.color,
          'rating': submission.rating,
          'comment': submission.comment,
          'fit': submission.fit,
          'heightCm': submission.heightCm,
          'weightKg': submission.weightKg,
          'imageIds': imageIds,
          'publishImages': submission.publishImages,
        },
      ),
    );
  }

  @override
  Future<ReviewEntity> setHelpful(String id, bool helpful) async => _review(
    helpful
        ? await api.put('/reviews/${Uri.encodeComponent(id)}/helpful', {})
        : await api.delete('/reviews/${Uri.encodeComponent(id)}/helpful'),
  );
  @override
  Future<void> deleteReview(String id) async {
    await api.delete('/reviews/${Uri.encodeComponent(id)}');
  }

  @override
  Future<Uint8List> readPublishedImage(
    String reviewId,
    String imageId,
  ) => api.getImageBytes(
    '/reviews/${Uri.encodeComponent(reviewId)}/images/${Uri.encodeComponent(imageId)}',
  );
}
