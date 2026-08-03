import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../orders/presentation/bloc/order_bloc.dart';

enum PaymentMethod { cash, card, upi }

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key, required this.orderId});

  final String orderId;

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  PaymentMethod _selected = PaymentMethod.cash;
  final _referenceController = TextEditingController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  String _methodString(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash:
        return 'CASH';
      case PaymentMethod.card:
        return 'CARD';
      case PaymentMethod.upi:
        return 'UPI';
    }
  }

  void _processPayment(BuildContext context) {
    setState(() => _isProcessing = true);
    context.read<OrderBloc>().add(OrderPaymentRequested(
          orderId: widget.orderId,
          method: _methodString(_selected),
          reference: _referenceController.text.trim().isEmpty
              ? null
              : _referenceController.text.trim(),
        ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<OrderBloc>(),
      child: BlocConsumer<OrderBloc, OrderState>(
        listener: (context, state) {
          if (state is OrderPaymentSuccess) {
            setState(() => _isProcessing = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Payment successful!')),
            );
            context.go('/order-tracking/${widget.orderId}');
          } else if (state is OrdersError) {
            setState(() => _isProcessing = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          final isProcessing = _isProcessing;

          return Scaffold(
            appBar: AppBar(title: const Text('Payment')),
            body: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select Payment Method',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _PaymentOption(
                            icon: Icons.payments_outlined,
                            title: 'Cash',
                            subtitle: 'Pay at the counter',
                            value: PaymentMethod.cash,
                            groupValue: _selected,
                            onChanged: (v) => setState(() => _selected = v!),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _PaymentOption(
                            icon: Icons.credit_card,
                            title: 'Card',
                            subtitle: 'Debit or credit card',
                            value: PaymentMethod.card,
                            groupValue: _selected,
                            onChanged: (v) => setState(() => _selected = v!),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _PaymentOption(
                            icon: Icons.account_balance_wallet_outlined,
                            title: 'UPI',
                            subtitle: 'Google Pay, PhonePe, etc.',
                            value: PaymentMethod.upi,
                            groupValue: _selected,
                            onChanged: (v) => setState(() => _selected = v!),
                          ),
                        ],
                      ),
                    ),
                    if (_selected != PaymentMethod.cash) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextField(
                        controller: _referenceController,
                        decoration: InputDecoration(
                          labelText: _selected == PaymentMethod.upi
                              ? 'UPI Transaction ID'
                              : 'Card Reference (last 4 digits)',
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AppCard(
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: AppColors.textMuted),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Your payment will be processed securely. Order ID: ${widget.orderId.substring(0, 8).toUpperCase()}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (isProcessing) const LoadingOverlay(message: 'Processing payment...'),
              ],
            ),
            bottomNavigationBar: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isProcessing ? null : () => _processPayment(context),
                    child: Text('Pay with ${_methodString(_selected)}'),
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

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final PaymentMethod value;
  final PaymentMethod groupValue;
  final ValueChanged<PaymentMethod?> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      onTap: () => onChanged(value),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.12)
                  : AppColors.border.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              icon,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Radio<PaymentMethod>(
            value: value,
            groupValue: groupValue,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
