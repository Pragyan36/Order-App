import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/socket_service.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../orders/presentation/bloc/order_bloc.dart';

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  final _socket = getIt<SocketService>();
  final _authRepository = getIt<AuthRepository>();
  OrderBloc? _orderBloc;

  @override
  void initState() {
    super.initState();
    _setupRealtimeUpdates();
  }

  Future<void> _setupRealtimeUpdates() async {
    await _socket.connect();
    final restaurantId = await _authRepository.getRestaurantId();
    if (restaurantId != null) {
      _socket.joinRestaurant(restaurantId);
    }
    _socket.onOrderUpdated((_) {
      _orderBloc?.add(const OrdersLoadRequested(OrderLoadType.live));
    });
  }

  @override
  void dispose() {
    _socket.socket?.off('orderUpdated');
    super.dispose();
  }

  void _reloadOrders() {
    _orderBloc?.add(const OrdersLoadRequested(OrderLoadType.live));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final bloc = getIt<OrderBloc>()
          ..add(const OrdersLoadRequested(OrderLoadType.live));
        _orderBloc = bloc;
        return bloc;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Live Orders'),
          actions: [
            BlocBuilder<OrderBloc, OrderState>(
              builder: (context, state) {
                return IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: state is OrdersLoading ? null : _reloadOrders,
                );
              },
            ),
          ],
        ),
        body: BlocConsumer<OrderBloc, OrderState>(
          listener: (context, state) {
            if (state is OrderUpdated) {
              _reloadOrders();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Order #${state.order.orderNumber} updated to ${orderStatusLabel(state.order.status)}',
                  ),
                ),
              );
            } else if (state is OrdersError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message)),
              );
            }
          },
          builder: (context, state) {
            if (state is OrdersLoading) {
              return ListView.separated(
                padding: context.listPadding(),
                itemCount: 4,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (_, __) => const AppCard(
                  child: SkeletonLoader(height: 80, width: double.infinity),
                ),
              );
            }

            if (state is OrdersError) {
              return EmptyState(
                icon: Icons.error_outline,
                title: state.message,
                action: ElevatedButton(
                  onPressed: _reloadOrders,
                  child: const Text('Retry'),
                ),
              );
            }

            final orders = state is OrdersLoaded
                ? state.orders
                : state is OrderUpdated
                    ? [state.order]
                    : <OrderModel>[];

            if (orders.isEmpty) {
              return const EmptyState(
                icon: Icons.inbox_outlined,
                title: 'No live orders',
                subtitle: 'New orders will appear here in real-time',
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                _reloadOrders();
                await Future<void>.delayed(const Duration(milliseconds: 500));
              },
              child: ListView.separated(
                padding: context.listPadding(),
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: orders.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  return _LiveOrderCard(order: orders[index]);
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LiveOrderCard extends StatefulWidget {
  const _LiveOrderCard({required this.order});

  final OrderModel order;

  @override
  State<_LiveOrderCard> createState() => _LiveOrderCardState();
}

class _LiveOrderCardState extends State<_LiveOrderCard> {
  final _repository = getIt<OrderRepository>();
  OrderModel? _order;
  bool _loadingDetails = false;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _loadFullOrder();
  }

  @override
  void didUpdateWidget(covariant _LiveOrderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id ||
        oldWidget.order.itemCount != widget.order.itemCount ||
        oldWidget.order.total != widget.order.total ||
        oldWidget.order.items.length != widget.order.items.length) {
      _order = widget.order;
      _loadFullOrder();
    }
  }

  Future<void> _loadFullOrder() async {
    setState(() => _loadingDetails = true);
    try {
      final full = await _repository.getOrder(widget.order.id);
      if (mounted) {
        setState(() {
          _order = full;
          _loadingDetails = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _order = widget.order;
          _loadingDetails = false;
        });
      }
    }
  }

  String? _nextStatus(OrderStatus current) {
    switch (current) {
      case OrderStatus.placed:
        return 'ACCEPTED';
      case OrderStatus.accepted:
        return 'PREPARING';
      case OrderStatus.preparing:
        return 'READY';
      case OrderStatus.ready:
        return 'SERVED';
      case OrderStatus.served:
        return 'COMPLETED';
      default:
        return null;
    }
  }

  String _nextLabel(OrderStatus current) {
    switch (current) {
      case OrderStatus.placed:
        return 'Accept';
      case OrderStatus.accepted:
        return 'Start Preparing';
      case OrderStatus.preparing:
        return 'Mark Ready';
      case OrderStatus.ready:
        return 'Mark Served';
      case OrderStatus.served:
        return 'Complete';
      default:
        return 'Update';
    }
  }

  String _itemsSummary(OrderModel order) {
    final lines = order.items.length;
    final pieces = order.itemCount;
    if (lines == 0) return '0 items';
    if (lines == pieces) return '$pieces items';
    return '$lines dishes · $pieces pcs';
  }

  @override
  Widget build(BuildContext context) {
    final order = _order ?? widget.order;
    final nextStatus = _nextStatus(order.status);
    final items = order.items;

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
                      'Order #${order.orderNumber}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${order.tableDisplayLabel} · ${_itemsSummary(order)}',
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
          if (_loadingDetails)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.md),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Text(
                'No line items returned for this order.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
            )
          else ...[
            const Divider(height: AppSpacing.lg),
            Row(
              children: [
                Text(
                  'All order items (${items.length})',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const Spacer(),
                Text(
                  '${order.itemCount} pcs total',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const ClampingScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  return _OrderItemLine(item: items[index]);
                },
              ),
            ),
          ],
          if (order.notes != null && order.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Note: ${order.notes}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontStyle: FontStyle.italic,
                  ),
            ),
          ],
          if (nextStatus != null) ...[
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => context.read<OrderBloc>().add(
                      OrderStatusUpdateRequested(
                        orderId: order.id,
                        status: nextStatus,
                      ),
                    ),
                child: Text(_nextLabel(order.status)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderItemLine extends StatelessWidget {
  const _OrderItemLine({required this.item});

  final OrderItemModel item;

  @override
  Widget build(BuildContext context) {
    final name = item.variantName != null
        ? '${item.name} (${item.variantName})'
        : item.name;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '${item.quantity}x',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              if (item.notes != null && item.notes!.trim().isNotEmpty)
                Text(
                  item.notes!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                        fontStyle: FontStyle.italic,
                      ),
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          formatCurrency(item.totalPrice),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
        ),
      ],
    );
  }
}
