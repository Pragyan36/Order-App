import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';

class OrderTrackingPage extends StatefulWidget {
  const OrderTrackingPage({super.key, required this.orderId});

  final String orderId;

  @override
  State<OrderTrackingPage> createState() => _OrderTrackingPageState();
}

class _OrderTrackingPageState extends State<OrderTrackingPage> {
  final _repository = getIt<OrderRepository>();
  OrderModel? _order;
  String? _error;
  bool _loading = true;
  Timer? _pollTimer;

  static const _timelineStatuses = [
    OrderStatus.placed,
    OrderStatus.accepted,
    OrderStatus.preparing,
    OrderStatus.ready,
    OrderStatus.served,
    OrderStatus.completed,
  ];

  @override
  void initState() {
    super.initState();
    _loadOrder();
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) => _loadOrder(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadOrder({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final order = await _repository.getOrder(widget.orderId);
      if (mounted) {
        setState(() {
          _order = order;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted && !silent) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load order');
          _loading = false;
        });
      }
    }
  }

  int _currentStepIndex(OrderStatus status) {
    final index = _timelineStatuses.indexOf(status);
    if (index >= 0) return index;
    if (status == OrderStatus.paid) {
      return _timelineStatuses.indexOf(OrderStatus.served);
    }
    return 0;
  }

  String _stepLabel(OrderStatus status) {
    switch (status) {
      case OrderStatus.placed:
        return 'Placed';
      case OrderStatus.accepted:
        return 'Accepted';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready';
      case OrderStatus.served:
        return 'Served';
      case OrderStatus.completed:
        return 'Completed';
      default:
        return status.name;
    }
  }

  IconData _stepIcon(OrderStatus status) {
    switch (status) {
      case OrderStatus.placed:
        return Icons.receipt_long;
      case OrderStatus.accepted:
        return Icons.thumb_up_alt_outlined;
      case OrderStatus.preparing:
        return Icons.restaurant;
      case OrderStatus.ready:
        return Icons.room_service;
      case OrderStatus.served:
        return Icons.check_circle_outline;
      case OrderStatus.completed:
        return Icons.celebration;
      default:
        return Icons.circle;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Order'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadOrder(),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading && _order == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.error_outline,
        title: _error!,
        action: ElevatedButton(
          onPressed: _loadOrder,
          child: const Text('Retry'),
        ),
      );
    }

    final order = _order!;
    final currentStep = _currentStepIndex(order.status);

    return RefreshIndicator(
      onRefresh: _loadOrder,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Order #${order.orderNumber}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    StatusBadge(status: orderStatusLabel(order.status)),
                  ],
                ),
                if (order.tableNumber != null) ...[
                  const SizedBox(height: 4),
                  Text(order.tableDisplayLabel),
                  if (order.tablePartyLabel != null) ...[
                    const SizedBox(height: 6),
                    TableSplitBadge(
                      label: order.tablePartyLabel!,
                      compact: true,
                    ),
                  ],
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  formatCurrency(order.total),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Order Status',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < _timelineStatuses.length; i++)
                  _TimelineStep(
                    label: _stepLabel(_timelineStatuses[i]),
                    icon: _stepIcon(_timelineStatuses[i]),
                    isCompleted: i < currentStep,
                    isActive: i == currentStep,
                    isLast: i == _timelineStatuses.length - 1,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Items',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                child: Row(
                  children: [
                    Text(
                      '${item.quantity}x',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: Text(item.name)),
                    Text(formatCurrency(item.totalPrice)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.label,
    required this.icon,
    required this.isCompleted,
    required this.isActive,
    required this.isLast,
  });

  final String label;
  final IconData icon;
  final bool isCompleted;
  final bool isActive;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.success.withValues(alpha: 0.15)
                      : isCompleted
                          ? AppColors.success
                          : AppColors.border.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCompleted && !isActive ? Icons.check : icon,
                  color: isCompleted || isActive ? AppColors.success : AppColors.textMuted,
                  size: 20,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: isCompleted ? AppColors.success : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                          color: isActive || isCompleted
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                        ),
                  ),
                  if (isActive)
                    Text(
                      'In progress...',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.success,
                          ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
