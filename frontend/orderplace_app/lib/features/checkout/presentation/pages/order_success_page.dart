import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/shared_widgets.dart';

class OrderSuccessPage extends StatelessWidget {
  const OrderSuccessPage({super.key, this.orderId});

  final String? orderId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 72,
                  color: AppColors.success,
                ),
              )
                  .animate()
                  .scale(
                    begin: const Offset(0.5, 0.5),
                    end: const Offset(1, 1),
                    duration: 600.ms,
                    curve: Curves.elasticOut,
                  )
                  .fadeIn(duration: 400.ms),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Order Placed!',
                style: Theme.of(context).textTheme.headlineMedium,
              )
                  .animate()
                  .fadeIn(delay: 200.ms)
                  .slideY(begin: 0.2, end: 0),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Your order has been sent to the kitchen. Sit back and relax!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              )
                  .animate()
                  .fadeIn(delay: 350.ms),
              if (orderId != null) ...[
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.receipt_long, color: AppColors.textMuted),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Order ID: ${orderId!.substring(0, 8).toUpperCase()}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 450.ms),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: orderId != null
                      ? () => context.go('/order-tracking/$orderId')
                      : null,
                  icon: const Icon(Icons.track_changes),
                  label: const Text('Track Order'),
                ),
              ).animate().fadeIn(delay: 550.ms).slideY(begin: 0.3, end: 0),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => context.go(AppRoutes.home),
                  child: const Text('Order More'),
                ),
              ).animate().fadeIn(delay: 650.ms),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
