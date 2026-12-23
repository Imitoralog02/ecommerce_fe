import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../network/api_client.dart';
import '../domain/media_picker_repository.dart';
import '../domain/media_repository.dart';

class DeviceMediaPickerRepository extends MediaPickerRepository {
  DeviceMediaPickerRepository(
    this.media, {
    ImagePicker? picker,
    this.preferences,
  }) : picker = picker ?? ImagePicker();
  final MediaRepository media;
  final ImagePicker picker;
  final SharedPreferences? preferences;
  XFile? _recovered;
  String? _recoveredOwner;
  Future<void>? _recovery;
  bool _busy = false;
  @override
  bool get isSimulated => false;
  bool get hasRecoveredSelection =>
      _recovered != null && _recoveredOwner == media.ownerId;

  Future<void> recoverLostSelection() => _recovery ??= _recover();
  Future<void> _recover() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final result = await picker.retrieveLostData();
      _recoveredOwner = preferences?.getString('media_pending_owner');
      _recovered = result.files?.firstOrNull;
      final path = preferences?.getString('media_pending_path');
      if (_recovered == null && path != null) _recovered = XFile(path);
    } on PlatformException {
      /* A normal picker remains available after recovery failure. */
    } on MissingPluginException {
      // Non-mobile previews do not have a native picker channel.
    }
  }

  Future<String?> uploadRecoveredSelection() async {
    final file = _recovered;
    if (file == null || !hasRecoveredSelection) return null;
    final reference = await _upload(file, MediaPickerPurpose.attachment);
    _recovered = null;
    await preferences?.remove('media_pending_path');
    await preferences?.remove('media_pending_owner');
    return reference;
  }

  Future<String> _upload(XFile file, MediaPickerPurpose purpose) async {
    final owner = media.ownerId;
    final version = media.sessionVersion;
    if (await file.length() > 8 * 1024 * 1024) {
      throw const ApiException(413, 'Ảnh tối đa 8 MB. Hãy chọn ảnh nhỏ hơn.');
    }
    final bytes = await file.readAsBytes();
    if (owner != media.ownerId || version != media.sessionVersion) {
      throw const ApiException(
        401,
        'Phiên đăng nhập đã thay đổi. Vui lòng chọn lại ảnh.',
      );
    }
    final info = await media.uploadImage(bytes, purpose);
    if (owner != media.ownerId || version != media.sessionVersion) {
      throw const ApiException(401, 'Phiên đăng nhập đã thay đổi.');
    }
    return info.reference;
  }

  @override
  Future<String?> pickImage(
    MediaPickerPurpose purpose, {
    String? suggestedAsset,
    MediaPickerSource source = MediaPickerSource.gallery,
  }) async {
    if (_busy) return null;
    if (!media.isAuthenticated) {
      throw const ApiException(401, 'Vui lòng đăng nhập trước khi tải ảnh.');
    }
    _busy = true;
    final owner = media.ownerId;
    final version = media.sessionVersion;
    XFile? selected;
    try {
      await preferences?.remove('media_pending_path');
      if (owner != null) {
        await preferences?.setString('media_pending_owner', owner);
      }
      final file = await picker.pickImage(
        source: source == MediaPickerSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      selected = file;
      if (file == null) {
        return null;
      }
      _recovered = file;
      _recoveredOwner = owner;
      if (!kIsWeb) {
        await preferences?.setString('media_pending_path', file.path);
      }
      if (media.ownerId != owner || media.sessionVersion != version) {
        throw const ApiException(
          401,
          'Phiên đăng nhập đã thay đổi. Vui lòng chọn lại ảnh.',
        );
      }
      final reference = await _upload(file, purpose);
      _recovered = null;
      await preferences?.remove('media_pending_path');
      await preferences?.remove('media_pending_owner');
      return reference;
    } on PlatformException catch (error) {
      throw ApiException(400, switch (error.code) {
        'camera_access_denied' ||
        'photo_access_denied' ||
        'camera_access_restricted' ||
        'photo_access_restricted' =>
          'Chưa có quyền truy cập ảnh hoặc camera. Bạn có thể cấp quyền trong Cài đặt của thiết bị.',
        'camera_unavailable' => 'Thiết bị không có camera khả dụng.',
        _ => 'Không mở được bộ chọn ảnh. Vui lòng thử lại.',
      });
    } finally {
      if (selected == null) {
        if (_recovered != null && _recoveredOwner != null) {
          await preferences?.setString('media_pending_owner', _recoveredOwner!);
          if (!kIsWeb) {
            await preferences?.setString(
              'media_pending_path',
              _recovered!.path,
            );
          }
        } else {
          await preferences?.remove('media_pending_owner');
          await preferences?.remove('media_pending_path');
        }
      }
      _busy = false;
    }
  }
}
