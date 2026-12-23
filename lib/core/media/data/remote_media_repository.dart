import 'dart:typed_data';
import '../../network/api_client.dart';
import '../../network/api_models.dart';
import '../domain/media_picker_repository.dart';
import '../domain/media_repository.dart';

class RemoteMediaRepository implements MediaRepository {
  RemoteMediaRepository(this.api);
  final ApiClient api;
  @override
  String? get ownerId => api.userId;
  @override
  int get sessionVersion => api.sessionVersion;
  @override
  bool get isAuthenticated => api.isAuthenticated;

  void _requireSession() {
    if (!isAuthenticated) {
      throw const ApiException(
        401,
        'Vui lòng đăng nhập để tải và xem ảnh riêng tư.',
      );
    }
  }

  MediaImageInfo _info(dynamic value) {
    final data = asMap(value);
    final id = data['id'] as String;
    if (!RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id)) {
      throw const ApiException(502, 'Thông tin ảnh không hợp lệ.');
    }
    return MediaImageInfo(
      id: id,
      purpose: data['purpose'] as String,
      sizeBytes: (data['sizeBytes'] as num).toInt(),
      width: (data['width'] as num).toInt(),
      height: (data['height'] as num).toInt(),
      createdAt: DateTime.parse(data['createdAt'] as String),
    );
  }

  @override
  Future<List<MediaImageInfo>> listImages() async {
    _requireSession();
    return asList(await api.get('/media/images')).map(_info).toList();
  }

  @override
  Future<MediaImageInfo> uploadImage(
    Uint8List bytes,
    MediaPickerPurpose purpose,
  ) async {
    _requireSession();
    if (bytes.isEmpty || bytes.length > 8 * 1024 * 1024) {
      throw const ApiException(
        413,
        'Vui lòng chọn ảnh JPEG/PNG không quá 8 MB.',
      );
    }
    final apiPurpose = switch (purpose) {
      MediaPickerPurpose.review => 'REVIEW',
      MediaPickerPurpose.returnEvidence => 'RETURN_EVIDENCE',
      MediaPickerPurpose.attachment => 'ATTACHMENT',
      MediaPickerPurpose.visualSearch => throw const ApiException(
        501,
        'Tìm kiếm bằng ảnh chưa có dịch vụ nhận diện.',
      ),
    };
    return _info(await api.uploadImage('/media/images', bytes, apiPurpose));
  }

  @override
  Future<Uint8List> readImage(String id) {
    _requireSession();
    return api.getImageBytes('/media/images/${Uri.encodeComponent(id)}');
  }

  @override
  Future<void> deleteImage(String id) async {
    _requireSession();
    await api.delete('/media/images/${Uri.encodeComponent(id)}');
  }
}
