import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../di/online_payment_providers.dart';

class OnlinePaymentOption extends ConsumerWidget {
  const OnlinePaymentOption({
    super.key,
    this.selected = false,
    this.onSelected,
  });
  final bool selected;
  final VoidCallback? onSelected;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final methods = ref.watch(availablePaymentMethodsProvider);
    final available = methods.asData?.value.productionAvailable == true;
    final subtitle = methods.isLoading
        ? 'Đang kiểm tra phương thức thanh toán…'
        : methods.hasError
        ? 'Không tải được phương thức thanh toán. Vui lòng thử lại.'
        : available
        ? 'Chọn ngân hàng và thanh toán trên cổng SePay. Số tiền lấy từ đơn hàng.'
        : 'Thanh toán online chưa sẵn sàng. Hiện bạn có thể chọn COD.';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.cardBorder,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            key: const ValueKey('sepay-payment-option'),
            leading: Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.account_balance_outlined,
              color: available ? AppColors.primary : AppColors.textMuted,
            ),
            title: const Text('Thanh toán ngân hàng · SePay'),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(subtitle),
            ),
            onTap: available ? onSelected : null,
          ),
          if (methods.hasError || !available && !methods.isLoading)
            TextButton(
              onPressed: () => ref.invalidate(availablePaymentMethodsProvider),
              child: const Text('Kiểm tra lại'),
            ),
        ],
      ),
    );
  }
}
