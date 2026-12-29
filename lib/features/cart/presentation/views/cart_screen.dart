import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/product_visual_widget.dart';
import '../../../../core/widgets/public_product_image.dart';
import '../../../checkout/presentation/views/checkout_screen.dart';
import '../../../checkout/presentation/widgets/checkout_recovery_banner.dart';
import '../../domain/entities/cart_item_entity.dart';
import '../viewmodels/cart_viewmodel.dart';

class CartScreen extends ConsumerWidget {
  final VoidCallback? onStartShopping;

  const CartScreen({super.key, this.onStartShopping});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final cart = ref.watch(cartViewModelProvider);
    final notifier = ref.read(cartViewModelProvider.notifier);
    final purchasable = cart.items.where((item) => item.available).toList();
    final selected = purchasable.where(cart.isSelected).length;
    final allSelected =
        purchasable.isNotEmpty && selected == purchasable.length;

    ref.listen<String?>(
      cartViewModelProvider.select((state) => state.errorMessage),
      (previous, next) {
        if (next == null || next.isEmpty || next == previous) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next),
            action: SnackBarAction(
              label: 'Thử lại',
              onPressed: notifier.refreshFromServer,
            ),
          ),
        );
      },
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                tooltip: 'Quay lại',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null,
        centerTitle: true,
        title: Text(
          'Giỏ hàng (${cart.totalItemCount})',
          style: AppTypography.editorialTitle,
        ),
        actions: [
          if (cart.items.isNotEmpty)
            IconButton(
              tooltip: strings.clearCartTooltip,
              onPressed: notifier.clearCart,
              icon: const Icon(Icons.delete_outline_rounded, size: 21),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            const CheckoutRecoveryBanner(),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: cart.items.isEmpty
                    ? _EmptyCart(onStartShopping: onStartShopping)
                    : Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                            child: Row(
                              children: [
                                Checkbox(
                                  key: const ValueKey('cart-select-all'),
                                  tristate: true,
                                  value: allSelected
                                      ? true
                                      : selected == 0
                                      ? false
                                      : null,
                                  activeColor: AppColors.primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  onChanged: purchasable.isEmpty
                                      ? null
                                      : (_) => notifier.selectAll(!allSelected),
                                  semanticLabel: 'Chọn tất cả sản phẩm',
                                ),
                                const Expanded(
                                  child: Text(
                                    'Chọn tất cả',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${cart.items.length} mẫu',
                                  style: AppTypography.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: AppColors.divider,
                          ),
                          Expanded(
                            child: RefreshIndicator(
                              onRefresh: notifier.refreshFromServer,
                              child: ListView.separated(
                                key: const ValueKey('populated_cart'),
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                itemCount: cart.items.length,
                                separatorBuilder: (_, _) => const Divider(
                                  height: 1,
                                  color: AppColors.divider,
                                ),
                                itemBuilder: (context, index) {
                                  final item = cart.items[index];
                                  return _CartProductTile(
                                    key: ValueKey(item.selectionKey),
                                    item: item,
                                    selected: cart.isSelected(item),
                                    onSelected: (value) =>
                                        notifier.selectItem(item, value),
                                    onRemove: () => notifier.removeFromCart(
                                      item.product.id,
                                      size: item.selectedSize,
                                      color: item.selectedColor,
                                    ),
                                    onDecrease: () =>
                                        notifier.decrementQuantity(index),
                                    onIncrease: () =>
                                        notifier.incrementQuantity(index),
                                  );
                                },
                              ),
                            ),
                          ),
                          _CartSummary(
                            cart: cart,
                            onCheckout: !cart.canCheckout
                                ? null
                                : () => Navigator.push(
                                    context,
                                    AppRouter.page(
                                      builder: (_) => const CheckoutScreen(),
                                    ),
                                  ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartSummary extends StatelessWidget {
  const _CartSummary({required this.cart, this.onCheckout});

  final CartState cart;
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('cart-payment-summary'),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tạm tính',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Đã chọn ${cart.selectedItemCount} sản phẩm',
                        key: const ValueKey('cart-selected-count'),
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    cart.formattedSubtotal,
                    key: const ValueKey('cart-selected-price'),
                    textAlign: TextAlign.right,
                    style: AppTypography.priceLarge.copyWith(fontSize: 21),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              cart.selectedItems.isEmpty
                  ? 'Chọn sản phẩm bạn muốn mua để thanh toán.'
                  : cart.hasSelectedUnavailableItems
                  ? 'Bỏ chọn sản phẩm không còn bán để tiếp tục.'
                  : 'Phí giao hàng và mã ưu đãi được tính khi thanh toán.',
              style: AppTypography.bodySmall.copyWith(fontSize: 10.5),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const ValueKey('cart-checkout'),
                onPressed: onCheckout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Thanh toán (${cart.selectedItemCount})',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartProductTile extends StatelessWidget {
  const _CartProductTile({
    super.key,
    required this.item,
    required this.selected,
    required this.onSelected,
    required this.onRemove,
    required this.onDecrease,
    required this.onIncrease,
  });

  final CartItemEntity item;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final VoidCallback onRemove, onDecrease, onIncrease;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final price = Text(
      item.available ? item.formattedTotalPrice : '—',
      style: AppTypography.price.copyWith(fontSize: 14),
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _QuantityButton(
                icon: Icons.remove,
                label: 'Giảm số lượng',
                onTap: item.available ? onDecrease : null,
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 26),
                child: Text(
                  '${item.quantity}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _QuantityButton(
                icon: Icons.add,
                label: 'Tăng số lượng',
                onTap: item.available ? onIncrease : null,
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Xóa sản phẩm',
          onPressed: onRemove,
          constraints: const BoxConstraints.tightFor(width: 36, height: 40),
          padding: EdgeInsets.zero,
          icon: const Icon(
            Icons.delete_outline_rounded,
            size: 19,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 28,
                child: Checkbox(
                  key: ValueKey('cart-select-${item.selectionKey}'),
                  value: selected,
                  activeColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  semanticLabel:
                      'Chọn ${item.product.title}, cỡ ${item.selectedSize}, ${item.selectedColor}',
                  onChanged: item.available || selected
                      ? (value) => onSelected(value ?? false)
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 80,
                  height: 100,
                  child: item.product.imagePath == null
                      ? ProductVisualWidget(
                          imageType: item.product.imageType,
                          size: 72,
                        )
                      : PublicProductImage(
                          item.product.imagePath!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => ProductVisualWidget(
                            imageType: item.product.imageType,
                            size: 72,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.available
                          ? item.product.title
                          : strings.productUnavailableLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Cỡ ${item.selectedSize} · ${item.selectedColor}',
                        style: AppTypography.bodySmall.copyWith(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stackActions =
                    constraints.maxWidth < 240 ||
                    MediaQuery.textScalerOf(context).scale(14) > 17;
                if (stackActions) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      price,
                      const SizedBox(height: 8),
                      Align(alignment: Alignment.centerRight, child: controls),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: price),
                    const SizedBox(width: 8),
                    controls,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 32,
    height: 36,
    child: IconButton(
      padding: EdgeInsets.zero,
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon, size: 16),
    ),
  );
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart({this.onStartShopping});

  final VoidCallback? onStartShopping;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(26),
              decoration: const BoxDecoration(
                color: AppColors.softPeach,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              strings.emptyCartTitle,
              textAlign: TextAlign.center,
              style: AppTypography.editorialTitle,
            ),
            const SizedBox(height: 8),
            Text(
              strings.emptyCartSubtitle,
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onStartShopping,
              child: Text(strings.startShoppingAction),
            ),
          ],
        ),
      ),
    );
  }
}
