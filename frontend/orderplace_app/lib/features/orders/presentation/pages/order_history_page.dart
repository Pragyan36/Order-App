import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../bloc/order_bloc.dart';

class OrderHistoryPage extends StatelessWidget {
  const OrderHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<OrderBloc>()..add(const OrdersLoadRequested(OrderLoadType.my)),
      child: Scaffold(
        appBar: AppBar(title: const Text('Order History')),
        body: BlocBuilder<OrderBloc, OrderState>(
          builder: (context, state) {
            if (state is OrdersLoading) {
              return ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: 5,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (_, __) => const AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonLoader(height: 18, width: 120),
                      SizedBox(height: 8),
                      SkeletonLoader(height: 14, width: 200),
                      SizedBox(height: 8),
                      SkeletonLoader(height: 16, width: 80),
                    ],
                  ),
                ),
              );
            }

            if (state is OrdersError) {
              return EmptyState(
                icon: Icons.error_outline,
                title: state.message,
                action: ElevatedButton(
                  onPressed: () => context.read<OrderBloc>().add(
                        const OrdersLoadRequested(OrderLoadType.my),
                      ),
                  child: const Text('Retry'),
                ),
              );
            }

            if (state is OrdersLoaded) {
              final orders = state.orders;
              if (orders.isEmpty) {
                return const EmptyState(
                  icon: Icons.history,
                  title: 'No orders yet',
                  subtitle: 'Your past orders will appear here',
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  context.read<OrderBloc>().add(
                        const OrdersLoadRequested(OrderLoadType.my),
                      );
                  await Future<void>.delayed(const Duration(milliseconds: 500));
                },
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return _OrderHistoryTile(order: order);
                  },
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

class _OrderHistoryTile extends StatelessWidget {
  const _OrderHistoryTile({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/order-tracking/${order.id}'),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(Icons.receipt_long),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order #${order.orderNumber}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${order.itemCount} items${order.tableNumber != null ? ' · ${order.tableDisplayLabel}' : ''}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (order.createdAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(order.createdAt!),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(status: orderStatusLabel(order.status)),
              const SizedBox(height: 8),
              Text(
                formatCurrency(order.total),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
