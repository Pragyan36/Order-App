import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../customer/presentation/widgets/table_floor_overview.dart';
import '../../../customer/presentation/widgets/table_order_sheet.dart';
import '../../../orders/presentation/bloc/order_bloc.dart';

class StaffPage extends StatefulWidget {
  const StaffPage({super.key});

  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  final _tableRepository = getIt<TableRepository>();
  RestaurantTableOverview? _tablesOverview;
  bool _tablesLoading = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadTables();
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) _loadTables();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTables() async {
    setState(() => _tablesLoading = true);
    try {
      final tables = await _tableRepository.getTables();
      if (!mounted) return;
      final counts = {
        for (final status in TableStatus.values) status: 0,
      };
      for (final table in tables) {
        counts[table.status] = (counts[table.status] ?? 0) + 1;
      }
      setState(() {
        _tablesOverview = RestaurantTableOverview(
          total: tables.length,
          counts: counts,
          tables: tables.map((table) => table.toSummary()).toList(),
        );
        _tablesLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _tablesLoading = false);
    }
  }

  Future<void> _refreshAll(OrderBloc orderBloc) async {
    orderBloc.add(const OrdersLoadRequested(OrderLoadType.live));
    await _loadTables();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<OrderBloc>()..add(const OrdersLoadRequested(OrderLoadType.live)),
      child: BlocConsumer<OrderBloc, OrderState>(
        listener: (context, state) {
          if (state is OrderUpdated) {
            context.read<OrderBloc>().add(
                  const OrdersLoadRequested(OrderLoadType.live),
                );
            _loadTables();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Order updated')),
            );
          } else if (state is OrdersError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          final orders = state is OrdersLoaded
              ? state.orders
              : state is OrderUpdated
                  ? [state.order]
                  : <OrderModel>[];

          final assigned = orders
              .where((o) =>
                  o.status != OrderStatus.completed &&
                  o.status != OrderStatus.cancelled &&
                  o.status != OrderStatus.paid)
              .toList();

          final splitTables = (_tablesOverview?.tables ?? [])
              .where((table) => table.isSplit)
              .toList();

          return Scaffold(
            appBar: AppBar(
              title: const Text('Waiter Dashboard'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => _refreshAll(context.read<OrderBloc>()),
                ),
              ],
            ),
            body: RefreshIndicator(
              onRefresh: () => _refreshAll(context.read<OrderBloc>()),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: context.listPadding().copyWith(bottom: 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TableFloorOverview(
                            overview: _tablesOverview,
                            loading: _tablesLoading,
                            onTableTap: (table) => CustomerTableOrderSheet.show(
                              context,
                              summary: table,
                            ),
                          ),
                          if (splitTables.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Split tables',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            ...splitTables.map(
                              (table) => Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: AppCard(
                                  onTap: () => CustomerTableOrderSheet.show(
                                    context,
                                    summary: table,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Table ${table.number}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(height: 6),
                                            TableSplitBadge(
                                              label: table.splitBadgeLabel ??
                                                  'Split table',
                                              compact: true,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: AppColors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Active orders',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ),
                    ),
                  ),
                  if (state is OrdersLoading && orders.isEmpty)
                    SliverPadding(
                      padding: context.listPadding(),
                      sliver: SliverList.separated(
                        itemCount: 3,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (_, __) => const AppCard(
                          child: SkeletonLoader(
                            height: 100,
                            width: double.infinity,
                          ),
                        ),
                      ),
                    )
                  else if (assigned.isEmpty)
                    SliverPadding(
                      padding: context.listPadding(),
                      sliver: const SliverToBoxAdapter(
                        child: EmptyState(
                          icon: Icons.room_service_outlined,
                          title: 'No active orders',
                          subtitle:
                              'Orders ready to serve will appear here. Split tables are shown above.',
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: context.listPadding(),
                      sliver: SliverList.separated(
                        itemCount: assigned.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          return _StaffOrderCard(order: assigned[index]);
                        },
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StaffOrderCard extends StatelessWidget {
  const _StaffOrderCard({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.tableDisplayLabel,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (order.tablePartyLabel != null) ...[
                      const SizedBox(height: 6),
                      TableSplitBadge(
                        label: order.tablePartyLabel!,
                        compact: true,
                      ),
                    ],
                    Text(
                      'Order #${order.orderNumber} · ${order.itemCount} items',
                    ),
                  ],
                ),
              ),
              StatusBadge(status: orderStatusLabel(order.status)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            formatCurrency(order.total),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              if (order.status == OrderStatus.placed)
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => context.read<OrderBloc>().add(
                          OrderStatusUpdateRequested(
                            orderId: order.id,
                            status: 'ACCEPTED',
                          ),
                        ),
                    child: const Text('Accept'),
                  ),
                ),
              if (order.status == OrderStatus.ready) ...[
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => context.read<OrderBloc>().add(
                          OrderStatusUpdateRequested(
                            orderId: order.id,
                            status: 'SERVED',
                          ),
                        ),
                    child: const Text('Mark Served'),
                  ),
                ),
              ],
              if (order.status == OrderStatus.served) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/payment/${order.id}'),
                    icon: const Icon(Icons.payment),
                    label: const Text('Payment'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
