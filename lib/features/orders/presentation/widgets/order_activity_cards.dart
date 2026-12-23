import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../di/order_activity_providers.dart';
import '../../domain/entities/order_activity.dart';

String? _statusLabel(String? status) => switch (status) {
  'PENDING' => 'Chờ xác nhận',
  'CONFIRMED' => 'Đã xác nhận đơn hàng',
  'PROCESSING' => 'Đang chuẩn bị hàng',
  'SHIPPED' => 'Đang giao hàng',
  'DELIVERED' => 'Đã giao hàng',
  'CANCELLED' => 'Đã hủy đơn hàng',
  null => null,
  _ => 'Trạng thái: $status',
};

String _date(DateTime value) =>
    DateFormat('HH:mm · dd/MM/yyyy').format(value.toLocal());

class OrderEventsCard extends ConsumerWidget {
  const OrderEventsCard({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(orderEventsProvider(orderId));
    return _ActivityCard(
      title: 'Nhật ký trạng thái đơn hàng',
      refreshLabel: 'Tải lại nhật ký',
      loading: events.isLoading,
      onRefresh: () => ref.invalidate(orderEventsProvider(orderId)),
      child: events.when(
        skipLoadingOnRefresh: false,
        skipLoadingOnReload: false,
        loading: () => const _Loading(label: 'Đang tải nhật ký…'),
        error: (error, _) =>
            _LoadError(error: error, subject: 'nhật ký trạng thái'),
        data: (items) => items.isEmpty
            ? const Text('Chưa có nhật ký trạng thái cho đơn hàng này.')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = 0; index < items.length; index++) ...[
                    if (index > 0) const Divider(height: 24),
                    _EventRow(event: items[index]),
                  ],
                ],
              ),
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});
  final OrderStatusEvent event;

  @override
  Widget build(BuildContext context) {
    final actor = switch (event.actorType) {
      'CUSTOMER' => 'Khách hàng',
      'ADMIN' => 'Quản trị viên',
      'SYSTEM' => 'Hệ thống',
      _ => null,
    };
    final reason = switch (event.reasonCode) {
      'ORDER_SUBMITTED' => 'Đã gửi yêu cầu đặt hàng',
      'INVENTORY_RESERVED' => 'Đã giữ hàng cho đơn',
      'INVENTORY_REJECTED' => 'Không thể giữ hàng cho đơn',
      'CUSTOMER_CANCELLED' => 'Khách hàng yêu cầu hủy đơn',
      'FULFILLMENT_ADVANCED' => 'Cập nhật tiến trình giao hàng',
      _ => null,
    };
    final title =
        _statusLabel(event.toStatus) ??
        switch (event.eventType) {
          'ORDER_CREATED' => 'Đã tạo đơn hàng',
          _ => 'Cập nhật đơn hàng',
        };
    return Row(
      key: ValueKey('order-event-${event.eventId}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 3, right: 10),
          child: Icon(
            Icons.history_rounded,
            size: 20,
            color: AppColors.primary,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _date(event.occurredAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              if (event.fromStatus != null && event.toStatus != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${_statusLabel(event.fromStatus)} → ${_statusLabel(event.toStatus)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
              if (reason != null) ...[
                const SizedBox(height: 4),
                Text(reason, style: const TextStyle(fontSize: 12)),
              ],
              if (actor != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Cập nhật bởi: $actor',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class CodReceiptCard extends ConsumerWidget {
  const CodReceiptCard({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final receipt = ref.watch(codReceiptProvider(orderId));
    return _ActivityCard(
      title: 'Thông tin thu COD',
      refreshLabel: 'Tải lại COD',
      loading: receipt.isLoading,
      onRefresh: () => ref.invalidate(codReceiptProvider(orderId)),
      child: receipt.when(
        skipLoadingOnRefresh: false,
        skipLoadingOnReload: false,
        loading: () => const _Loading(label: 'Đang tải thông tin COD…'),
        error: (error, _) => _LoadError(error: error, subject: 'thông tin COD'),
        data: (value) => _ReceiptDetails(receipt: value),
      ),
    );
  }
}

class _ReceiptDetails extends StatelessWidget {
  const _ReceiptDetails({required this.receipt});
  final CodReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final verified = receipt.isVerifiedCollected;
    final unverified =
        receipt.legacyUnverified ||
        (receipt.status == 'COLLECTED' && !verified);
    final label = switch (receipt.status) {
      'VOID' => 'Đã hủy thu COD',
      _ when unverified => 'COD chưa được xác minh',
      'COLLECTED' => 'Đã thu COD',
      'NOT_COLLECTED' => 'Chưa thu COD',
      _ => 'Trạng thái COD chưa xác định',
    };
    String amount(double value) => receipt.currency == 'VND'
        ? CurrencyFormatter.vnd(value)
        : '${NumberFormat('#,##0.##', 'vi_VN').format(value)} ${receipt.currency}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          key: const ValueKey('cod-status'),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: verified ? AppColors.liveGreen : AppColors.textPrimary,
          ),
        ),
        if (unverified) ...[
          const SizedBox(height: 8),
          const Text(
            'Dữ liệu thu COD chưa có chứng từ xác minh đầy đủ. Chưa thể xác nhận đã thu tiền.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
        const SizedBox(height: 12),
        _ReceiptField(
          label: 'Giá trị COD của đơn',
          value: amount(receipt.amountDue),
        ),
        _ReceiptField(
          label: 'Số tiền ghi nhận đã thu',
          value: amount(receipt.amountCollected),
        ),
        if (receipt.collectionReference?.trim().isNotEmpty == true)
          _ReceiptField(
            label: 'Tham chiếu biên nhận',
            value: receipt.collectionReference!,
          ),
        if (receipt.collectedAt != null)
          _ReceiptField(
            label: 'Thời điểm ghi nhận thu',
            value: _date(receipt.collectedAt!),
          ),
        if (receipt.collectedBy?.trim().isNotEmpty == true)
          _ReceiptField(
            label: 'Mã người xác nhận',
            value: receipt.collectedBy!,
          ),
      ],
    );
  }
}

class _ReceiptField extends StatelessWidget {
  const _ReceiptField({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 3),
        SelectableText(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.title,
    required this.refreshLabel,
    required this.loading,
    required this.onRefresh,
    required this.child,
  });
  final String title, refreshLabel;
  final bool loading;
  final VoidCallback onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: refreshLabel,
              onPressed: loading ? null : onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class _Loading extends StatelessWidget {
  const _Loading({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
    ],
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.error, required this.subject});
  final Object error;
  final String subject;
  @override
  Widget build(BuildContext context) {
    final message = error is ApiException
        ? switch ((error as ApiException).status) {
            401 => 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
            403 => 'Bạn không có quyền xem thông tin đơn hàng này.',
            404 => 'Chưa có $subject hoặc đơn hàng không truy cập được.',
            _ => 'Không tải được $subject. Hãy bấm nút tải lại.',
          }
        : 'Không tải được $subject. Hãy bấm nút tải lại.';
    return Text(
      message,
      style: const TextStyle(fontSize: 12, color: AppColors.saleRed),
    );
  }
}
