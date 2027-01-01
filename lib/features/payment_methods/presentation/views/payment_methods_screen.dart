import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/online_payment_option.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class PaymentMethodsScreen extends ConsumerWidget {
  const PaymentMethodsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      backgroundColor: AppColors.background,
      scrolledUnderElevation: 0,
      title: const Text('Phương thức thanh toán'),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Đang hỗ trợ', style: AppTypography.editorialTitle),
            const SizedBox(height: 14),
            _section(
              child: const ListTile(
                contentPadding: EdgeInsets.all(16),
                leading: Icon(
                  Icons.payments_outlined,
                  color: AppColors.primary,
                  size: 28,
                ),
                title: Text(
                  'Thanh toán khi nhận hàng (COD)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Thanh toán cho đơn vị vận chuyển khi nhận hàng. '
                    'Số tiền phải trả được xác nhận tại bước thanh toán.',
                    style: TextStyle(height: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Thanh toán trực tuyến',
              style: AppTypography.editorialTitle,
            ),
            const SizedBox(height: 14),
            const OnlinePaymentOption(),
            const SizedBox(height: 14),
            _section(
              child: const ListTile(
                contentPadding: EdgeInsets.all(16),
                leading: Icon(
                  Icons.account_balance_outlined,
                  color: AppColors.primary,
                ),
                title: Text('Liên kết tài khoản ngân hàng'),
                subtitle: Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Hiện chưa hỗ trợ lưu liên kết tài khoản. Bạn vẫn có thể thanh toán từng đơn trên cổng SePay và xác nhận tại ngân hàng.',
                    style: TextStyle(height: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _section(
              child: const Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.all(16),
                    leading: Icon(
                      Icons.credit_card_outlined,
                      color: AppColors.textMuted,
                    ),
                    title: Text('Thẻ đã lưu'),
                    subtitle: Text('Chưa hỗ trợ lưu thẻ trong NÉORA.'),
                  ),
                  Divider(height: 1, color: AppColors.cardBorder),
                  ListTile(
                    contentPadding: EdgeInsets.all(16),
                    leading: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: AppColors.textMuted,
                    ),
                    title: Text('Ví điện tử'),
                    subtitle: Text(
                      'MoMo, ZaloPay và Apple Pay chưa được tích hợp.',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _section({required Widget child}) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: child,
  );
}
