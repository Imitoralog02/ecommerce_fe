class OrderStatusEvent {
  const OrderStatusEvent({
    required this.eventId,
    required this.sequence,
    required this.eventType,
    required this.occurredAt,
    this.fromStatus,
    this.toStatus,
    this.actorType,
    this.actorId,
    this.reasonCode,
  });

  final String eventId;
  final int sequence;
  final String eventType;
  final DateTime occurredAt;
  final String? fromStatus, toStatus, actorType, actorId, reasonCode;
}

class CodReceipt {
  const CodReceipt({
    required this.orderId,
    required this.amountDue,
    required this.amountCollected,
    required this.currency,
    required this.status,
    required this.legacyUnverified,
    this.collectionReference,
    this.collectedBy,
    this.collectedAt,
  });

  final String orderId, currency, status;
  final double amountDue, amountCollected;
  final bool legacyUnverified;
  final String? collectionReference, collectedBy;
  final DateTime? collectedAt;

  bool get isVerifiedCollected =>
      status == 'COLLECTED' &&
      !legacyUnverified &&
      amountCollected == amountDue &&
      collectionReference?.trim().isNotEmpty == true &&
      collectedBy?.trim().isNotEmpty == true &&
      collectedAt != null;
}
