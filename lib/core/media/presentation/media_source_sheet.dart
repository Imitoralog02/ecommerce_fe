import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../domain/media_picker_repository.dart';

Future<MediaPickerSource?> showMediaSourceSheet(BuildContext context) =>
    showModalBottomSheet<MediaPickerSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Thêm ảnh',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn từ thư viện'),
              onTap: () => Navigator.pop(context, MediaPickerSource.gallery),
            ),
            if (kIsWeb ||
                defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS)
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Chụp ảnh'),
                onTap: () => Navigator.pop(context, MediaPickerSource.camera),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Text('Ảnh JPEG/PNG, tối đa 8 MB mỗi ảnh.'),
            ),
          ],
        ),
      ),
    );
