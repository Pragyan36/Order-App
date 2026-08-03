import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';

import '../../../../core/widgets/app_bottom_nav.dart';

import '../../../../core/widgets/responsive_layout.dart';



class StaffShellPage extends StatelessWidget {

  const StaffShellPage({super.key, required this.child});



  final Widget child;



  int _selectedIndex(String location) {

    if (location.startsWith(AppRoutes.staffPayments)) return 1;

    if (location.startsWith(AppRoutes.staffProfile)) return 2;

    return 0;

  }



  void _onTap(BuildContext context, int index) {

    switch (index) {

      case 0:

        context.go(AppRoutes.staff);

      case 1:

        context.go(AppRoutes.staffPayments);

      case 2:

        context.go(AppRoutes.staffProfile);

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

          icon: Icons.room_service_outlined,

          selectedIcon: Icons.room_service_rounded,

          label: 'Orders',

        ),

        AppBottomNavItem(

          icon: Icons.payments_outlined,

          selectedIcon: Icons.payments_rounded,

          label: 'Payments',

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


