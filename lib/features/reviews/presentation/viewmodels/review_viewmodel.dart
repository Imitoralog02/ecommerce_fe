import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';

import '../../../../core/media/di/media_picker_providers.dart';
import '../../../../core/media/domain/media_picker_repository.dart';
import '../../../home/di/home_providers.dart';
import '../../../home/domain/entities/product_entity.dart';
import '../../di/review_providers.dart';
import '../../domain/entities/review_entity.dart';
import '../../domain/repositories/review_api_repository.dart';
export '../../domain/repositories/review_api_repository.dart';

class ReviewState {
  const ReviewState({
    this.reviews = const [],
    this.selectedFilter = ReviewFilter.all,
    this.isRemote = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.actionError,
    this.page = -1,
    this.totalPages = 0,
    this.totalElements = 0,
    this.summary,
    this.busyReviewIds = const {},
  });

  final List<ReviewEntity> reviews;
  final ReviewFilter selectedFilter;
  final bool isRemote, isLoading, isLoadingMore;
  final String? errorMessage, actionError;
  final int page, totalPages, totalElements;
  final ReviewSummary? summary;
  final Set<String> busyReviewIds;
  bool get hasMore => page + 1 < totalPages;

  int totalCount(ProductEntity product) => isRemote
      ? (summary?.count ?? 0)
      : product.reviewCount +
            reviews
                .where(
                  (review) =>
                      !review.id.startsWith('rev_') &&
                      !review.id.startsWith('seed_'),
                )
                .length;

  double averageRating(ProductEntity product) {
    if (isRemote) return summary?.average ?? 0;
    final submitted = reviews
        .where(
          (review) =>
              !review.id.startsWith('rev_') && !review.id.startsWith('seed_'),
        )
        .toList();
    if (submitted.isEmpty) return product.rating;
    return (product.rating * product.reviewCount +
            submitted.fold<double>(0, (sum, review) => sum + review.rating)) /
        (product.reviewCount + submitted.length);
  }

  List<ReviewEntity> get filteredReviews => isRemote
      ? reviews
      : switch (selectedFilter) {
          ReviewFilter.images =>
            reviews.where((review) => review.reviewImages.isNotEmpty).toList(),
          ReviewFilter.fiveStars =>
            reviews.where((review) => review.rating >= 5).toList(),
          ReviewFilter.measured =>
            reviews.where((review) => review.buyerHeight.isNotEmpty).toList(),
          ReviewFilter.all => reviews,
        };

  ReviewState copyWith({
    List<ReviewEntity>? reviews,
    ReviewFilter? selectedFilter,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    String? actionError,
    bool clearError = false,
    bool clearActionError = false,
    int? page,
    int? totalPages,
    int? totalElements,
    ReviewSummary? summary,
    Set<String>? busyReviewIds,
  }) => ReviewState(
    reviews: reviews ?? this.reviews,
    selectedFilter: selectedFilter ?? this.selectedFilter,
    isRemote: isRemote,
    isLoading: isLoading ?? this.isLoading,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    actionError: clearActionError ? null : (actionError ?? this.actionError),
    page: page ?? this.page,
    totalPages: totalPages ?? this.totalPages,
    totalElements: totalElements ?? this.totalElements,
    summary: summary ?? this.summary,
    busyReviewIds: busyReviewIds ?? this.busyReviewIds,
  );
}

class ReviewViewModel extends Notifier<ReviewState> {
  ReviewViewModel(this.productId);

  final String productId;
  int _generation = 0;

  @override
  ReviewState build() {
    _generation++;
    final api = ref.watch(reviewApiRepositoryProvider);
    if (api != null) {
      ref.watch(authViewModelProvider.select((auth) => auth.isAuthenticated));
      Future.microtask(() {
        if (ref.mounted) unawaited(refresh());
      });
      return const ReviewState(isRemote: true, isLoading: true);
    }
    return ReviewState(
      reviews: ref.read(reviewRepositoryProvider).load(productId),
    );
  }

  Future<void> refresh({bool loadMore = false}) async {
    final api = ref.read(reviewApiRepositoryProvider);
    if (api == null ||
        (loadMore &&
            (state.isLoading || state.isLoadingMore || !state.hasMore))) {
      return;
    }
    final generation = ++_generation;
    final page = loadMore ? state.page + 1 : 0;
    final previous = loadMore ? state.reviews : const <ReviewEntity>[];
    state = state.copyWith(
      reviews: previous,
      isLoading: !loadMore,
      isLoadingMore: loadMore,
      clearError: true,
    );
    try {
      final result = await api.getReviews(
        productId,
        page: page,
        filter: state.selectedFilter,
      );
      if (!ref.mounted || generation != _generation) return;
      final merged = {
        for (final review in [...previous, ...result.content])
          review.id: review,
      };
      state = state.copyWith(
        reviews: merged.values.toList(),
        isLoading: false,
        isLoadingMore: false,
        page: result.page,
        totalPages: result.totalPages,
        totalElements: result.totalElements,
        summary: result.summary,
        clearError: true,
      );
    } catch (error) {
      if (ref.mounted && generation == _generation) {
        state = state.copyWith(
          isLoading: false,
          isLoadingMore: false,
          errorMessage: '$error',
        );
      }
    }
  }

  Future<ReviewEntity> submitRemote(ReviewSubmission input) async {
    final review = await ref.read(reviewApiRepositoryProvider)!.submit(input);
    if (ref.mounted) await refresh();
    return review;
  }

  Future<void> deleteRemote(String id) async {
    if (state.busyReviewIds.contains(id)) return;
    state = state.copyWith(
      busyReviewIds: {...state.busyReviewIds, id},
      clearActionError: true,
    );
    try {
      await ref.read(reviewApiRepositoryProvider)!.deleteReview(id);
      if (ref.mounted) await refresh();
    } catch (error) {
      if (ref.mounted) state = state.copyWith(actionError: '$error');
    } finally {
      if (ref.mounted) {
        state = state.copyWith(
          busyReviewIds: {...state.busyReviewIds}..remove(id),
        );
      }
    }
  }

  Future<void> _toggleRemoteHelpful(String id) async {
    if (state.busyReviewIds.contains(id)) return;
    final review = state.reviews.where((item) => item.id == id).firstOrNull;
    if (review == null || review.isOwn) return;
    state = state.copyWith(
      busyReviewIds: {...state.busyReviewIds, id},
      clearActionError: true,
    );
    try {
      final updated = await ref
          .read(reviewApiRepositoryProvider)!
          .setHelpful(id, !review.isHelpful);
      if (ref.mounted) {
        state = state.copyWith(
          reviews: state.reviews
              .map((item) => item.id == id ? updated : item)
              .toList(),
        );
      }
    } catch (error) {
      if (ref.mounted) state = state.copyWith(actionError: '$error');
    } finally {
      if (ref.mounted) {
        state = state.copyWith(
          busyReviewIds: {...state.busyReviewIds}..remove(id),
        );
      }
    }
  }

  void _save(List<ReviewEntity> reviews) {
    ref.read(reviewRepositoryProvider).save(productId, reviews);
    state = state.copyWith(reviews: reviews);
  }

  void selectFilter(ReviewFilter filter) {
    state = state.copyWith(selectedFilter: filter);
    if (state.isRemote) unawaited(refresh());
  }

  void toggleHelpful(String reviewId) {
    if (state.isRemote) {
      unawaited(_toggleRemoteHelpful(reviewId));
      return;
    }
    _save(
      state.reviews.map((review) {
        if (review.id != reviewId) return review;
        final isHelpful = !review.isHelpful;
        return review.copyWith(
          isHelpful: isHelpful,
          helpfulCount: review.helpfulCount + (isHelpful ? 1 : -1),
        );
      }).toList(),
    );
  }

  bool submitReview({
    required ReviewEntity review,
    required String submissionKey,
  }) {
    final repository = ref.read(reviewRepositoryProvider);
    final added = repository.addIfAbsent(
      productId: productId,
      submissionKey: submissionKey,
      review: review,
    );
    if (added) state = state.copyWith(reviews: repository.load(productId));
    return added;
  }

  Future<String?> pickReviewImage({
    MediaPickerSource source = MediaPickerSource.gallery,
  }) async {
    final picker = ref.read(mediaPickerRepositoryProvider);
    final product = picker.isSimulated
        ? await ref.read(productRepositoryProvider).getProductById(productId)
        : null;
    if (!ref.mounted) return null;
    return picker.pickImage(
      MediaPickerPurpose.review,
      suggestedAsset: product?.imagePath,
      source: source,
    );
  }
}

final reviewViewModelProvider = NotifierProvider.autoDispose
    .family<ReviewViewModel, ReviewState, String>(ReviewViewModel.new);
