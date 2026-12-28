import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/navigation/guest_access.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../di/wallet_providers.dart';
import '../../domain/entities/voucher_entity.dart';
import '../../domain/services/wallet_day.dart';
import '../viewmodels/wallet_viewmodel.dart';

class NeoraWalletScreen extends StatelessWidget {
  const NeoraWalletScreen({super.key});

  @override
  Widget build(BuildContext context) => const _RewardsScreen(coins: false);
}

class NeoraCoinsScreen extends StatelessWidget {
  const NeoraCoinsScreen({super.key});

  @override
  Widget build(BuildContext context) => const _RewardsScreen(coins: true);
}

class _RewardsScreen extends ConsumerStatefulWidget {
  const _RewardsScreen({required this.coins});

  final bool coins;

  @override
  ConsumerState<_RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends ConsumerState<_RewardsScreen>
    with WidgetsBindingObserver {
  bool _confirmingActivation = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (mounted) {
        ref.read(walletViewModelProvider.notifier).refreshDailyStatus();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(walletViewModelProvider.notifier).refreshDailyStatus();
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _activate() async {
    if (_confirmingActivation || !requireLogin(context, ref)) return;
    _confirmingActivation = true;
    final repository = ref.read(walletRepositoryProvider);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Kích hoạt Ví NÉORA'),
          content: const Text(
            'Nhận 100.000đ vào số dư thưởng demo. Quà chỉ nhận một lần trên tài khoản '
            'và thiết bị này. Số dư không thể rút, chuyển hoặc dùng thanh toán đơn thật.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Để sau'),
            ),
            FilledButton(
              key: const ValueKey('confirm-wallet-activation'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Kích hoạt ví'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      if (!identical(repository, ref.read(walletRepositoryProvider))) {
        _message('Tài khoản đã thay đổi. Vui lòng mở lại ví.');
        return;
      }
      if (!requireLogin(context, ref)) return;
      final added = ref.read(walletViewModelProvider.notifier).activateWallet();
      _message(
        added
            ? 'Đã kích hoạt ví và nhận 100.000đ tiền thưởng demo.'
            : 'Ví đã được kích hoạt trước đó.',
      );
    } finally {
      _confirmingActivation = false;
    }
  }

  void _checkIn() {
    if (!requireLogin(context, ref)) return;
    final added = ref.read(walletViewModelProvider.notifier).checkInDaily();
    _message(
      added
          ? 'Điểm danh thành công! +100 xu, tương đương 100đ demo.'
          : 'Bạn đã nhận xu hôm nay. Hẹn bạn ngày mai!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(walletViewModelProvider);
    final transactions = state.transactions
        .where(
          (item) => widget.coins ? item.coinDelta != 0 : item.cashDelta != 0,
        )
        .toList();
    final now = ref.watch(walletClockProvider)().toLocal();
    final monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final checkedDays = state.transactions.map((item) => item.id).toSet();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.coins ? 'NÉORA Xu' : 'Ví NÉORA',
          style: AppTypography.editorialTitle,
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.primaryBurgundyDark],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        widget.coins
                            ? Icons.toll_outlined
                            : Icons.account_balance_wallet_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'NÉORA',
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: AppTypography.serifFont,
                            fontSize: 19,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      const Text(
                        'DEMO',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    widget.coins ? 'Số xu hiện có' : 'Số dư thưởng demo',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.coins
                        ? '${state.formattedCoinBalance} xu'
                        : state.isActivated
                        ? state.formattedCashBalance
                        : 'Chưa kích hoạt',
                    key: ValueKey(
                      widget.coins
                          ? 'neora-coin-balance'
                          : 'neora-wallet-balance',
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.coins
                        ? 'Tương đương ${state.formattedCoinValue} demo'
                        : state.isActivated
                        ? 'Ví đã kích hoạt · Quà chào mừng đã nhận'
                        : 'Kích hoạt và nhận ngay 100.000đ',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.coins
                        ? 'Mỗi ngày một chút niềm vui'
                        : 'Quà chào mừng dành cho bạn',
                    style: AppTypography.editorialTitle,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.coins
                        ? 'Điểm danh mỗi ngày để nhận 100 xu. '
                              'Mỗi 1 xu tương đương 1đ trong bản demo.'
                        : 'Tặng 100.000đ vào ví demo khi kích hoạt lần đầu. '
                              'Xu điểm danh được tích riêng trong NÉORA Xu.',
                    style: AppTypography.body,
                  ),
                  if (widget.coins) ...[
                    const SizedBox(height: 18),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(7, (index) {
                          final day = DateTime(
                            monday.year,
                            monday.month,
                            monday.day + index,
                          );
                          final checked = checkedDays.contains(
                            'daily_checkin_${WalletDay.key(day)}',
                          );
                          final today =
                              WalletDay.key(day) == WalletDay.key(now);
                          return Container(
                            width: 58,
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 4,
                            ),
                            decoration: BoxDecoration(
                              color: today
                                  ? AppColors.softPeach
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: today
                                    ? AppColors.primary
                                    : AppColors.cardBorder,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  today
                                      ? 'Hôm nay'
                                      : index == 6
                                      ? 'CN'
                                      : 'T${index + 2}',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.bodySmall.copyWith(
                                    fontSize: 9,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Icon(
                                  checked
                                      ? Icons.check_circle_rounded
                                      : Icons.toll_outlined,
                                  size: 22,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${day.day}/${day.month}',
                                  style: AppTypography.bodySmall.copyWith(
                                    fontSize: 9,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      key: ValueKey(
                        widget.coins
                            ? 'neora-daily-checkin'
                            : 'activate-neora-wallet',
                      ),
                      onPressed: widget.coins
                          ? state.checkedInToday
                                ? null
                                : _checkIn
                          : state.isActivated
                          ? null
                          : _activate,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(14),
                      ),
                      child: Text(
                        widget.coins
                            ? state.checkedInToday
                                  ? 'Đã nhận 100 xu hôm nay'
                                  : 'Điểm danh · Nhận 100 xu'
                            : state.isActivated
                            ? 'Đã nhận quà kích hoạt'
                            : 'Kích hoạt ví · Nhận 100.000đ',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _SectionCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ví và xu là tính năng demo, lưu riêng theo tài khoản '
                      'trên thiết bị này. Không thể rút, chuyển tiền hoặc thanh toán đơn thật. '
                      'Xóa dữ liệu ứng dụng sẽ làm mất số dư demo.',
                      style: AppTypography.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Text(
              widget.coins ? 'Lịch sử nhận xu' : 'Lịch sử ví',
              style: AppTypography.editorialTitle,
            ),
            const SizedBox(height: 12),
            if (transactions.isEmpty)
              const _SectionCard(
                child: Text(
                  'Chưa có hoạt động. Phần thưởng của bạn sẽ xuất hiện ở đây.',
                  style: AppTypography.body,
                ),
              )
            else
              _SectionCard(
                child: Column(
                  children: [
                    for (
                      var index = 0;
                      index < transactions.length;
                      index++
                    ) ...[
                      if (index > 0) const Divider(height: 28),
                      _TransactionRow(
                        transaction: transactions[index],
                        coins: widget.coins,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: child,
  );
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.transaction, required this.coins});
  final WalletTransactionEntity transaction;
  final bool coins;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    runSpacing: 8,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            transaction.title,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(transaction.date, style: AppTypography.bodySmall),
        ],
      ),
      Text(
        coins
            ? '${transaction.coinDelta > 0 ? '+' : ''}${transaction.coinDelta} xu'
            : '${transaction.cashDelta > 0 ? '+' : ''}${NumberFormat('#,###', 'vi_VN').format(transaction.cashDelta)}đ',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    ],
  );
}
