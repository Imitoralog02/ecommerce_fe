import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/media/presentation/media_reference_image.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/bottom_action_panel.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../di/return_api_providers.dart';
import '../../domain/entities/remote_return.dart';
import 'remote_return_request_screen.dart';

String returnError(Object error) => error is ApiException
    ? error.message
    : 'Không tải được yêu cầu đổi trả. Vui lòng thử lại.';
String returnMoney(num value) =>
    '${NumberFormat('#,###', 'vi_VN').format(value)}₫';

class ReturnLoadError extends StatelessWidget {
  const ReturnLoadError(this.error, this.retry, {super.key});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(returnError(error), textAlign: TextAlign.center),
        TextButton(onPressed: retry, child: const Text('Thử lại')),
      ],
    ),
  );
}

class ReturnHistoryScreen extends ConsumerStatefulWidget {
  const ReturnHistoryScreen({super.key, required this.order});
  final OrderEntity order;
  @override
  ConsumerState<ReturnHistoryScreen> createState() =>
      _ReturnHistoryScreenState();
}

class _ReturnHistoryScreenState extends ConsumerState<ReturnHistoryScreen> {
  int _page = 0;
  void _refresh() {
    ref.invalidate(returnHistoryProvider);
    ref.invalidate(returnEligibilityProvider(widget.order.id));
  }

  @override
  Widget build(BuildContext context) {
    final key = (orderId: widget.order.id, page: _page);
    final history = ref.watch(returnHistoryProvider(key));
    final eligibility = ref.watch(returnEligibilityProvider(widget.order.id));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Đổi trả của đơn hàng'),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionPanel(
        child: FilledButton(
          onPressed: eligibility.asData?.value.eligible == true
              ? () async {
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          RemoteReturnRequestScreen(order: widget.order),
                    ),
                  );
                  if (mounted && result == true) {
                    setState(() => _page = 0);
                    _refresh();
                  }
                }
              : null,
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text('Tạo yêu cầu đổi / trả'),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _refresh();
          await ref.read(returnHistoryProvider(key).future);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            eligibility.when(
              skipLoadingOnRefresh: false,
              skipLoadingOnReload: false,
              data: (e) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    [
                      e.message,
                      if (e.deadline != null)
                        'Hạn gửi: ${DateFormat('dd/MM/yyyy HH:mm').format(e.deadline!)}',
                      'Yêu cầu sẽ được kiểm tra trước khi thu hồi hàng, đổi size hoặc hoàn tiền.',
                    ].join('\n'),
                    style: const TextStyle(height: 1.5),
                  ),
                ),
              ),
              error: (e, _) => ReturnLoadError(
                e,
                () =>
                    ref.invalidate(returnEligibilityProvider(widget.order.id)),
              ),
              loading: () => const LinearProgressIndicator(),
            ),
            const SizedBox(height: 16),
            history.when(
              skipLoadingOnRefresh: false,
              skipLoadingOnReload: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ReturnLoadError(
                e,
                () => ref.invalidate(returnHistoryProvider(key)),
              ),
              data: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (data.content.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Chưa có yêu cầu đổi trả cho đơn này.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final request in data.content)
                    Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        title: Text(
                          request.status.label,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${DateFormat('dd/MM/yyyy HH:mm').format(request.createdAt)}\n${request.items.map((i) => '${i.title} · ${i.size} · ${i.color} ×${i.quantity}').join('\n')}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ReturnDetailScreen(id: request.id),
                          ),
                        ),
                      ),
                    ),
                  if (data.totalPages > 1 || _page > 0)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: _page == 0
                              ? null
                              : () => setState(() => _page--),
                          child: const Text('Trang trước'),
                        ),
                        Text('${_page + 1}/${data.totalPages}'),
                        TextButton(
                          onPressed: _page + 1 >= data.totalPages
                              ? null
                              : () => setState(() => _page++),
                          child: const Text('Trang sau'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ReturnDetailScreen extends ConsumerStatefulWidget {
  const ReturnDetailScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<ReturnDetailScreen> createState() => _ReturnDetailScreenState();
}

class _ReturnDetailScreenState extends ConsumerState<ReturnDetailScreen> {
  bool _cancelling = false;
  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hủy yêu cầu đổi trả?'),
        content: const Text(
          'Bạn có thể gửi lại nếu đơn vẫn còn thời hạn đổi trả.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Giữ yêu cầu'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hủy yêu cầu'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _cancelling = true);
    try {
      await ref.read(returnApiRepositoryProvider)!.cancel(widget.id);
      if (!mounted) return;
      ref.invalidate(returnDetailProvider(widget.id));
      ref.invalidate(returnHistoryProvider);
      ref.invalidate(returnEligibilityProvider);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(returnError(error))));
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(returnDetailProvider(widget.id));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Chi tiết đổi trả'),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: () => ref.invalidate(returnDetailProvider(widget.id)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: result.when(
        skipLoadingOnRefresh: false,
        skipLoadingOnReload: false,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: ReturnLoadError(
            e,
            () => ref.invalidate(returnDetailProvider(widget.id)),
          ),
        ),
        data: (request) => ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              request.status.label,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            SelectableText(
              'Mã yêu cầu: ${request.id}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            for (final item in request.items)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    '${item.title}\nSize ${item.size} · ${item.color} · Số lượng ${item.quantity}${item.targetSize == null ? '' : '\nSize muốn đổi: ${item.targetSize}'}',
                    style: const TextStyle(height: 1.6),
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Text(
              request.solution == 'EXCHANGE'
                  ? 'Phương án: Đổi size'
                  : 'Phương án: Trả hàng và hoàn tiền',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            if (request.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Ghi chú: ${request.note}'),
              ),
            if (request.solution == 'REFUND')
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  request.refundAmount == null
                      ? 'Giới hạn tiền hàng sau ưu đãi: ${returnMoney(request.maxRefundAmount)}. Số tiền được xác nhận sau kiểm tra hàng.'
                      : 'Số tiền đã ghi nhận: ${returnMoney(request.refundAmount!)}',
                  style: const TextStyle(height: 1.5),
                ),
              ),
            if (request.reference != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SelectableText(
                  'Mã giao dịch / vận đơn: ${request.reference}',
                ),
              ),
            if (request.images.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'Ảnh minh chứng riêng tư',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: request.images
                    .map(
                      (image) => InkWell(
                        onTap: () => showDialog(
                          context: context,
                          builder: (ctx) => Dialog(
                            child: SizedBox(
                              height: 420,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: InteractiveViewer(
                                      child: MediaReferenceImage(
                                        image,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.topRight,
                                    child: IconButton(
                                      tooltip: 'Đóng ảnh',
                                      onPressed: () => Navigator.pop(ctx),
                                      icon: const Icon(Icons.close),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 80,
                            height: 80,
                            child: MediaReferenceImage(image),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 24),
            const Text(
              'Lịch sử xử lý',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            for (final event in request.events)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.check_circle_outline,
                  color: AppColors.primaryBurgundy,
                ),
                title: Text(event.status.label),
                subtitle: Text(
                  '${event.note}\n${DateFormat('dd/MM/yyyy HH:mm').format(event.createdAt)}',
                ),
              ),
            if (request.status == ReturnStatus.submitted)
              OutlinedButton(
                onPressed: _cancelling ? null : _cancel,
                child: Text(_cancelling ? 'Đang hủy…' : 'Hủy yêu cầu'),
              ),
          ],
        ),
      ),
    );
  }
}
