import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';

import '../../../../core/widgets/app_bottom_nav.dart';

import '../../../../core/widgets/responsive_layout.dart';



class KitchenShellPage extends StatelessWidget {

  const KitchenShellPage({super.key, required this.child});



  final Widget child;



  int _selectedIndex(String location) {

    if (location.startsWith(AppRoutes.kitchenProfile)) return 1;

    return 0;

  }



  void _onTap(BuildContext context, int index) {

    switch (index) {

      case 0:

        context.go(AppRoutes.kitchen);

      case 1:

        context.go(AppRoutes.kitchenProfile);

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

          icon: Icons.soup_kitchen_outlined,

          selectedIcon: Icons.soup_kitchen_rounded,

          label: 'Kitchen',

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


