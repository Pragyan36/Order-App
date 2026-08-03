import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/cubits/app_cubits.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../orders/presentation/bloc/order_bloc.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  double _taxAmount(double subtotal, double taxRate) => subtotal * taxRate / 100;

  double _serviceCharge(double subtotal, double rate) => subtotal * rate / 100;

  void _placeOrder(BuildContext context) {
    final session = context.read<SessionCubit>().state;
    final cart = context.read<CartCubit>();

    if (session.restaurant == null || session.table == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a restaurant and table first')),
      );
      return;
    }

    if (cart.state.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your cart is empty')),
      );
      return;
    }

    final items = cart.state
        .map((item) => {
              'menuItemId': item.menuItem.id,
              'quantity': item.quantity,
              if (item.variant != null) 'variantId': item.variant!.id,
              if (item.notes != null) 'notes': item.notes,
            })
        .toList();

    final notes = _notesController.text.trim().isEmpty
        ? null
        : _notesController.text.trim();

    if (session.hasOpenOrder) {
      context.read<OrderBloc>().add(OrderAddItemsRequested(
            orderId: session.activeOrderId!,
            notes: notes,
            items: items,
          ));
      return;
    }

    context.read<OrderBloc>().add(OrderPlaceRequested(
          tableId: session.table!.id,
          restaurantId: session.restaurant!.id,
          tablePartyId: session.tableParty?.id,
          notes: notes,
          items: items,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<OrderBloc>(),
      child: BlocConsumer<OrderBloc, OrderState>(
        listener: (context, state) {
          if (state is OrderPlaced) {
            context.read<SessionCubit>().setActiveOrder(
                  state.order,
                  currentUserId: context.read<AuthBloc>().state.currentUserId,
                );
            context.read<CartCubit>().clear();
            context.go(AppRoutes.home);
          } else if (state is OrdersError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          final cart = context.watch<CartCubit>();
          final session = context.watch<SessionCubit>().state;
          final items = cart.state;
          final subtotal = cart.subtotal;
          final taxRate = session.restaurant?.taxRate ?? 5;
          final serviceRate = session.restaurant?.serviceChargeRate ?? 10;
          final taxEnabled = session.restaurant?.taxEnabled ?? true;
          final serviceEnabled = session.restaurant?.serviceChargeEnabled ?? true;
          final tax = taxEnabled ? _taxAmount(subtotal, taxRate) : 0.0;
          final service =
              serviceEnabled ? _serviceCharge(subtotal, serviceRate) : 0.0;
          final total = subtotal + tax + service;
          final isPlacing = state is OrderPlacing;
          final isAddMore = session.hasOpenOrder;

          if (items.isEmpty && !isPlacing) {
            return Scaffold(
              appBar: AppBar(title: const Text('Checkout')),
              body: EmptyState(
                icon: Icons.shopping_cart_outlined,
                title: 'Nothing to checkout',
                action: ElevatedButton(
                  onPressed: () => context.go(AppRoutes.home),
                  child: const Text('Back to Menu'),
                ),
              ),
            );
          }

          return Scaffold(
            appBar: AppBar(title: const Text('Checkout')),
            body: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    if (isAddMore)
                      AppCard(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.secondary
                                    .withValues(alpha: 0.12),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                              ),
                              child: const Icon(
                                Icons.add_circle_outline,
                                color: AppColors.secondary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                session.tableParty != null
                                    ? 'Adding more food to ${session.table!.displayTitle(party: session.tableParty)} order'
                                    : 'Adding more food to your Table ${session.table?.number ?? ''} order',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (isAddMore) const SizedBox(height: AppSpacing.md),
                    if (session.table != null)
                      AppCard(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                              child: const Icon(Icons.table_restaurant),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  session.table!.displayTitle(
                                    party: session.tableParty,
                                  ),
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                if (session.tableParty != null) ...[
                                  const SizedBox(height: 6),
                                  TableSplitBadge(
                                    label: session.tableParty!.label,
                                    compact: true,
                                  ),
                                ] else if (session.table!.splitBadgeLabel !=
                                    null) ...[
                                  const SizedBox(height: 6),
                                  TableSplitBadge(
                                    label: session.table!.splitBadgeLabel!,
                                    compact: true,
                                  ),
                                ],
                                Text(
                                  session.restaurant?.name ?? '',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Order Items',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ...items.map(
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
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.menuItem.name),
                                    if (item.variant != null)
                                      Text(
                                        item.variant!.name,
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                              Text(formatCurrency(item.totalPrice)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Special Instructions',
                        hintText: 'Any allergies or preferences...',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppCard(
                      child: Column(
                        children: [
                          _SummaryRow(label: 'Subtotal', value: formatCurrency(subtotal)),
                          if (taxEnabled) ...[
                            const SizedBox(height: AppSpacing.sm),
                            _SummaryRow(
                              label: 'Tax ($taxRate%)',
                              value: formatCurrency(tax),
                            ),
                          ],
                          if (serviceEnabled) ...[
                            const SizedBox(height: AppSpacing.sm),
                            _SummaryRow(
                              label: 'Service Charge ($serviceRate%)',
                              value: formatCurrency(service),
                            ),
                          ],
                          const Divider(height: AppSpacing.lg),
                          _SummaryRow(
                            label: 'Total',
                            value: formatCurrency(total),
                            isBold: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
                if (isPlacing)
                  LoadingOverlay(
                    message: isAddMore ? 'Adding items...' : 'Placing order...',
                  ),
              ],
            ),
            bottomNavigationBar: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.card,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isPlacing ? null : () => _placeOrder(context),
                    child: Text(
                      isAddMore
                          ? 'Add to Order · ${formatCurrency(total)}'
                          : 'Place Order · ${formatCurrency(total)}',
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  final String label;
  final String value;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
        : Theme.of(context).textTheme.bodyLarge;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(
          value,
          style: style?.copyWith(
            color: isBold ? AppColors.secondary : null,
          ),
        ),
      ],
    );
  }
}
