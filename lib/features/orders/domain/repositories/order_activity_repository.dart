import '../entities/order_activity.dart';

abstract interface class OrderActivityRepository {
  Future<List<OrderStatusEvent>> getEvents(String orderId);
  Future<CodReceipt> getCodReceipt(String orderId);
}
