import 'dart:typed_data';

enum ReturnStatus {
  submitted('SUBMITTED', 'Chờ duyệt'),
  approved('APPROVED', 'Đã duyệt'),
  inTransit('RETURN_IN_TRANSIT', 'Đang gửi hàng về'),
  received('RECEIVED', 'Đã nhận hàng trả'),
  exchangeShipped('EXCHANGE_SHIPPED', 'Đang giao hàng đổi'),
  completed('COMPLETED', 'Đã hoàn tất đổi hàng'),
  refundRecorded('REFUND_RECORDED', 'Đã ghi nhận hoàn tiền'),
  rejected('REJECTED', 'Không được duyệt'),
  cancelled('CANCELLED', 'Đã hủy');

  const ReturnStatus(this.apiValue, this.label);
  final String apiValue, label;
}

class ReturnLine {
  const ReturnLine({
    required this.productId,
    required this.size,
    required this.color,
    required this.quantity,
    this.title = '',
    this.targetSize,
  });
  final String productId, size, color, title;
  final int quantity;
  final String? targetSize;
}

class ReturnEvent {
  const ReturnEvent(this.sequence, this.status, this.note, this.createdAt);
  final int sequence;
  final ReturnStatus status;
  final String note;
  final DateTime createdAt;
}

class RemoteReturn {
  const RemoteReturn({
    required this.id,
    required this.orderId,
    required this.reason,
    required this.solution,
    required this.note,
    required this.status,
    required this.maxRefundAmount,
    required this.createdAt,
    required this.items,
    required this.images,
    required this.events,
    this.refundAmount,
    this.reference,
  });
  final String id, orderId, reason, solution, note;
  final ReturnStatus status;
  final double maxRefundAmount;
  final double? refundAmount;
  final String? reference;
  final DateTime createdAt;
  final List<ReturnLine> items;
  final List<String> images;
  final List<ReturnEvent> events;
}

class ReturnPage {
  const ReturnPage(this.content, this.page, this.totalPages);
  final List<RemoteReturn> content;
  final int page, totalPages;
}

class ReturnOption {
  const ReturnOption(this.productId, this.size, this.color, this.remaining);
  final String productId, size, color;
  final int remaining;
}

class ReturnEligibility {
  const ReturnEligibility(
    this.eligible,
    this.message,
    this.deadline,
    this.items,
  );
  final bool eligible;
  final String message;
  final DateTime? deadline;
  final List<ReturnOption> items;
}

class ReturnSubmission {
  const ReturnSubmission({
    required this.orderId,
    required this.items,
    required this.reason,
    required this.solution,
    required this.note,
    required this.images,
  });
  final String orderId, reason, solution, note;
  final List<ReturnLine> items;
  final List<String> images;
}

abstract interface class ReturnApiRepository {
  Object get sessionIdentity;
  Future<ReturnEligibility> eligibility(String orderId);
  Future<ReturnPage> list(String orderId, {int page = 0});
  Future<RemoteReturn> get(String id);
  Future<RemoteReturn> submit(ReturnSubmission submission, String requestKey);
  Future<RemoteReturn> cancel(String id);
  Future<Uint8List> readEvidence(String requestId, String imageId);
}
