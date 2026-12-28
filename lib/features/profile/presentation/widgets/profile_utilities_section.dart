import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/navigation/app_router.dart';
import '../../../../core/navigation/guest_access.dart';
import '../../../../core/network/remote_repositories.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../../wallet/presentation/viewmodels/wallet_viewmodel.dart';
import '../../../wallet/presentation/views/neora_rewards_screen.dart';
import '../../../wallet/presentation/views/voucher_wallet_screen.dart';

class ProfileUtilitiesSection extends ConsumerWidget {
  const ProfileUtilitiesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guest =
        ref.watch(authRepositoryProvider) is RemoteAuthRepository &&
        !ref.watch(authViewModelProvider).isAuthenticated;
    final wallet = guest ? null : ref.watch(walletViewModelProvider);

    void open(Widget screen) {
      if (!requireLogin(context, ref)) return;
      Navigator.push(context, AppRouter.page(builder: (_) => screen));
    }

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tiện ích của tôi',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Ví và xu demo, lưu trên thiết bị',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softPeach,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Ví/xu demo',
                        style: TextStyle(fontSize: 9, color: AppColors.primary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _UtilityItem(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Ví NÉORA',
                    highlight: wallet?.isActivated == true
                        ? wallet!.formattedCashBalance
                        : 'Kích hoạt ví',
                    caption: wallet?.isActivated == true
                        ? 'Đã kích hoạt'
                        : 'Nhận 100.000đ',
                    outlined: wallet?.isActivated != true,
                    onTap: () => open(const NeoraWalletScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _UtilityItem(
                    icon: Icons.toll_outlined,
                    title: 'NÉORA Xu',
                    highlight: wallet == null || wallet.coinBalance == 0
                        ? 'Nhận 100 xu'
                        : '${wallet.formattedCoinBalance} xu',
                    caption: wallet?.checkedInToday == true
                        ? 'Đã điểm danh'
                        : 'mỗi ngày',
                    showDot: wallet != null && !wallet.checkedInToday,
                    onTap: () => open(const NeoraCoinsScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _UtilityItem(
                    icon: Icons.confirmation_number_outlined,
                    title: 'Kho voucher',
                    highlight: 'Mã ưu đãi',
                    caption: 'Khám phá ngay',
                    onTap: () => open(const VoucherWalletScreen()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UtilityItem extends StatelessWidget {
  const _UtilityItem({
    required this.icon,
    required this.title,
    required this.highlight,
    required this.caption,
    required this.onTap,
    this.outlined = false,
    this.showDot = false,
  });

  final IconData icon;
  final String title, highlight, caption;
  final VoidCallback onTap;
  final bool outlined, showDot;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: Column(
        children: [
          SizedBox(
            width: 42,
            height: 30,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 28, color: AppColors.textPrimary),
                if (showDot)
                  Positioned(
                    top: 0,
                    right: 3,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.textScalerOf(context).scale(12) * 1.3,
            ),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 24),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: outlined ? Border.all(color: AppColors.primary) : null,
            ),
            child: Text(
              highlight,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              fontSize: 10.5,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    ),
  );
}
