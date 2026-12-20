import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/network/remote_repositories.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../cart/presentation/viewmodels/cart_viewmodel.dart';
import '../../domain/entities/promotion_offer.dart';
import '../viewmodels/checkout_viewmodel.dart';

class CheckoutCouponSheet extends ConsumerStatefulWidget {
  const CheckoutCouponSheet({super.key});

  @override
  ConsumerState<CheckoutCouponSheet> createState() =>
      _CheckoutCouponSheetState();
}

class _CheckoutCouponSheetState extends ConsumerState<CheckoutCouponSheet> {
  bool _initializing = true;
  String? _applyingCode;
  String? _applyError;
  String? _lastContext;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_reload());
    });
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final notifier = ref.read(checkoutViewModelProvider.notifier);
    _lastContext = notifier.offersContext;
    await notifier.loadOffers();
    if (mounted) setState(() => _initializing = false);
  }

  void _reloadIfChanged() {
    if (_applyingCode != null) return;
    final context = ref.read(checkoutViewModelProvider.notifier).offersContext;
    if (_lastContext == context) return;
    _lastContext = context;
    scheduleMicrotask(_reload);
  }

  Future<void> _choose(String code) async {
    if (_applyingCode != null) return;
    setState(() {
      _applyingCode = code;
      _applyError = null;
    });
    final applied = await ref
        .read(checkoutViewModelProvider.notifier)
        .applyCoupon(code);
    if (!mounted) return;
    if (applied) {
      Navigator.pop(context, code);
    } else {
      setState(() {
        _applyingCode = null;
        _applyError =
            ref.read(checkoutViewModelProvider).errorMessage ??
            'Chưa áp dụng được mã ưu đãi. Vui lòng thử lại.';
      });
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(checkoutViewModelProvider);
    final cart = ref.watch(cartViewModelProvider);
    final remote =
        ref.read(checkoutRepositoryProvider) is RemoteCheckoutRepository;
    final appliedCode = remote ? state.couponCode : cart.appliedCoupon;
    final busy = _applyingCode != null || state.isQuoting || state.isProcessing;
    ref.listen(cartViewModelProvider, (_, _) => _reloadIfChanged());
    ref.listen(
      checkoutViewModelProvider.select((value) => value.shippingType),
      (_, _) => _reloadIfChanged(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 12, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Ưu đãi phù hợp',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Đóng',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Dành cho ${cart.selectedItemCount} sản phẩm bạn đã chọn',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        if (appliedCode != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Đang dùng: $appliedCode',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : () => _choose(''),
                  child: const Text('Bỏ mã'),
                ),
              ],
            ),
          ),
        if (_applyError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(
              _applyError!,
              style: const TextStyle(color: AppColors.saleRed),
            ),
          ),
        const SizedBox(height: 12),
        const Divider(height: 1),
        Expanded(
          child: _initializing || state.isLoadingOffers
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Đang tìm ưu đãi phù hợp…'),
                    ],
                  ),
                )
              : state.offersError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(state.offersError!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _reload,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                )
              : state.offers.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.confirmation_number_outlined,
                          size: 40,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Chưa có ưu đãi phù hợp',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Hiện chưa có mã áp dụng được cho sản phẩm và cách giao hàng đã chọn.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.offers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, index) {
                    final offer = state.offers[index];
                    return _OfferCard(
                      offer: offer,
                      applied: appliedCode == offer.code,
                      loading: _applyingCode == offer.code,
                      onApply: busy || appliedCode == offer.code
                          ? null
                          : () => _choose(offer.code),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.applied,
    required this.loading,
    this.onApply,
  });
  final PromotionOffer offer;
  final bool applied, loading;
  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('checkout-offer-${offer.code}'),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: applied ? AppColors.primary : AppColors.cardBorder,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          offer.code,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(offer.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(
          offer.benefitLabel ??
              'Giảm ${CurrencyFormatter.vnd(offer.previewDiscount)}',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        if (offer.minSubtotal > 0) ...[
          const SizedBox(height: 6),
          Text(
            'Đơn từ ${CurrencyFormatter.vnd(offer.minSubtotal)}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
        if (offer.conditions case final conditions?) ...[
          const SizedBox(height: 6),
          Text(
            conditions,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
        if (offer.endsAt case final ends?) ...[
          const SizedBox(height: 6),
          Text(
            'Hạn dùng: ${DateFormat('dd/MM/yyyy').format(ends.toLocal())}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton(
            onPressed: onApply,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(applied ? 'Đang áp dụng' : 'Áp dụng'),
          ),
        ),
      ],
    ),
  );
}
