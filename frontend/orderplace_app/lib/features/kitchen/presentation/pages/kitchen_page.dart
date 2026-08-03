import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../orders/presentation/bloc/order_bloc.dart';

class KitchenPage extends StatefulWidget {
  const KitchenPage({super.key});

  @override
  State<KitchenPage> createState() => _KitchenPageState();
}

class _KitchenPageState extends State<KitchenPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<OrderModel> _filterOrders(List<OrderModel> orders, int tabIndex) {
    switch (tabIndex) {
      case 0:
        return orders
            .where((o) =>
                o.status == OrderStatus.placed ||
                o.status == OrderStatus.accepted)
            .toList();
      case 1:
        return orders
            .where((o) => o.status == OrderStatus.preparing)
            .toList();
      case 2:
        return orders.where((o) => o.status == OrderStatus.ready).toList();
      case 3:
        return orders
            .where((o) =>
                o.status == OrderStatus.served ||
                o.status == OrderStatus.completed ||
                o.status == OrderStatus.paid)
            .toList();
      default:
        return orders;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<OrderBloc>()..add(const OrdersLoadRequested(OrderLoadType.kitchen)),
      child: BlocConsumer<OrderBloc, OrderState>(
        listener: (context, state) {
          if (state is OrderUpdated) {
            context.read<OrderBloc>().add(
                  const OrdersLoadRequested(OrderLoadType.kitchen),
                );
          } else if (state is OrdersError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          final allOrders = state is OrdersLoaded
              ? state.orders
              : state is OrderUpdated
                  ? [state.order]
                  : <OrderModel>[];

          return Scaffold(
            appBar: AppBar(
              title: const Text('Kitchen'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => context.read<OrderBloc>().add(
                        const OrdersLoadRequested(OrderLoadType.kitchen),
                      ),
                ),
              ],
              bottom: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabs: [
                  Tab(text: 'Live (${_filterOrders(allOrders, 0).length})'),
                  Tab(text: 'Preparing (${_filterOrders(allOrders, 1).length})'),
                  Tab(text: 'Ready (${_filterOrders(allOrders, 2).length})'),
                  Tab(text: 'Completed (${_filterOrders(allOrders, 3).length})'),
                ],
              ),
            ),
            body: state is OrdersLoading && allOrders.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: List.generate(4, (tabIndex) {
                      final orders = _filterOrders(allOrders, tabIndex);
                      if (orders.isEmpty) {
                        return EmptyState(
                          icon: Icons.restaurant,
                          title: 'No orders here',
                          subtitle: _emptySubtitle(tabIndex),
                        );
                      }
                      return RefreshIndicator(
                        onRefresh: () async {
                          context.read<OrderBloc>().add(
                                const OrdersLoadRequested(OrderLoadType.kitchen),
                              );
                          await Future<void>.delayed(
                            const Duration(milliseconds: 500),
                          );
                        },
                        child: ResponsiveListGrid(
                          padding: context.listPadding(),
                          listBreakpoint: Responsive.tablet,
                          minTileWidth: 360,
                          childAspectRatio: 0.92,
                          separatorHeight: AppSpacing.sm,
                          itemCount: orders.length,
                          itemBuilder: (context, index) {
                            return _KitchenOrderCard(
                              order: orders[index],
                              tabIndex: tabIndex,
                            );
                          },
                        ),
                      );
                    }),
                  ),
          );
        },
      ),
    );
  }

  String _emptySubtitle(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return 'New orders will appear here';
      case 1:
        return 'Orders being prepared show here';
      case 2:
        return 'Ready orders waiting for pickup';
      default:
        return 'Completed orders archive';
    }
  }
}

class _KitchenOrderCard extends StatelessWidget {
  const _KitchenOrderCard({
    required this.order,
    required this.tabIndex,
  });

  final OrderModel order;
  final int tabIndex;

  String? _actionStatus() {
    switch (order.status) {
      case OrderStatus.placed:
        return 'ACCEPTED';
      case OrderStatus.accepted:
        return 'PREPARING';
      case OrderStatus.preparing:
        return 'READY';
      case OrderStatus.ready:
        return 'SERVED';
      default:
        return null;
    }
  }

  String _actionLabel() {
    switch (order.status) {
      case OrderStatus.placed:
        return 'Accept Order';
      case OrderStatus.accepted:
        return 'Start Preparing';
      case OrderStatus.preparing:
        return 'Mark Ready';
      case OrderStatus.ready:
        return 'Mark Served';
      default:
        return 'Update';
    }
  }

  @override
  Widget build(BuildContext context) {
    final actionStatus = _actionStatus();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Order #${order.orderNumber}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusBadge(status: orderStatusLabel(order.status)),
            ],
          ),
          const SizedBox(height: 4),
          Text('${order.tableDisplayLabel} · ${order.itemCount} items'),
          const Divider(height: AppSpacing.lg),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      '${item.quantity}x',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(item.name)),
                ],
              ),
            ),
          ),
          if (order.notes != null && order.notes!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: [
                  const Icon(Icons.note, size: 16, color: AppColors.warning),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(order.notes!)),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            formatCurrency(order.total),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (actionStatus != null && tabIndex < 3) ...[
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => context.read<OrderBloc>().add(
                      OrderStatusUpdateRequested(
                        orderId: order.id,
                        status: actionStatus,
                      ),
                    ),
                child: Text(_actionLabel()),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
