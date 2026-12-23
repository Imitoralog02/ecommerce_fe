import 'dart:typed_data';
import 'media_picker_repository.dart';

class MediaImageInfo {
  const MediaImageInfo({
    required this.id,
    required this.purpose,
    required this.sizeBytes,
    required this.width,
    required this.height,
    required this.createdAt,
  });
  final String id, purpose;
  final int sizeBytes, width, height;
  final DateTime createdAt;
  String get reference => 'media:$id';
}

abstract interface class MediaRepository {
  String? get ownerId;
  int get sessionVersion;
  bool get isAuthenticated;
  Future<List<MediaImageInfo>> listImages();
  Future<MediaImageInfo> uploadImage(
    Uint8List bytes,
    MediaPickerPurpose purpose,
  );
  Future<Uint8List> readImage(String id);
  Future<void> deleteImage(String id);
}
