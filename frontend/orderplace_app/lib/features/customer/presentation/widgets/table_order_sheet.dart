import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/cubits/app_cubits.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/utils/table_status_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/ui_components.dart';
import 'table_party_picker.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class CustomerTableOrderSheet extends StatefulWidget {
  const CustomerTableOrderSheet({
    super.key,
    this.summary,
    this.table,
  });

  final TableSummaryModel? summary;
  final TableModel? table;

  static Future<void> show(
    BuildContext context, {
    TableSummaryModel? summary,
    TableModel? table,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CustomerTableOrderSheet(
        summary: summary,
        table: table,
      ),
    );
  }

  @override
  State<CustomerTableOrderSheet> createState() =>
      _CustomerTableOrderSheetState();
}

class _CustomerTableOrderSheetState extends State<CustomerTableOrderSheet> {
  final _tableRepository = getIt<TableRepository>();
  TableModel? _table;
  TablePartyModel? _selectedParty;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTable();
  }

  Future<void> _loadTable() async {
    final qrCode = widget.table?.qrCode ?? widget.summary?.qrCode;
    if (qrCode == null) {
      setState(() {
        _error = 'Table not found';
        _loading = false;
      });
      return;
    }

    try {
      final table = await _tableRepository.getTableByQr(qrCode);
      if (mounted) {
        setState(() {
          _table = table;
          _selectedParty = table.selectedParty;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load table order');
          _loading = false;
        });
      }
    }
  }

  Future<void> _continueOrdering(TableModel table) async {
    var party = _selectedParty ?? table.selectedParty;
    if (table.requiresPartySelection && party == null) {
      party = await showTablePartyPicker(context, table: table);
      if (party == null || !mounted) return;
      setState(() => _selectedParty = party);
    }

    final session = context.read<SessionCubit>();
    final currentUserId = context.read<AuthBloc>().state.currentUserId;
    session.setTable(table, party: party, currentUserId: currentUserId);
    final order = party?.currentOrder ?? table.effectiveOrder;
    final isOwnOrder = canCustomerModifyOpenOrder(order, currentUserId);
    if (!mounted) return;
    Navigator.pop(context);
    final partyLabel = party != null ? ' (${party.label})' : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isOwnOrder
              ? 'Add more food to Table ${table.number}$partyLabel'
              : 'You are now ordering at Table ${table.number}$partyLabel',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    final table = _table;

    return Container(
      margin: const EdgeInsets.all(16),
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Flexible(
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: EmptyState(
                          icon: Icons.error_outline,
                          title: _error!,
                          action: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _loading = true;
                                _error = null;
                              });
                              _loadTable();
                            },
                            child: const Text('Retry'),
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                        child: _TableOrderContent(
                          table: table!,
                          selectedParty: _selectedParty,
                        ),
                      ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              children: [
                if (table != null) ...[
                  if (table.requiresPartySelection && _selectedParty == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'This table is split. Choose your party when you start ordering.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.cardLabel,
                            ),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: PrimaryButton(
                      label: isOpenOrder(
                        _selectedParty?.currentOrder ?? table.effectiveOrder,
                      )
                          ? 'Add more to this order'
                          : table.requiresPartySelection
                              ? 'Choose party & order'
                              : 'Order at this table',
                      onPressed: () => _continueOrdering(table),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TableOrderContent extends StatelessWidget {
  const _TableOrderContent({
    required this.table,
    this.selectedParty,
  });

  final TableModel table;
  final TablePartyModel? selectedParty;

  @override
  Widget build(BuildContext context) {
    final party = selectedParty;
    final order = party?.currentOrder ?? table.effectiveOrder;
    final statusColor = tableStatusColor(table.status);
    final splitLabel = party?.label ?? table.splitBadgeLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(Icons.table_bar_rounded, color: statusColor),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    table.displayTitle(party: party),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (splitLabel != null) ...[
                    const SizedBox(height: 6),
                    TableSplitBadge(label: splitLabel, compact: true),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${table.capacity} seats · ${tableStatusLabel(table.status)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (table.isSplit) ...[
          const SizedBox(height: 16),
          Text(
            'Parties at this table',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          ...table.parties.where((p) => p.isActive).map((activeParty) {
            final partyOrder = activeParty.currentOrder;
            final isSelected = party?.id == activeParty.id;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.secondary.withValues(alpha: 0.08)
                    : AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppColors.secondary : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activeParty.label,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          partyOrder != null
                              ? 'Order #${partyOrder.orderNumber} · ${orderStatusLabel(partyOrder.status)}'
                              : 'No order yet',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.secondary,
                      size: 18,
                    ),
                ],
              ),
            );
          }),
        ],
        const SizedBox(height: 20),
        if (order == null || order.items.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                Icon(Icons.shopping_bag_outlined, color: AppColors.textMuted),
                SizedBox(width: 12),
                Expanded(
                  child: Text('No order on this table yet.'),
                ),
              ],
            ),
          )
        else ...[
          Row(
            children: [
              Text(
                'Current order',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              StatusBadge(status: orderStatusLabel(order.status)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Order #${order.orderNumber}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                for (var i = 0; i < order.items.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  _OrderItemRow(item: order.items[i]),
                ],
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Row(
                    children: [
                      Text(
                        '${order.itemCount} item(s)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Spacer(),
                      Text(
                        formatCurrency(order.total),
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _OrderItemRow extends StatelessWidget {
  const _OrderItemRow({required this.item});

  final OrderItemModel item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${item.quantity}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                if (item.variantName != null && item.variantName!.isNotEmpty)
                  Text(
                    item.variantName!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Text(
            formatCurrency(item.totalPrice),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
