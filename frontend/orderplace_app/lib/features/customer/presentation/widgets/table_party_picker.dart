import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/models.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';

Future<TablePartyModel?> showTablePartyPicker(
  BuildContext context, {
  required TableModel table,
}) async {
  final parties = table.parties.where((p) => p.isActive).toList();
  if (parties.isEmpty) return null;
  if (parties.length == 1) return parties.first;

  return showModalBottomSheet<TablePartyModel>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Choose your party',
            style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Table ${table.number} is split. Pick the party you belong to.',
            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                  color: AppColors.cardLabel,
                ),
          ),
          const SizedBox(height: 16),
          ...parties.map((party) {
            final order = party.currentOrder;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                variant: AppCardVariant.light,
                borderRadius: AppRadius.lg,
                onTap: () => Navigator.pop(ctx, party),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            party.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            order != null
                                ? 'Order #${order.orderNumber} · ${formatCurrency(order.total)}'
                                : 'No order yet',
                            style: const TextStyle(
                              color: AppColors.cardLabel,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    ),
  );
}
