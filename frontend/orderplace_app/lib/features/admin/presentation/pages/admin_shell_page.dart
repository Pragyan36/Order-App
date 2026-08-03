import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/responsive_layout.dart';

class AdminShellPage extends StatelessWidget {
  const AdminShellPage({super.key, required this.child});

  final Widget child;

  int _selectedIndex(String location) {
    if (location.startsWith(AppRoutes.adminOrders)) return 1;
    if (location.startsWith(AppRoutes.adminTables)) return 2;
    if (location.startsWith(AppRoutes.adminProfile) ||
        location.startsWith(AppRoutes.adminSettings) ||
        location.startsWith(AppRoutes.adminMenu) ||
        location.startsWith(AppRoutes.adminStaff) ||
        location.startsWith(AppRoutes.adminReports)) {
      return 3;
    }
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(AppRoutes.adminDashboard);
      case 1:
        context.go(AppRoutes.adminOrders);
      case 2:
        context.go(AppRoutes.adminTables);
      case 3:
        context.go(AppRoutes.adminProfile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final selected = _selectedIndex(location);

    return AdaptiveShell(
      selectedIndex: selected,
      onSelected: (index) => _onTap(context, index),
      items: const [
        AppBottomNavItem(
          icon: Icons.grid_view_outlined,
          selectedIcon: Icons.grid_view_rounded,
          label: 'Home',
        ),
        AppBottomNavItem(
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long_rounded,
          label: 'Orders',
        ),
        AppBottomNavItem(
          icon: Icons.table_restaurant_outlined,
          selectedIcon: Icons.table_restaurant_rounded,
          label: 'Tables',
        ),
        AppBottomNavItem(
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          label: 'Profile',
        ),
      ],
      child: child,
    );
  }
}
