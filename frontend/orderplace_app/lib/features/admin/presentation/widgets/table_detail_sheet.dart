import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/widgets/ui_components.dart';

/// Bottom sheet to view and edit an existing table.
class TableDetailSheet extends StatefulWidget {
  const TableDetailSheet({
    super.key,
    required this.table,
    required this.onUpdated,
  });

  final TableModel table;
  final VoidCallback onUpdated;

  static Future<void> show(
    BuildContext context, {
    required TableModel table,
    required VoidCallback onUpdated,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TableDetailSheet(table: table, onUpdated: onUpdated),
    );
  }

  @override
  State<TableDetailSheet> createState() => _TableDetailSheetState();
}

class _TableDetailSheetState extends State<TableDetailSheet> {
  final _repository = getIt<TableRepository>();
  late TableStatus _status;
  late TableModel _table;
  bool _saving = false;
  int _splitCount = 2;

  @override
  void initState() {
    super.initState();
    _table = widget.table;
    _status = widget.table.status;
    _splitCount = _table.activePartyCount > 1 ? _table.activePartyCount : 2;
  }

  String get _statusApiValue {
    switch (_status) {
      case TableStatus.available:
        return 'AVAILABLE';
      case TableStatus.occupied:
        return 'OCCUPIED';
      case TableStatus.reserved:
        return 'RESERVED';
      case TableStatus.cleaning:
        return 'CLEANING';
    }
  }

  Future<void> _splitTable() async {
    setState(() => _saving = true);
    try {
      final updated = await _repository.splitTable(
        _table.id,
        partyCount: _splitCount,
      );
      if (!mounted) return;
      setState(() {
        _table = updated;
        _status = updated.status;
        _saving = false;
      });
      widget.onUpdated();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Table split into $_splitCount parties'),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              apiErrorMessage(e, fallback: 'Failed to split table'),
            ),
          ),
        );
      }
    }
  }

  Future<void> _addParty() async {
    setState(() => _saving = true);
    try {
      await _repository.addParty(_table.id);
      final tables = await _repository.getTables();
      final updated = tables.firstWhere((t) => t.id == _table.id);
      if (!mounted) return;
      setState(() {
        _table = updated;
        _status = updated.status;
        _saving = false;
      });
      widget.onUpdated();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(apiErrorMessage(e))),
        );
      }
    }
  }

  Future<void> _closeParty(TablePartyModel party) async {
    setState(() => _saving = true);
    try {
      await _repository.closeParty(party.id);
      final tables = await _repository.getTables();
      final updated = tables.firstWhere((t) => t.id == _table.id);
      if (!mounted) return;
      setState(() {
        _table = updated;
        _status = updated.status;
        _saving = false;
      });
      widget.onUpdated();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(apiErrorMessage(e))),
        );
      }
    }
  }

  Future<void> _saveStatus() async {
    setState(() => _saving = true);
    try {
      await _repository.updateTable(
        widget.table.id,
        status: _statusApiValue,
      );
      if (!mounted) return;
      Navigator.pop(context);
      widget.onUpdated();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Table updated')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              apiErrorMessage(e, fallback: 'Failed to update table'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteTable() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Remove Table?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Text(
                'Deactivate table ${widget.table.number}? This cannot be undone.',
              ),
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Remove'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await _repository.deleteTable(widget.table.id);
      if (!mounted) return;
      Navigator.pop(context);
      widget.onUpdated();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Table ${widget.table.number} removed')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              apiErrorMessage(e, fallback: 'Failed to remove table'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return Container(
      margin: const EdgeInsets.all(16),
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Table ${widget.table.number}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: widget.table.qrCode),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('QR code copied')),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded),
                        tooltip: 'Copy QR',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'QR Code',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.table.qrCode,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Status', style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: TableStatus.values.map((status) {
                      final selected = _status == status;
                      return ChoiceChip(
                        label: Text(_label(status)),
                        selected: selected,
                        onSelected: (_) => setState(() => _status = status),
                        selectedColor: AppColors.primary.withValues(alpha: 0.12),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_table.capacity} seats',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Split table',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Split this table so different parties can order separately on the same table.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.cardLabel,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _splitCount.clamp(2, _table.capacity),
                          decoration: const InputDecoration(
                            labelText: 'Number of parties',
                          ),
                          items: List.generate(
                            _table.capacity - 1,
                            (index) => DropdownMenuItem(
                              value: index + 2,
                              child: Text('${index + 2} parties'),
                            ),
                          ),
                          onChanged: _saving
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _splitCount = value);
                                  }
                                },
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: _saving ? null : _splitTable,
                        child: const Text('Split'),
                      ),
                    ],
                  ),
                  if (_table.parties.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          'Active parties',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _saving ? null : _addParty,
                          child: const Text('Add party'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ..._table.parties.where((p) => p.isActive).map((party) {
                      final order = party.currentOrder;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    party.label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (order != null)
                                  Text(
                                    'Order #${order.orderNumber}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              party.qrCode,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: party.qrCode),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Party QR copied'),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy_rounded, size: 16),
                                  label: const Text('Copy party QR'),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _closeParty(party),
                                  child: const Text('Close party'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              8,
              24,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PrimaryButton(
                  label: 'Save Changes',
                  isLoading: _saving,
                  onPressed: _saveStatus,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _deleteTable,
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                  label: const Text(
                    'Remove Table',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _label(TableStatus status) {
    switch (status) {
      case TableStatus.available:
        return 'Available';
      case TableStatus.occupied:
        return 'Occupied';
      case TableStatus.reserved:
        return 'Reserved';
      case TableStatus.cleaning:
        return 'Cleaning';
    }
  }
}
