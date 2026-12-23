import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/media/di/media_picker_providers.dart';
import '../../../../core/media/domain/media_picker_repository.dart';
import '../../../../core/media/presentation/media_reference_image.dart';
import '../../../../core/media/presentation/media_source_sheet.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/bottom_action_panel.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../di/return_api_providers.dart';
import '../../domain/entities/remote_return.dart';
import '../../domain/entities/return_request.dart';
import 'return_history_screen.dart';

const _reasonCodes = [
  'SIZE',
  'QUALITY',
  'NOT_AS_DESCRIBED',
  'CHANGE_OF_MIND',
  'OTHER',
];

class RemoteReturnRequestScreen extends ConsumerStatefulWidget {
  const RemoteReturnRequestScreen({super.key, required this.order});
  final OrderEntity order;
  @override
  ConsumerState<RemoteReturnRequestScreen> createState() =>
      _RemoteReturnRequestScreenState();
}

class _RemoteReturnRequestScreenState
    extends ConsumerState<RemoteReturnRequestScreen> {
  final _note = TextEditingController();
  final Map<String, int> _quantities = {};
  final Map<String, String> _sizes = {};
  final List<String> _images = [];
  bool _initialized = false, _sending = false, _picking = false;
  String _solution = 'EXCHANGE', _reason = 'SIZE';
  String? _signature, _requestKey;
  late final Object _session;

  @override
  void initState() {
    super.initState();
    _session = ref.read(returnApiRepositoryProvider)!.sessionIdentity;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _checkSession() {
    if (ref.read(returnApiRepositoryProvider)?.sessionIdentity != _session) {
      throw const ApiException(
        401,
        'Phiên đăng nhập đã thay đổi. Vui lòng mở lại yêu cầu.',
      );
    }
  }

  void _showError(Object error) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(returnError(error))));
  int _remaining(
    ReturnEligibility e,
    String product,
    String size,
    String color,
  ) =>
      e.items
          .where(
            (i) => i.productId == product && i.size == size && i.color == color,
          )
          .firstOrNull
          ?.remaining ??
      0;
  Future<void> _pickPhoto() async {
    if (_picking || _sending || _images.length >= 5) return;
    try {
      _checkSession();
      final picker = ref.read(mediaPickerRepositoryProvider);
      final source = picker.isSimulated
          ? MediaPickerSource.gallery
          : await showMediaSourceSheet(context);
      if (!mounted || source == null) return;
      _checkSession();
      setState(() => _picking = true);
      final image = await picker.pickImage(
        MediaPickerPurpose.returnEvidence,
        source: source,
      );
      if (!mounted) return;
      _checkSession();
      if (image != null && !_images.contains(image)) {
        setState(() => _images.add(image));
      }
    } catch (e) {
      if (mounted) _showError(e);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  String _newKey() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _submit(ReturnEligibility eligibility) async {
    if (_sending || _picking) return;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      _checkSession();
      if (!eligibility.eligible ||
          widget.order.status != OrderStatus.delivered) {
        throw const ApiException(409, 'Đơn hàng chưa đủ điều kiện đổi trả.');
      }
      final lines = <ReturnLine>[];
      for (final item in widget.order.items) {
        final quantity = _quantities[item.selectionKey];
        if (quantity == null) continue;
        if (quantity < 1 ||
            quantity >
                _remaining(
                  eligibility,
                  item.product.id,
                  item.selectedSize,
                  item.selectedColor,
                )) {
          throw const ApiException(
            409,
            'Số lượng đổi trả đã thay đổi. Vui lòng kiểm tra lại.',
          );
        }
        final target = _sizes[item.selectionKey];
        if (_solution == 'EXCHANGE') {
          final product = ref
              .read(returnProductProvider(item.product.id))
              .asData
              ?.value;
          if (target == null ||
              target == item.selectedSize ||
              product?.availableSizes.contains(target) != true) {
            throw const ApiException(
              400,
              'Vui lòng chọn size khác cho từng sản phẩm cần đổi.',
            );
          }
        }
        lines.add(
          ReturnLine(
            productId: item.product.id,
            size: item.selectedSize,
            color: item.selectedColor,
            quantity: quantity,
            targetSize: _solution == 'EXCHANGE' ? target : null,
          ),
        );
      }
      if (lines.isEmpty) {
        throw const ApiException(400, 'Vui lòng chọn ít nhất một sản phẩm.');
      }
      if (_reason == 'OTHER' && _note.text.trim().runes.length < 10) {
        throw const ApiException(
          400,
          'Vui lòng mô tả lý do khác ít nhất 10 ký tự.',
        );
      }
      final signature = jsonEncode([
        _solution,
        _reason,
        _note.text.trim(),
        _images,
        lines
            .map(
              (i) => [i.productId, i.size, i.color, i.quantity, i.targetSize],
            )
            .toList(),
      ]);
      if (_signature != signature) {
        _signature = signature;
        _requestKey = _newKey();
      }
      setState(() => _sending = true);
      final request = await ref
          .read(returnApiRepositoryProvider)!
          .submit(
            ReturnSubmission(
              orderId: widget.order.id,
              items: lines,
              reason: _reason,
              solution: _solution,
              note: _note.text.trim(),
              images: List.of(_images),
            ),
            _requestKey!,
          );
      if (!mounted) return;
      _checkSession();
      ref.invalidate(returnHistoryProvider);
      ref.invalidate(returnEligibilityProvider(widget.order.id));
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Đã tiếp nhận yêu cầu'),
          content: SingleChildScrollView(
            child: Text(
              'Mã yêu cầu: ${request.id}\n\n${request.status.label}. Bạn có thể xem lịch sử xử lý trong mục đổi trả của đơn hàng.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Đã hiểu'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _showError(e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eligibility = ref.watch(returnEligibilityProvider(widget.order.id));
    return PopScope(
      canPop: !_sending && !_picking,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Yêu cầu đổi / trả hàng')),
        bottomNavigationBar: BottomActionPanel(
          child: FilledButton(
            onPressed:
                _sending ||
                    _picking ||
                    eligibility.asData?.value.eligible != true
                ? null
                : () => _submit(eligibility.asData!.value),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                _sending ? 'Đang gửi yêu cầu…' : 'Gửi yêu cầu đổi / trả',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        body: eligibility.when(
          skipLoadingOnRefresh: false,
          skipLoadingOnReload: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: ReturnLoadError(
              e,
              () => ref.invalidate(returnEligibilityProvider(widget.order.id)),
            ),
          ),
          data: (e) {
            if (!_initialized) {
              _initialized = true;
              final first = widget.order.items
                  .where(
                    (i) =>
                        _remaining(
                          e,
                          i.product.id,
                          i.selectedSize,
                          i.selectedColor,
                        ) >
                        0,
                  )
                  .firstOrNull;
              if (first != null) _quantities[first.selectionKey] = 1;
            }
            return AbsorbPointer(
              absorbing: _sending || _picking,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        '${e.message}\nSize đổi được xác nhận theo hàng thực tế khi duyệt yêu cầu.',
                        style: const TextStyle(height: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    '1. Chọn sản phẩm và số lượng',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  for (final item in widget.order.items)
                    Builder(
                      builder: (_) {
                        final key = item.selectionKey;
                        final selected = _quantities.containsKey(key);
                        final remaining = min(
                          item.quantity,
                          _remaining(
                            e,
                            item.product.id,
                            item.selectedSize,
                            item.selectedColor,
                          ),
                        );
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  title: Text(
                                    item.product.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Size ${item.selectedSize} · ${item.selectedColor}\nCòn có thể đổi trả: $remaining',
                                  ),
                                  value: selected,
                                  onChanged: remaining == 0 || !e.eligible
                                      ? null
                                      : (value) => setState(() {
                                          if (value == true) {
                                            _quantities[key] = 1;
                                          } else {
                                            _quantities.remove(key);
                                            _sizes.remove(key);
                                          }
                                        }),
                                ),
                                if (selected) ...[
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    children: [
                                      const Text('Số lượng'),
                                      IconButton(
                                        tooltip: 'Giảm số lượng',
                                        onPressed: _quantities[key]! > 1
                                            ? () => setState(
                                                () => _quantities[key] =
                                                    _quantities[key]! - 1,
                                              )
                                            : null,
                                        icon: const Icon(
                                          Icons.remove_circle_outline,
                                        ),
                                      ),
                                      Text('${_quantities[key]}'),
                                      IconButton(
                                        tooltip: 'Tăng số lượng',
                                        onPressed: _quantities[key]! < remaining
                                            ? () => setState(
                                                () => _quantities[key] =
                                                    _quantities[key]! + 1,
                                              )
                                            : null,
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_solution == 'EXCHANGE')
                                    ref
                                        .watch(
                                          returnProductProvider(
                                            item.product.id,
                                          ),
                                        )
                                        .when(
                                          loading: () =>
                                              const LinearProgressIndicator(),
                                          error: (error, _) => ReturnLoadError(
                                            error,
                                            () => ref.invalidate(
                                              returnProductProvider(
                                                item.product.id,
                                              ),
                                            ),
                                          ),
                                          data: (product) {
                                            final sizes =
                                                product?.availableSizes
                                                    .where(
                                                      (s) =>
                                                          s !=
                                                          item.selectedSize,
                                                    )
                                                    .toSet()
                                                    .toList() ??
                                                <String>[];
                                            if (sizes.isEmpty) {
                                              return const Text(
                                                'Hiện chưa có size khác để chọn. Bạn có thể chọn phương án trả hàng.',
                                              );
                                            }
                                            return DropdownButtonFormField<
                                              String
                                            >(
                                              key: ValueKey((
                                                key,
                                                _sizes[key],
                                                sizes.join(','),
                                              )),
                                              initialValue:
                                                  sizes.contains(_sizes[key])
                                                  ? _sizes[key]
                                                  : null,
                                              isExpanded: true,
                                              decoration: const InputDecoration(
                                                labelText: 'Size muốn đổi',
                                              ),
                                              items: sizes
                                                  .map(
                                                    (s) => DropdownMenuItem(
                                                      value: s,
                                                      child: Text(s),
                                                    ),
                                                  )
                                                  .toList(),
                                              onChanged: (s) => setState(
                                                () => _sizes[key] = s!,
                                              ),
                                            );
                                          },
                                        ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 20),
                  const Text(
                    '2. Lý do đổi / trả',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _reason,
                    isExpanded: true,
                    items: [
                      for (int i = 0; i < _reasonCodes.length; i++)
                        DropdownMenuItem(
                          value: _reasonCodes[i],
                          child: Text(
                            ReturnRequestOptions.reasons[i],
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _reason = value!),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    '3. Phương án mong muốn',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Wrap(
                    spacing: 10,
                    children: [
                      ChoiceChip(
                        label: const Text('Đổi size'),
                        selected: _solution == 'EXCHANGE',
                        onSelected: (_) =>
                            setState(() => _solution = 'EXCHANGE'),
                      ),
                      ChoiceChip(
                        label: const Text('Trả hàng và hoàn tiền'),
                        selected: _solution == 'REFUND',
                        onSelected: (_) => setState(() => _solution = 'REFUND'),
                      ),
                    ],
                  ),
                  if (_solution == 'REFUND')
                    const Text(
                      'Thông tin nhận tiền và số tiền hoàn sẽ được xác nhận khi yêu cầu được duyệt và hàng trả được kiểm tra.',
                      style: TextStyle(
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 20),
                  const Text(
                    '4. Ảnh minh chứng (tối đa 5)',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Ảnh chỉ dành cho bạn và nhân viên xử lý. Bản minh chứng được lưu cùng yêu cầu, kể cả khi bạn xóa ảnh gốc trong kho.',
                    style: TextStyle(
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final image in _images)
                        SizedBox(
                          width: 80,
                          height: 80,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: MediaReferenceImage(image),
                              ),
                              Align(
                                alignment: Alignment.topRight,
                                child: IconButton(
                                  tooltip: 'Bỏ ảnh minh chứng',
                                  onPressed: () =>
                                      setState(() => _images.remove(image)),
                                  icon: const Icon(Icons.close),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_images.length < 5)
                        SizedBox(
                          width: 80,
                          height: 80,
                          child: OutlinedButton(
                            onPressed: _pickPhoto,
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                            ),
                            child: const Icon(Icons.add_a_photo_outlined),
                          ),
                        ),
                    ],
                  ),
                  if (_picking)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(),
                    ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _note,
                    maxLength: 2000,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Ghi chú thêm',
                      alignLabelWithHint: true,
                      hintText:
                          'Mô tả tình trạng sản phẩm hoặc lý do cần đổi trả',
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
