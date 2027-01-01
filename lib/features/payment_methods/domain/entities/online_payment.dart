import '../../../orders/domain/entities/order_entity.dart';

class AvailablePaymentMethods {
  const AvailablePaymentMethods({
    required this.cod,
    this.sepay = false,
    this.sepaySandbox = false,
    this.environment,
  });
  final bool cod, sepay, sepaySandbox;
  final String? environment;

  bool get productionAvailable =>
      sepay && !sepaySandbox && environment == 'production';
}

class OnlinePaymentAttempt {
  const OnlinePaymentAttempt({
    required this.id,
    required this.status,
    required this.amount,
    required this.currency,
    required this.expiresAt,
  });
  final String id, status, currency;
  final double amount;
  final DateTime expiresAt;
}

class OnlinePaymentStatus {
  const OnlinePaymentStatus({
    required this.attempts,
    required this.refundStatuses,
  });
  final List<OnlinePaymentAttempt> attempts;
  final List<String> refundStatuses;

  bool get refundReview => refundStatuses.any((status) => status != 'REFUNDED');
  bool get refunded =>
      refundStatuses.contains('REFUNDED') ||
      attempts.any((attempt) => attempt.status == 'REFUNDED');
  bool paid(OrderEntity order) => attempts.any(
    (attempt) =>
        attempt.status == 'SUCCEEDED' &&
        attempt.currency == 'VND' &&
        attempt.amount == order.totalAmount,
  );
  bool get hasSuccessfulAttempt =>
      attempts.any((attempt) => attempt.status == 'SUCCEEDED');
}

class OnlineCheckout {
  const OnlineCheckout({required this.url, required this.expiresAt});
  final Uri url;
  final DateTime expiresAt;
}

class OnlinePaymentSnapshot {
  const OnlinePaymentSnapshot({
    required this.order,
    required this.payment,
    required this.methods,
  });
  final OrderEntity order;
  final OnlinePaymentStatus payment;
  final AvailablePaymentMethods methods;

  // The deadline starts at order creation, even before an attempt is created.
  DateTime get deadline => order.orderDate.add(const Duration(minutes: 15));
  bool canPay(DateTime now) =>
      methods.productionAvailable &&
      order.paymentType == 'SEPAY' &&
      order.status == OrderStatus.pendingConfirmation &&
      order.inventoryState == 'RESERVED' &&
      deadline.isAfter(now) &&
      !payment.hasSuccessfulAttempt &&
      !payment.refunded &&
      !payment.refundReview;

  String label(DateTime now) {
    if (payment.refundReview) return 'Đang chờ rà soát hoàn tiền';
    if (payment.refunded) return 'Đã ghi nhận hoàn tiền';
    if (payment.paid(order)) {
      return order.status == OrderStatus.cancelled
          ? 'Đã ghi nhận thanh toán · đơn đã hủy'
          : order.status == OrderStatus.pendingConfirmation
          ? 'Đã ghi nhận thanh toán · chờ xác nhận đơn'
          : 'Thanh toán đã được xác minh';
    }
    if (payment.hasSuccessfulAttempt) return 'Cần kiểm tra thông tin giao dịch';
    if (order.status == OrderStatus.cancelled) return 'Đơn hàng đã hủy';
    if (!deadline.isAfter(now)) return 'Đã hết thời gian thanh toán';
    if (order.status != OrderStatus.pendingConfirmation) {
      return 'Đang đối soát thanh toán';
    }
    if (order.inventoryState != 'RESERVED') return 'Đang chờ giữ hàng';
    return 'Chờ thanh toán';
  }
}
