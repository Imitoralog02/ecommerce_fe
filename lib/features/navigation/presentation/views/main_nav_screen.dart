import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/navigation/guest_access.dart';
import '../../../../core/connectivity/presentation/demo_connectivity_mode.dart';
import '../../../../core/widgets/floating_liquid_glass_dock.dart';
import '../../../../core/widgets/no_internet_screen.dart';
import '../../../cart/presentation/viewmodels/cart_viewmodel.dart';
import '../../../cart/presentation/views/cart_screen.dart';
import '../../../home/presentation/views/home_screen.dart';
import '../../../notifications/presentation/views/notifications_screen.dart';
import '../../../notifications/presentation/viewmodels/notification_viewmodel.dart';
import '../../../profile/presentation/views/profile_screen.dart';
import '../../../shop/presentation/views/shop_screen.dart';
import '../../../chatbot/presentation/chatbot_screen.dart';

class MainNavScreen extends ConsumerStatefulWidget {
  final int initialIndex;

  const MainNavScreen({super.key, this.initialIndex = 0});

  @override
  ConsumerState<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends ConsumerState<MainNavScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    if (index >= 2 && index != 5 && !requireLogin(context, ref)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _currentIndex = index);
    if (index == 2) {
      ref.read(notificationViewModelProvider.notifier).refresh();
    } else if (index == 3) {
      ref.read(cartViewModelProvider.notifier).refreshFromServer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSimulatedOffline = ref.watch(demoConnectivityModeProvider);
    final cartState = ref.watch(cartViewModelProvider);
    final unreadNotifications = ref.watch(unreadNotificationCountProvider);

    final screens = [
      HomeScreen(
        onOpenCart: () => _selectTab(3),
        onOpenSearch: () => _selectTab(1),
      ),
      const ShopScreen(),
      const NotificationsScreen(showBackButton: false),
      CartScreen(onStartShopping: () => _selectTab(1)),
      const ProfileScreen(),
      ChatbotScreen(
        onOpenShop: () => _selectTab(1),
        onOpenAccount: () => _selectTab(4),
      ),
    ];

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          _selectTab(0);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: isSimulatedOffline
            ? NoInternetScreen(
                isDemoMode: true,
                onExitDemo: () => ref
                    .read(demoConnectivityModeProvider.notifier)
                    .setOffline(false),
              )
            : IndexedStack(
                index: _currentIndex,
                children: [
                  for (var index = 0; index < screens.length; index++)
                    HeroMode(
                      enabled: index == _currentIndex,
                      child: screens[index],
                    ),
                ],
              ),
        bottomNavigationBar: isSimulatedOffline
            ? null
            : FloatingLiquidGlassDock(
                selectedIndex: _currentIndex,
                cartItemCount: cartState.totalItemCount,
                unreadNotificationsCount: unreadNotifications,
                onItemSelected: _selectTab,
              ),
      ),
    );
  }
}
