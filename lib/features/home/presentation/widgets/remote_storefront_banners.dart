import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/widgets/public_product_image.dart';
import '../../di/home_providers.dart';
import '../../di/storefront_providers.dart';
import '../../../product_detail/presentation/views/product_detail_screen.dart';
import '../../../support/presentation/views/help_center_screen.dart';
import '../../../orders/presentation/views/order_history_screen.dart';
import '../../../search/presentation/viewmodels/search_filter_viewmodel.dart';
import '../../../../core/navigation/guest_access.dart';
import '../../../shop/presentation/views/shop_screen.dart';

class RemoteStorefrontBanners extends ConsumerWidget {
  const RemoteStorefrontBanners({super.key});
  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> banner,
  ) async {
    final target = banner['target_type'];
    Widget? screen;
    if (target == 'PRODUCT') {
      try {
        final product = await ref
            .read(productRepositoryProvider)
            .getProductById(banner['target_value'] as String);
        if (!context.mounted) return;
        if (product == null) throw StateError('Sản phẩm hiện không mở bán.');
        screen = ProductDetailScreen(product: product);
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('$error')));
        }
        return;
      }
    } else if (target == 'SUPPORT') {
      screen = const HelpCenterScreen();
    } else if (target == 'RETURNS') {
      if (!requireLogin(context, ref)) return;
      screen = const OrderHistoryScreen(initialTabIndex: 4);
    } else if (target == 'CATEGORY') {
      ref
          .read(searchFilterViewModelProvider.notifier)
          .setCategory(banner['target_value'] as String);
      screen = const ShopScreen();
    }
    if (screen != null && context.mounted) {
      Navigator.of(context).push(AppRouter.page(builder: (_) => screen!));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banners = ref.watch(storefrontBannersProvider);
    return banners.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => TextButton.icon(
        onPressed: () => ref.invalidate(storefrontBannersProvider),
        icon: const Icon(Icons.refresh),
        label: const Text('Tải lại thông tin cửa hàng'),
      ),
      data: (items) => Column(
        children: items.map((banner) {
          final dark = banner['theme'] != 'NEUTRAL';
          final color = banner['theme'] == 'INDIGO'
              ? const Color(0xFF292A53)
              : dark
              ? const Color(0xFF642A3D)
              : const Color(0xFFF0E9E2);
          return Card(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            color: color,
            child: InkWell(
              onTap: () => _open(context, ref, banner),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (banner['image_id'] != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: PublicProductImage(
                          '/api/v1/catalog-images/${banner['image_id']}',
                          width: double.infinity,
                          height: 160,
                          fit: BoxFit.cover,
                        ),
                      ),
                    if ((banner['badge_text'] as String? ?? '').isNotEmpty)
                      Text(
                        banner['badge_text'] as String,
                        style: TextStyle(
                          color: dark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    Text(
                      banner['title'] as String,
                      style: TextStyle(
                        color: dark ? Colors.white : Colors.black87,
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      banner['subtitle'] as String? ?? '',
                      style: TextStyle(
                        color: dark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                    if ((banner['cta_text'] as String? ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          '${banner['cta_text']} →',
                          style: TextStyle(
                            color: dark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
