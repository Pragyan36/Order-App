import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/ui_components.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class TricoreProfilePage extends StatelessWidget {
  const TricoreProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    final bottomPad = context.bottomNavPadding;
    final horizontal = context.pagePadding.left;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, bottomPad),
        children: [
          Text(
            'Profile',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 20),
          AppCard(
            variant: AppCardVariant.light,
            borderRadius: AppRadius.lg,
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.fullName ?? 'Tricore Admin',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  user?.email ?? 'tricore@tricore.com',
                  style: const TextStyle(color: AppColors.cardLabel),
                ),
                const SizedBox(height: 8),
                const Text(
                  'You build and sell separate order apps for each company.',
                  style: TextStyle(color: AppColors.cardLabel),
                ),
                const SizedBox(height: 8),
                const StatusBadge(status: 'SUPER_ADMIN'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Sign out',
            icon: Icons.logout_rounded,
            onPressed: () {
              context.read<AuthBloc>().add(const AuthLogoutRequested());
            },
          ),
        ],
      ),
    );
  }
}
