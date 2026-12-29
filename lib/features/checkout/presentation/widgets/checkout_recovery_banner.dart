import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/network/remote_repositories.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../../orders/presentation/views/order_detail_screen.dart';
import '../viewmodels/checkout_viewmodel.dart';

/// Remains reachable when a committed order has already emptied the server cart.
class CheckoutRecoveryBanner extends ConsumerWidget {
  const CheckoutRecoveryBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(authViewModelProvider.select((state) => state.isAuthenticated));
    final state = ref.watch(checkoutViewModelProvider);
    final repository = ref.watch(checkoutRepositoryProvider);
    if (repository is! RemoteCheckoutRepository ||
        !repository.hasPendingOrder) {
      return const SizedBox.shrink();
    }
    return Padding(
      key: const ValueKey('checkout-pending-recovery'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Có lần đặt hàng chưa xác minh kết quả'),
        subtitle: const Text(
          'Kiểm tra đơn trước khi đặt lại để tránh mua trùng.',
        ),
        trailing: TextButton(
          onPressed: state.isProcessing
              ? null
              : () async {
                  final order = await ref
                      .read(checkoutViewModelProvider.notifier)
                      .resolvePendingOrder();
                  if (!context.mounted) return;
                  if (!repository.api.isAuthenticated) {
                    await ref
                        .read(authViewModelProvider.notifier)
                        .restoreSession();
                    if (!context.mounted) return;
                    Navigator.of(context).pushNamed(AppRoutes.auth);
                    return;
                  }
                  if (order != null) {
                    Navigator.of(context).push(
                      AppRouter.page(
                        builder: (_) => OrderDetailScreen(order: order),
                      ),
                    );
                    return;
                  }
                  final message = ref
                      .read(checkoutViewModelProvider)
                      .errorMessage;
                  if (message != null) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(message)));
                  }
                },
          child: Text(state.isProcessing ? 'Đang kiểm tra…' : 'Kiểm tra đơn'),
        ),
      ),
    );
  }
}
