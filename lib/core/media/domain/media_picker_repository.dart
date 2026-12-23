enum MediaPickerPurpose { visualSearch, review, returnEvidence, attachment }

enum MediaPickerSource { gallery, camera }

abstract class MediaPickerRepository {
  bool get isSimulated => true;
  Future<String?> pickImage(
    MediaPickerPurpose purpose, {
    String? suggestedAsset,
    MediaPickerSource source = MediaPickerSource.gallery,
  });
}
