import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/media/di/media_picker_providers.dart';
import '../../../../core/media/domain/media_picker_repository.dart';
import '../../../home/di/home_providers.dart';
import '../../di/return_providers.dart';
import '../../domain/entities/return_request.dart';

typedef ReturnRequestSeed = ({String orderId, String? firstItemId});

class ReturnRequestViewModel extends Notifier<ReturnRequestDraft> {
  ReturnRequestViewModel(this.seed);

  final ReturnRequestSeed seed;

  @override
  ReturnRequestDraft build() {
    final repository = ref.read(returnRepositoryProvider);
    return repository.loadDraft(seed.orderId) ??
        ReturnRequestDraft(
          orderId: seed.orderId,
          selectedItemIds: {?seed.firstItemId},
        );
  }

  void _save(ReturnRequestDraft next) {
    ref.read(returnRepositoryProvider).saveDraft(next);
    state = next;
  }

  void setItemSelected(String itemId, bool selected) {
    final ids = {...state.selectedItemIds};
    selected ? ids.add(itemId) : ids.remove(itemId);
    _save(state.copyWith(selectedItemIds: ids));
  }

  void selectReason(String reason) =>
      _save(state.copyWith(selectedReason: reason));

  void selectSolution(ReturnSolution solution) =>
      _save(state.copyWith(solution: solution));

  void selectTargetSize(String size) => _save(state.copyWith(targetSize: size));

  void selectRefundMethod(RefundMethod method) =>
      _save(state.copyWith(refundMethod: method));

  void addEvidencePhoto(String path) =>
      _save(state.copyWith(evidencePhotos: [...state.evidencePhotos, path]));

  Future<void> pickEvidencePhoto({
    MediaPickerSource source = MediaPickerSource.gallery,
  }) async {
    if (state.evidencePhotos.length >= 5) return;
    final picker = ref.read(mediaPickerRepositoryProvider);
    final productId = state.selectedItemIds.firstOrNull;
    final product = productId == null || !picker.isSimulated
        ? null
        : await ref.read(productRepositoryProvider).getProductById(productId);
    if (!ref.mounted) return;
    final path = await picker.pickImage(
      MediaPickerPurpose.returnEvidence,
      suggestedAsset: product?.imagePath,
      source: source,
    );
    if (path == null || !ref.mounted) return;
    addEvidencePhoto(path);
  }

  void removeEvidencePhoto(String path) => _save(
    state.copyWith(
      evidencePhotos: state.evidencePhotos
          .where((photo) => photo != path)
          .toList(),
    ),
  );

  String? validate(String note) {
    if (state.selectedItemIds.isEmpty) {
      return 'Vui lòng chọn ít nhất 1 sản phẩm cần đổi/trả.';
    }
    if (state.selectedReason == ReturnRequestOptions.reasons.last &&
        note.trim().isEmpty) {
      return 'Vui lòng mô tả rõ lý do đổi/trả trong phần ghi chú.';
    }
    return null;
  }

  ReturnRequestReceipt? submit({required String note}) {
    if (validate(note) != null) return null;
    return ref.read(returnRepositoryProvider).submit(state, note: note);
  }
}

final returnRequestViewModelProvider = NotifierProvider.autoDispose
    .family<ReturnRequestViewModel, ReturnRequestDraft, ReturnRequestSeed>(
      (seed) => ReturnRequestViewModel(seed),
    );
