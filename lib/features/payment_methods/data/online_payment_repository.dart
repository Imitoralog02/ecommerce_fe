import '../../../core/network/api_client.dart';
import '../../../core/network/api_models.dart';
import '../domain/entities/online_payment.dart';
import 'payment_attempt_store.dart';

class OnlinePaymentRepository {
  const OnlinePaymentRepository(this.api, this.attemptStore);
  final ApiClient api;
  final PaymentAttemptStore attemptStore;

  (String, int) get session {
    if (!api.isAuthenticated || api.userId == null) {
      throw const ApiException(401, 'Vui lòng đăng nhập để xem thanh toán.');
    }
    return (api.userId!, api.sessionVersion);
  }

  void checkSession((String, int) expected) {
    if (session != expected) {
      throw const ApiException(401, 'Phiên đăng nhập đã thay đổi.');
    }
  }

  Future<AvailablePaymentMethods> methods() async {
    final value = asMap(await api.get('/payments/methods', auth: false));
    if (value['cod'] is! bool ||
        value['sepaySandbox'] is! bool ||
        value.containsKey('sepay') && value['sepay'] is! bool ||
        value.containsKey('sepayEnvironment') &&
            !const [
              'production',
              'sandbox',
            ].contains(value['sepayEnvironment'])) {
      throw const ApiException(502, 'Không đọc được phương thức thanh toán.');
    }
    return AvailablePaymentMethods(
      cod: value['cod'] as bool,
      sepay: value['sepay'] == true,
      sepaySandbox: value['sepaySandbox'] as bool,
      environment: value['sepayEnvironment'] as String?,
    );
  }

  Future<OnlinePaymentSnapshot> snapshot(String orderId) async {
    final owner = session;
    final order = orderFromApi(
      await api.get('/orders/${Uri.encodeComponent(orderId)}'),
    );
    checkSession(owner);
    if (order.id != orderId || !order.isOnlinePayment) {
      throw const ApiException(409, 'Đơn hàng không dùng SePay.');
    }
    final value = asMap(
      await api.get('/payments/orders/${Uri.encodeComponent(orderId)}'),
    );
    checkSession(owner);
    if (value['orderId'] != orderId ||
        value['attempts'] is! List ||
        value['refunds'] is! List) {
      throw const ApiException(502, 'Không xác minh được giao dịch.');
    }
    final attempts = asList(value['attempts']).map((entry) {
      final row = asMap(entry);
      return OnlinePaymentAttempt(
        id: row['id'] as String,
        status: row['status'] as String,
        amount: (row['amount'] as num).toDouble(),
        currency: row['currency'] as String,
        expiresAt: DateTime.parse(row['expires_at'] as String),
      );
    }).toList();
    final payment = OnlinePaymentStatus(
      attempts: attempts,
      refundStatuses: asList(
        value['refunds'],
      ).map((entry) => asMap(entry)['status'] as String).toList(),
    );
    final available = await methods();
    checkSession(owner);
    return OnlinePaymentSnapshot(
      order: order,
      payment: payment,
      methods: available,
    );
  }

  Future<OnlineCheckout> checkout(String orderId) async {
    final owner = session;
    final key = await attemptStore.keyFor(owner.$1, orderId);
    checkSession(owner);
    final value = asMap(
      await api.post(
        '/payments/orders/${Uri.encodeComponent(orderId)}/checkout',
        {},
        headers: {'Idempotency-Key': key},
      ),
    );
    checkSession(owner);
    final url = Uri.tryParse(value['checkoutUrl'] as String? ?? '');
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        url.hasQuery ||
        url.hasFragment ||
        url.port != 443 ||
        url.host == 'localhost' ||
        url.host.endsWith('.localhost') ||
        url.host.contains(':') ||
        RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(url.host) ||
        !RegExp(
          r'^/api/v1/payments/sepay/checkouts/[a-f0-9]{64}$',
        ).hasMatch(url.path)) {
      throw const ApiException(502, 'Đường dẫn thanh toán không hợp lệ.');
    }
    final expires = DateTime.parse(value['expiresAt'] as String);
    if (!expires.isAfter(DateTime.now())) {
      throw const ApiException(409, 'Lượt thanh toán đã hết hạn.');
    }
    return OnlineCheckout(url: url, expiresAt: expires);
  }
}
