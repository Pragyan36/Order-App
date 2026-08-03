import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/responsive_layout.dart';

class TricoreShellPage extends StatelessWidget {
  const TricoreShellPage({super.key, required this.child});

  final Widget child;

  int _selectedIndex(String location) {
    if (location.startsWith(AppRoutes.tricoreCompanies)) return 1;
    if (location.startsWith(AppRoutes.tricoreCodes)) return 2;
    if (location.startsWith(AppRoutes.tricoreApkBuilder)) return 2;
    if (location.startsWith(AppRoutes.tricoreProfile) ||
        location.contains('/tricore/companies/')) {
      return 3;
    }
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(AppRoutes.tricoreDashboard);
      case 1:
        context.go(AppRoutes.tricoreCompanies);
      case 2:
        context.go(AppRoutes.tricoreCodes);
      case 3:
        context.go(AppRoutes.tricoreProfile);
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
          icon: Icons.hub_outlined,
          selectedIcon: Icons.hub_rounded,
          label: 'Dashboard',
        ),
        AppBottomNavItem(
          icon: Icons.apartment_outlined,
          selectedIcon: Icons.apartment_rounded,
          label: 'Companies',
        ),
        AppBottomNavItem(
          icon: Icons.vpn_key_outlined,
          selectedIcon: Icons.vpn_key_rounded,
          label: 'Codes',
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
