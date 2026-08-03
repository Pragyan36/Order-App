import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/cubits/app_cubits.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/responsive_layout.dart';

class CustomerShellPage extends StatelessWidget {
  const CustomerShellPage({super.key, required this.child});

  final Widget child;

  int _selectedIndex(String location) {
    if (location.startsWith(AppRoutes.staff)) return 1;
    if (location.startsWith(AppRoutes.orderHistory)) return 1;
    if (location.startsWith(AppRoutes.cart)) return 2;
    if (location.startsWith(AppRoutes.profile)) return 3;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(AppRoutes.home);
      case 1:
        context.go(AppRoutes.orderHistory);
      case 2:
        context.go(AppRoutes.cart);
      case 3:
        context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final selected = _selectedIndex(location);
    final cartCount = context.watch<CartCubit>().itemCount;
    final onQrScan = location.startsWith(AppRoutes.qrScan);

    return AdaptiveShell(
      selectedIndex: selected,
      onSelected: (index) => _onTap(context, index),
      centerAction: AppBottomNavCenterAction(
        icon: Icons.qr_code_scanner_rounded,
        label: 'Scan',
        selected: onQrScan,
        onTap: () => context.go(AppRoutes.qrScan),
      ),
      items: [
        const AppBottomNavItem(
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
          label: 'Home',
        ),
        const AppBottomNavItem(
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long_rounded,
          label: 'Orders',
        ),
        AppBottomNavItem(
          icon: Icons.shopping_bag_outlined,
          selectedIcon: Icons.shopping_bag_rounded,
          label: 'Cart',
          badge: cartCount > 0 ? cartCount : null,
        ),
        const AppBottomNavItem(
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          label: 'Profile',
        ),
      ],
      child: child,
    );
  }
}
