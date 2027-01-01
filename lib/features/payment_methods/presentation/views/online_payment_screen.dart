import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../orders/di/order_providers.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../../orders/presentation/viewmodels/order_viewmodel.dart';
import '../../../orders/presentation/views/order_detail_screen.dart';
import '../../../../core/network/remote_repositories.dart';
import '../../../cart/presentation/viewmodels/cart_viewmodel.dart';
import '../viewmodels/online_payment_viewmodel.dart';

class OnlinePaymentScreen extends ConsumerStatefulWidget {
  const OnlinePaymentScreen({super.key, required this.orderId});
  final String orderId;
  @override
  ConsumerState<OnlinePaymentScreen> createState() =>
      _OnlinePaymentScreenState();
}

class _OnlinePaymentScreenState extends ConsumerState<OnlinePaymentScreen>
    with WidgetsBindingObserver {
  Timer? _poll;
  bool _foreground = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && _foreground) {
        ref
            .read(onlinePaymentViewModelProvider(widget.orderId).notifier)
            .refresh();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    _foreground = lifecycle == AppLifecycleState.resumed;
    if (_foreground) {
      ref
          .read(onlinePaymentViewModelProvider(widget.orderId).notifier)
          .refresh();
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = onlinePaymentViewModelProvider(widget.orderId);
    ref.listen(provider, (previous, next) {
      final snapshot = next.snapshot;
      if (snapshot == null || next.loading || next.opening) return;
      if (previous?.snapshot?.order.status != snapshot.order.status) {
        ref.read(orderViewModelProvider.notifier).addOrder(snapshot.order);
        if (snapshot.order.status != OrderStatus.pendingConfirmation) {
          final cart = ref.read(cartViewModelProvider.notifier);
          if (snapshot.payment.paid(snapshot.order) &&
              snapshot.order.status != OrderStatus.cancelled) {
            // The server's cart-consume worker can lag behind payment confirmation.
            // This only polls GET cart; it never deletes or alters cart lines.
            unawaited(
              cart.reconcilePurchasedItems(
                snapshot.order.items.map((item) => item.serverId),
              ),
            );
          } else {
            unawaited(cart.refreshFromServer());
          }
        }
      }
    });
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    final snapshot = state.snapshot;
    final legacySandbox = snapshot?.order.paymentType == 'SEPAY_SANDBOX';
    final now = DateTime.now();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Thanh toán online')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'SEPAY SANDBOX · THỬ NGHIỆM',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                legacySandbox
                    ? 'Đây là giao dịch thử nghiệm trước đây. Bạn có thể xem trạng thái; ứng dụng không tạo thêm thanh toán thử nghiệm.'
                    : 'Thanh toán đơn hàng qua cổng SePay. Kiểm tra số tiền và thông tin người nhận trước khi xác nhận tại ngân hàng.',
                style: const TextStyle(height: 1.5),
              ),
              const SizedBox(height: 20),
              SelectableText('Đơn hàng: ${widget.orderId}'),
              const SizedBox(height: 14),
              if (state.loading || state.opening)
                const LinearProgressIndicator(),
              if (snapshot != null) ...[
                const SizedBox(height: 16),
                Text(
                  CurrencyFormatter.vnd(snapshot.order.totalAmount),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  snapshot.label(now),
                  key: const ValueKey('online-payment-status'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Hạn thanh toán: ${DateFormat('HH:mm:ss dd/MM/yyyy').format(snapshot.deadline.toLocal())}',
                ),
                if (!legacySandbox &&
                    !snapshot.methods.productionAvailable) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Thanh toán SePay hiện chưa sẵn sàng. Bạn vẫn có thể kiểm tra giao dịch đã tạo.',
                  ),
                ],
                const SizedBox(height: 20),
                if (snapshot.canPay(now))
                  ElevatedButton.icon(
                    key: const ValueKey('open-sepay-checkout'),
                    onPressed: state.loading || state.opening
                        ? null
                        : notifier.pay,
                    icon: const Icon(Icons.open_in_browser),
                    label: const Text('Tiếp tục thanh toán qua SePay'),
                  ),
                if (!legacySandbox && snapshot.canPay(now)) ...[
                  const SizedBox(height: 16),
                  const _BankPaymentGuide(),
                ],
                const SizedBox(height: 10),
                const Text(
                  'Sau khi thanh toán, quay lại ứng dụng để kiểm tra. Kết quả chỉ được xác nhận khi hệ thống ghi nhận; đóng trình duyệt không hủy đơn.',
                  style: TextStyle(height: 1.6, color: AppColors.textSecondary),
                ),
                if (snapshot.payment.refundReview) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Yêu cầu hoàn tiền đang chờ nhân viên rà soát. Trạng thái này chưa xác nhận tiền đã được hoàn.',
                  ),
                ],
              ],
              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    state.error!,
                    style: const TextStyle(color: AppColors.saleRed),
                  ),
                ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: state.loading || state.opening
                    ? null
                    : notifier.refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Kiểm tra trạng thái'),
              ),
              if (snapshot != null)
                TextButton(
                  onPressed: () async {
                    final repository = ref.read(orderRepositoryProvider);
                    if (repository is! RemoteOrderRepository) return;
                    ref
                        .read(orderViewModelProvider.notifier)
                        .addOrder(snapshot.order);
                    unawaited(
                      ref
                          .read(cartViewModelProvider.notifier)
                          .refreshFromServer(),
                    );
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            OrderDetailScreen(order: snapshot.order),
                      ),
                    );
                  },
                  child: const Text('Xem chi tiết đơn hàng'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BankPaymentGuide extends StatelessWidget {
  const _BankPaymentGuide();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Thanh toán bằng ngân hàng',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 10),
        Text(
          '1. Mở SePay và chọn phương thức ngân hàng được hỗ trợ.\n'
          '2. Làm theo hướng dẫn chuyển khoản hoặc quét QR với số tiền và nội dung do SePay cung cấp.\n'
          '3. Xác nhận tại ngân hàng, rồi quay lại NÉORA để kiểm tra kết quả.',
          style: TextStyle(height: 1.6),
        ),
        SizedBox(height: 10),
        Text(
          'Khả năng mở app và tự điền thông tin phụ thuộc ngân hàng. Hiện chưa hỗ trợ lưu liên kết tài khoản ngân hàng trong NÉORA.',
          style: TextStyle(height: 1.5, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}
