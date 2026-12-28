import '../widgets/remote_storefront_banners.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/navigation/guest_access.dart';
import '../../../../core/network/remote_repositories.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/sample_catalog_notice.dart';
import '../../../cart/presentation/viewmodels/cart_viewmodel.dart';
import '../../../product_detail/presentation/views/product_detail_screen.dart';
import '../../domain/entities/product_entity.dart';
import '../../di/featured_products_provider.dart';
import '../../di/storefront_providers.dart';
import '../viewmodels/home_viewmodel.dart';
import '../widgets/editorial_home_story.dart';
import '../widgets/home_closing_section.dart';
import '../widgets/home_discovery_section.dart';
import '../widgets/neora_essentials_section.dart';
import '../../../notifications/presentation/views/notifications_screen.dart';
import '../../../shop/presentation/views/lookbook_screen.dart';
import '../../../wallet/presentation/views/voucher_wallet_screen.dart';
import '../../../shop/presentation/views/shop_screen.dart';
import '../../../search/presentation/viewmodels/search_filter_viewmodel.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenCart;
  final VoidCallback? onOpenSearch;

  const HomeScreen({super.key, required this.onOpenCart, this.onOpenSearch});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  int _selectedFeedTab = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<ProductEntity> _getFilteredProducts(List<ProductEntity> allProducts) {
    switch (_selectedFeedTab) {
      case 1: // Nữ
        final list = allProducts
            .where(
              (p) =>
                  p.title.toLowerCase().contains('đầm') ||
                  p.title.toLowerCase().contains('váy') ||
                  p.title.toLowerCase().contains('len') ||
                  p.title.toLowerCase().contains('nữ'),
            )
            .toList();
        return list.isNotEmpty ? list : allProducts;
      case 2: // Nam
        final list = allProducts
            .where(
              (p) =>
                  p.title.toLowerCase().contains('nam') ||
                  p.title.toLowerCase().contains('sơ mi') ||
                  p.title.toLowerCase().contains('hoodie') ||
                  p.title.toLowerCase().contains('jeans'),
            )
            .toList();
        return list.isNotEmpty ? list : allProducts;
      case 3: // Phụ kiện
        final list = allProducts
            .where(
              (p) =>
                  p.title.toLowerCase().contains('túi') ||
                  p.title.toLowerCase().contains('giày') ||
                  p.title.toLowerCase().contains('sneaker'),
            )
            .toList();
        return list.isNotEmpty ? list : allProducts;
      default:
        return allProducts;
    }
  }

  void _openLookbook() {
    _openLookbookForOccasion('Đi làm');
  }

  void _openProduct(ProductEntity product) {
    Navigator.push(
      context,
      AppRouter.page(builder: (_) => ProductDetailScreen(product: product)),
    );
  }

  void _openCategory(String category) {
    ref.read(searchFilterViewModelProvider.notifier).setCategory(category);
    Navigator.push(context, AppRouter.page(builder: (_) => const ShopScreen()));
  }

  void _openLookbookForOccasion(String occasion) {
    Navigator.push(
      context,
      AppRouter.page(builder: (_) => LookbookScreen(initialOccasion: occasion)),
    );
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final homeState = ref.watch(homeViewModelProvider);
    final cartCount = ref.watch(cartViewModelProvider).totalItemCount;

    if (homeState.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (homeState.errorMessage != null && homeState.allProducts.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(homeState.errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () =>
                      ref.read(homeViewModelProvider.notifier).loadHomeData(),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final featured =
        ref.watch(productRepositoryProvider) is RemoteProductRepository &&
            !homeState.usingSampleCatalog
        ? ref.watch(featuredProductsProvider)
        : null;
    final products = featured?.asData?.value ?? homeState.featuredProducts;
    final filteredProducts = _getFilteredProducts(products);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(featuredProductsProvider);
            ref.invalidate(storefrontBannersProvider);
            await ref.read(homeViewModelProvider.notifier).loadHomeData();
          },
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Brand masthead and account actions.
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 14, 6),
                  child: Row(
                    children: [
                      Text(
                        'NÉORA',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.3),
                        style: AppTypography.brandLogo,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'MẶC ĐẸP MỖI NGÀY',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.4,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          IconButton(
                            tooltip: strings.cartTab,
                            onPressed: widget.onOpenCart,
                            icon: const Icon(
                              Icons.shopping_bag_outlined,
                              size: 21,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (cartCount > 0)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 15,
                                  minHeight: 15,
                                ),
                                child: Center(
                                  child: Text(
                                    '$cartCount',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      IconButton(
                        tooltip: strings.notificationsTab,
                        onPressed: () {
                          if (!requireLogin(context, ref)) return;
                          Navigator.push(
                            context,
                            AppRouter.page(
                              builder: (_) => const NotificationsScreen(),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.notifications_none_rounded,
                          size: 21,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (homeState.usingSampleCatalog)
                SliverToBoxAdapter(
                  child: SampleCatalogNotice(
                    onRetry: () =>
                        ref.read(homeViewModelProvider.notifier).loadHomeData(),
                  ),
                ),

              if (homeState.errorMessage != null &&
                  homeState.allProducts.isNotEmpty)
                SliverToBoxAdapter(
                  child: MaterialBanner(
                    content: Text(
                      'Đang hiển thị dữ liệu lần tải trước. ${homeState.errorMessage}',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => ref
                            .read(homeViewModelProvider.notifier)
                            .loadHomeData(),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
                  child: Material(
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.cardBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: widget.onOpenSearch,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.search_rounded,
                              color: AppColors.primary,
                              size: 21,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Tìm món đồ hợp với bạn',
                                style: AppTypography.body,
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: AppColors.textMuted,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: RemoteStorefrontBanners()),

              // 3. Editorial Hero + Stylist Occasion Picker + Everyday Living
              SliverToBoxAdapter(
                child: EditorialHomeStory(
                  onDiscover: widget.onOpenSearch,
                  onLookbook: _openLookbook,
                  onOccasionTap: _openLookbookForOccasion,
                  shoppingSection: HomeDiscoverySection(
                    products: homeState.allProducts,
                    onCategoryTap: _openCategory,
                    onProductTap: _openProduct,
                    onSeeAll: widget.onOpenSearch,
                  ),
                ),
              ),

              // 4. "Món cơ bản mỗi ngày" editorial essentials section
              if (featured?.hasError == true)
                SliverToBoxAdapter(
                  child: TextButton.icon(
                    onPressed: () => ref.invalidate(featuredProductsProvider),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text(
                      'Không tải được sản phẩm nổi bật. Thử lại',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: NeoraEssentialsSection(
                  products: filteredProducts,
                  selectedTab: _selectedFeedTab,
                  onTabSelected: (idx) {
                    setState(() {
                      _selectedFeedTab = idx;
                    });
                  },
                  onSeeAll: widget.onOpenSearch,
                  onStyleTap: _openLookbook,
                  onProductTap: _openProduct,
                  onQuickAdd: (product) async {
                    if (!requireLogin(context, ref)) return;
                    final added = await ref
                        .read(cartViewModelProvider.notifier)
                        .addToCartConfirmed(product);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          added
                              ? strings.addedProductToCart(product.title)
                              : ref.read(cartViewModelProvider).errorMessage ??
                                    'Không thể thêm sản phẩm vào giỏ hàng.',
                        ),
                        backgroundColor: AppColors.primary,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ),

              SliverToBoxAdapter(
                child: HomeClosingSection(
                  onOpenWeekendLooks: () => _openLookbookForOccasion('Đi chơi'),
                  onOpenVouchers: () {
                    if (!requireLogin(context, ref)) return;
                    Navigator.push(
                      context,
                      AppRouter.page(
                        builder: (_) => const VoucherWalletScreen(),
                      ),
                    );
                  },
                  onBackToTop: _scrollToTop,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
