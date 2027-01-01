import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

abstract interface class PaymentAttemptStore {
  Future<String> keyFor(String owner, String orderId);
}

class MemoryPaymentAttemptStore implements PaymentAttemptStore {
  final _keys = <(String, String), String>{};
  @override
  Future<String> keyFor(String owner, String orderId) async =>
      _keys.putIfAbsent((owner, orderId), () => const Uuid().v4());
}

class PreferencesPaymentAttemptStore implements PaymentAttemptStore {
  PreferencesPaymentAttemptStore(this.preferences);
  final SharedPreferences preferences;
  final _pending = <String, Future<String>>{};
  @override
  Future<String> keyFor(String owner, String orderId) {
    final key =
        'online_payment_request_${Uri.encodeComponent(owner)}_${Uri.encodeComponent(orderId)}';
    return _pending.putIfAbsent(key, () async {
      final saved = preferences.getString(key);
      if (saved != null && Uuid.isValidUUID(fromString: saved)) return saved;
      final value = const Uuid().v4();
      if (!await preferences.setString(key, value)) {
        throw StateError('Cannot save payment request');
      }
      return value;
    });
  }
}
