import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/models.dart';
import '../../../../core/utils/table_status_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';

class TableFloorOverview extends StatelessWidget {
  const TableFloorOverview({
    super.key,
    required this.overview,
    this.loading = false,
    this.selectedTableId,
    this.onTableTap,
  });

  final RestaurantTableOverview? overview;
  final bool loading;
  final String? selectedTableId;
  final ValueChanged<TableSummaryModel>? onTableTap;

  @override
  Widget build(BuildContext context) {
    if (loading && overview == null) {
      return const AppCard(
        child: SkeletonLoader(height: 120, width: double.infinity),
      );
    }

    final data = overview;
    if (data == null || data.tables.isEmpty) {
      return const SizedBox.shrink();
    }

    return AppCard(
      padding: EdgeInsets.zero,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: AppColors.heroGradient,
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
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
                        'TABLES — LIVE',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 0,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final status in TableStatus.values) ...[
                            _StatusCount(
                              count: data.counts[status] ?? 0,
                              label: tableStatusLabel(status),
                              color: tableStatusColor(status),
                            ),
                            if (status != TableStatus.values.last)
                              Container(
                                width: 1,
                                height: 14,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                color: Colors.white.withValues(alpha: 0.15),
                              ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(
                    '${data.total} total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Tap a table to view order or add more food',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: data.tables.map((table) {
                final selected = table.id == selectedTableId;
                final color = tableStatusColor(table.status);
                final splitLabel = table.splitBadgeLabel;
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTableTap == null ? null : () => onTableTap!(table),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: selected
                          ? color
                          : Colors.white.withValues(alpha: 0.2),
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'T${table.number}',
                        style: TextStyle(
                          color: selected ? AppColors.textPrimary : Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      if (splitLabel != null) ...[
                        const SizedBox(width: 6),
                        TableSplitBadge(
                          label: splitLabel,
                          compact: true,
                          light: !selected,
                        ),
                      ],
                    ],
                  ),
                ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCount extends StatelessWidget {
  const _StatusCount({
    required this.count,
    required this.label,
    required this.color,
  });

  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 13, height: 1.3),
        children: [
          TextSpan(
            text: '$count ',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          TextSpan(
            text: label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
