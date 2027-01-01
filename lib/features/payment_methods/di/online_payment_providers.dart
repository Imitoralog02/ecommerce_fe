import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/remote_repositories.dart';
import '../../checkout/di/checkout_providers.dart';
import '../data/online_payment_repository.dart';
import '../data/payment_attempt_store.dart';
import '../domain/entities/online_payment.dart';

final paymentAttemptStoreProvider = Provider<PaymentAttemptStore>(
  (ref) => MemoryPaymentAttemptStore(),
);
final onlinePaymentRepositoryProvider = Provider<OnlinePaymentRepository?>((
  ref,
) {
  final checkout = ref.watch(checkoutRepositoryProvider);
  return checkout is RemoteCheckoutRepository
      ? OnlinePaymentRepository(
          checkout.api,
          ref.watch(paymentAttemptStoreProvider),
        )
      : null;
});
final availablePaymentMethodsProvider =
    FutureProvider.autoDispose<AvailablePaymentMethods>((ref) {
      return ref.watch(onlinePaymentRepositoryProvider)?.methods() ??
          Future.value(
            const AvailablePaymentMethods(cod: true, sepaySandbox: false),
          );
    }, retry: (count, error) => null);
