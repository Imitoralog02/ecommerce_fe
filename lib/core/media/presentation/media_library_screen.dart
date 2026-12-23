import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../network/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/bottom_action_panel.dart';
import '../data/device_media_picker_repository.dart';
import '../di/media_picker_providers.dart';
import '../di/media_providers.dart';
import '../domain/media_picker_repository.dart';
import '../domain/media_repository.dart';
import 'media_reference_image.dart';
import 'media_source_sheet.dart';

class MediaLibraryScreen extends ConsumerStatefulWidget {
  const MediaLibraryScreen({super.key});
  @override
  ConsumerState<MediaLibraryScreen> createState() => _MediaLibraryScreenState();
}

class _MediaLibraryScreenState extends ConsumerState<MediaLibraryScreen> {
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      final picker = ref.read(mediaPickerRepositoryProvider);
      if (picker is DeviceMediaPickerRepository) {
        await picker.recoverLostSelection();
      }
      if (mounted) setState(() {});
    });
  }

  Future<void> _add({bool recover = false}) async {
    if (_busy) return;
    final picker = ref.read(mediaPickerRepositoryProvider);
    final source = recover ? null : await showMediaSourceSheet(context);
    if (!mounted || (!recover && source == null)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final reference = recover && picker is DeviceMediaPickerRepository
          ? await picker.uploadRecoveredSelection()
          : await picker.pickImage(
              MediaPickerPurpose.attachment,
              source: source!,
            );
      if (!mounted) return;
      if (reference != null) ref.invalidate(mediaImagesProvider);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiException
              ? error.message
              : 'Không tải được ảnh. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(MediaImageInfo image) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa ảnh này?'),
        content: const Text(
          'Ảnh gốc sẽ bị xóa khỏi kho. Ảnh đã công khai cùng đánh giá vẫn được giữ; hãy xóa đánh giá nếu muốn gỡ ảnh công khai. Minh chứng đã gửi cùng yêu cầu đổi trả được giữ riêng trong hồ sơ yêu cầu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ lại'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa ảnh'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(mediaRepositoryProvider)!.deleteImage(image.id);
      if (!mounted) return;
      ref.invalidate(mediaImagesProvider);
      ref.invalidate(privateImageBytesProvider);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiException
              ? error.message
              : 'Không xóa được ảnh. Hãy thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(mediaSessionProvider);
    final images = ref.watch(mediaImagesProvider);
    final picker = ref.watch(mediaPickerRepositoryProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Ảnh của tôi'),
        actions: [
          IconButton(
            tooltip: 'Tải lại kho ảnh',
            onPressed: _busy ? null : () => ref.invalidate(mediaImagesProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      bottomNavigationBar: session.authenticated
          ? BottomActionPanel(
              child: FilledButton.icon(
                onPressed: _busy ? null : _add,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined),
                label: Text(_busy ? 'Đang xử lý ảnh…' : 'Thêm ảnh'),
              ),
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'Ảnh trong kho chỉ tài khoản của bạn xem được. JPEG/PNG tối đa 8 MB; tối đa 50 ảnh trong kho.',
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.saleRed),
              ),
            ),
          if (picker is DeviceMediaPickerRepository &&
              picker.hasRecoveredSelection)
            TextButton.icon(
              onPressed: _busy ? null : () => _add(recover: true),
              icon: const Icon(Icons.restore),
              label: const Text('Tiếp tục tải ảnh đã chọn'),
            ),
          Expanded(
            child: images.when(
              skipLoadingOnRefresh: false,
              skipLoadingOnReload: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        error is ApiException
                            ? error.message
                            : 'Không tải được kho ảnh.',
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: () => ref.invalidate(mediaImagesProvider),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (items) => items.isEmpty
                  ? const Center(child: Text('Bạn chưa tải ảnh nào lên.'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: items.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemBuilder: (context, index) {
                        final image = items[index];
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              GestureDetector(
                                onTap: () => showDialog<void>(
                                  context: context,
                                  builder: (context) => Dialog(
                                    child: AspectRatio(
                                      aspectRatio: image.width / image.height,
                                      child: MediaReferenceImage(
                                        image.reference,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),
                                child: MediaReferenceImage(image.reference),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: IconButton.filled(
                                  tooltip: 'Xóa ảnh',
                                  onPressed: _busy
                                      ? null
                                      : () => _delete(image),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
