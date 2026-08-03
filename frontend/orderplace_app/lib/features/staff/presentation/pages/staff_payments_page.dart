import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../orders/presentation/bloc/order_bloc.dart';

class StaffPaymentsPage extends StatelessWidget {
  const StaffPaymentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<OrderBloc>()..add(const OrdersLoadRequested(OrderLoadType.live)),
      child: BlocBuilder<OrderBloc, OrderState>(
        builder: (context, state) {
          final orders = state is OrdersLoaded
              ? state.orders
                  .where((o) =>
                      o.status == OrderStatus.served ||
                      o.status == OrderStatus.ready)
                  .toList()
              : <OrderModel>[];

          return Scaffold(
            appBar: AppBar(
              title: const Text('Payments'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () => context.read<OrderBloc>().add(
                        const OrdersLoadRequested(OrderLoadType.live),
                      ),
                ),
              ],
            ),
            body: state is OrdersLoading && orders.isEmpty
                ? ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: 4,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, __) => const AppCard(
                      child: SkeletonLoader(height: 80, width: double.infinity),
                    ),
                  )
                : orders.isEmpty
                    ? const EmptyState(
                        icon: Icons.payments_outlined,
                        title: 'No pending payments',
                        subtitle: 'Served orders awaiting payment appear here',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: orders.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          return OrderCard(
                            tableNumber: order.tableNumber ?? '-',
                            partyLabel: order.tablePartyLabel,
                            orderNumber: order.orderNumber,
                            itemCount: order.itemCount,
                            total: order.total,
                            status: orderStatusLabel(order.status),
                            onTap: () => context.push(
                              '/payment/${order.id}',
                            ),
                          );
                        },
                      ),
          );
        },
      ),
    );
  }
}
