import '../../../../core/widgets/public_product_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/product_visual_widget.dart';
import '../../../checkout/presentation/views/checkout_screen.dart';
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
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null,
        centerTitle: true,
        title: Text(
          'Giỏ hàng (${cart.totalItemCount})',
          style: const TextStyle(
            fontFamily: AppTypography.serifFont,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (cart.items.isNotEmpty)
            IconButton(
              tooltip: strings.clearCartTooltip,
              onPressed: notifier.clearCart,
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
            ),
        ],
      ),
      body: cart.items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 56,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      strings.emptyCartTitle,
                      textAlign: TextAlign.center,
                      style: AppTypography.editorialTitle,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      strings.emptyCartSubtitle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: onStartShopping,
                      child: Text(strings.startShoppingAction),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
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
                        onChanged: purchasable.isEmpty
                            ? null
                            : (_) => notifier.selectAll(!allSelected),
                        semanticLabel: 'Chọn tất cả sản phẩm',
                      ),
                      const Expanded(
                        child: Text(
                          'Chọn tất cả',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        '${cart.items.length} mẫu',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.divider),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: notifier.refreshFromServer,
                    child: ListView.builder(
                      key: const ValueKey('populated_cart'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(12),
                      itemCount: cart.items.length,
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
                          onDecrease: () => notifier.decrementQuantity(index),
                          onIncrease: () => notifier.incrementQuantity(index),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: cart.items.isEmpty
          ? null
          : Material(
              color: Colors.white,
              child: SafeArea(
                top: false,
                child: Container(
                  key: const ValueKey('cart-payment-summary'),
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.divider)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Đã chọn ${cart.selectedItemCount} sản phẩm',
                                  key: const ValueKey('cart-selected-count'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  cart.formattedSubtotal,
                                  key: const ValueKey('cart-selected-price'),
                                  style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Tạm tính',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        cart.selectedItems.isEmpty
                            ? 'Chọn sản phẩm bạn muốn mua để thanh toán.'
                            : cart.hasSelectedUnavailableItems
                            ? 'Bỏ chọn sản phẩm không còn bán để tiếp tục.'
                            : 'Phí giao hàng và mã ưu đãi được tính khi thanh toán.',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          key: const ValueKey('cart-checkout'),
                          onPressed: !cart.canCheckout
                              ? null
                              : () => Navigator.push(
                                  context,
                                  AppRouter.page(
                                    builder: (_) => const CheckoutScreen(),
                                  ),
                                ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(0, 10, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.cardBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Checkbox(
              key: ValueKey('cart-select-${item.selectionKey}'),
              value: selected,
              activeColor: AppColors.primary,
              semanticLabel:
                  'Chọn ${item.product.title}, cỡ ${item.selectedSize}, ${item.selectedColor}',
              onChanged: item.available || selected
                  ? (value) => onSelected(value ?? false)
                  : null,
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: SizedBox(
              width: 62,
              height: 82,
              child: item.product.imagePath == null
                  ? ProductVisualWidget(
                      imageType: item.product.imageType,
                      size: 60,
                    )
                  : PublicProductImage(
                      item.product.imagePath!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ProductVisualWidget(
                        imageType: item.product.imageType,
                        size: 60,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),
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
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cỡ ${item.selectedSize} · ${item.selectedColor}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      item.available ? item.formattedTotalPrice : '—',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _QuantityButton(
                          icon: Icons.remove,
                          label: 'Giảm số lượng',
                          onTap: item.available ? onDecrease : null,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text('${item.quantity}'),
                        ),
                        _QuantityButton(
                          icon: Icons.add,
                          label: 'Tăng số lượng',
                          onTap: item.available ? onIncrease : null,
                        ),
                      ],
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Xóa sản phẩm',
                    onPressed: onRemove,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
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
