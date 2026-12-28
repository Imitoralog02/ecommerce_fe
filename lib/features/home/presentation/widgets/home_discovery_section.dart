import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/public_product_image.dart';
import '../../domain/entities/product_entity.dart';
import 'product_card_widget.dart';

/// Shopping entry points use the loaded catalog; editorial images are bundled.
class HomeDiscoverySection extends StatelessWidget {
  final List<ProductEntity> products;
  final ValueChanged<String> onCategoryTap;
  final ValueChanged<ProductEntity> onProductTap;
  final VoidCallback? onSeeAll;

  const HomeDiscoverySection({
    super.key,
    required this.products,
    required this.onCategoryTap,
    required this.onProductTap,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final categories = <String, ProductEntity>{};
    for (final product in products) {
      if (product.category.trim().isNotEmpty) {
        categories.putIfAbsent(product.category, () => product);
      }
    }
    final entries = categories.entries.take(6).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (entries.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Bắt đầu từ điều bạn thích',
                style: AppTypography.editorialTitle,
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: SizedBox(
                      width: 72,
                      child: Column(
                        children: [
                          Material(
                            color: AppColors.studioGray,
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => onCategoryTap(entry.key),
                              child: Semantics(
                                button: true,
                                label: 'Khám phá ${entry.key}',
                                child: SizedBox(
                                  width: 72,
                                  height: 72,
                                  child: entry.value.imagePath != null
                                      ? PublicProductImage(
                                          entry.value.imagePath!,
                                          fit: BoxFit.cover,
                                        )
                                      : const Icon(
                                          Icons.checkroom_rounded,
                                          color: AppColors.primary,
                                        ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            entry.key,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 22),
          ],
          if (products.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'THE NÉORA EDIT',
                          style: AppTypography.architecturalCode,
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Thêm một chút mới mẻ',
                          style: AppTypography.editorialTitle,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onSeeAll,
                    tooltip: 'Xem toàn bộ sản phẩm',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.cardBorder),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height:
                  270 + (MediaQuery.textScalerOf(context).scale(13) - 13) * 3,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: products.take(8).length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, index) => SizedBox(
                  width: 156,
                  child: ProductCardWidget(
                    product: products[index],
                    onTap: () => onProductTap(products[index]),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
