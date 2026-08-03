import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../widgets/add_table_sheet.dart';
import '../widgets/table_detail_sheet.dart';
import '../widgets/table_order_qr_sheet.dart';

class TablesPage extends StatefulWidget {
  const TablesPage({super.key});

  @override
  State<TablesPage> createState() => _TablesPageState();
}

class _TablesPageState extends State<TablesPage> {
  final _repository = getIt<TableRepository>();
  List<TableModel>? _tables;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTables();
  }

  Future<void> _loadTables() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tables = await _repository.getTables();
      if (mounted) {
        setState(() {
          _tables = tables;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load tables');
          _loading = false;
        });
      }
    }
  }

  void _openAddTable() {
    AddTableSheet.show(context, onAdded: _loadTables);
  }

  void _openTableDetail(TableModel table) {
    TableDetailSheet.show(
      context,
      table: table,
      onUpdated: _loadTables,
    );
  }

  void _openTableSession(TableModel table) {
    TableOrderQrSheet.show(context, table: table);
  }

  Color _statusColor(TableStatus status) {
    switch (status) {
      case TableStatus.available:
        return AppColors.tableAvailable;
      case TableStatus.occupied:
        return AppColors.tableOccupied;
      case TableStatus.reserved:
        return AppColors.tableReserved;
      case TableStatus.cleaning:
        return AppColors.tableCleaning;
    }
  }

  String _statusLabel(TableStatus status) {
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

  Map<TableStatus, int> _statusCounts(List<TableModel> tables) {
    final counts = {
      TableStatus.available: 0,
      TableStatus.occupied: 0,
      TableStatus.reserved: 0,
      TableStatus.cleaning: 0,
    };
    for (final table in tables) {
      counts[table.status] = (counts[table.status] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final horizontal = context.pagePadding.left;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 0),
            child: Row(
              children: [
                const Spacer(),
                Material(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: _openAddTable,
                    borderRadius: BorderRadius.circular(12),
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(Icons.add_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: _loadTables,
                    borderRadius: BorderRadius.circular(12),
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(Icons.sync_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final bottomPad = context.bottomNavPadding;
    final horizontal = context.pagePadding.left;
    final contentPadding = EdgeInsets.fromLTRB(
      horizontal,
      12,
      horizontal,
      bottomPad,
    );

    if (_loading) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final grid = _gridConfig(context, constraints.maxWidth);
          return ListView(
            padding: contentPadding,
            children: [
              const SkeletonLoader(
                height: 120,
                width: double.infinity,
                borderRadius: 28,
              ),
              const SizedBox(height: 16),
              const SkeletonLoader(height: 20, width: double.infinity),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: grid.columns,
                  mainAxisSpacing: grid.spacing,
                  crossAxisSpacing: grid.spacing,
                  childAspectRatio: grid.aspectRatio,
                ),
                itemCount: 4,
                itemBuilder: (_, __) => const SkeletonLoader(
                  height: double.infinity,
                  width: double.infinity,
                  borderRadius: 20,
                ),
              ),
            ],
          );
        },
      );
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.table_restaurant,
        title: _error!,
        action: ElevatedButton(
          onPressed: _loadTables,
          child: const Text('Retry'),
        ),
      );
    }

    final tables = _tables ?? [];
    if (tables.isEmpty) {
      return EmptyState(
        icon: Icons.table_bar,
        title: 'No tables configured',
        subtitle: 'Add your first table to get started',
        action: ElevatedButton.icon(
          onPressed: _openAddTable,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Table'),
        ),
      );
    }

    final counts = _statusCounts(tables);

    return LayoutBuilder(
      builder: (context, constraints) {
        final grid = _gridConfig(context, constraints.maxWidth);

        return RefreshIndicator(
          onRefresh: _loadTables,
          color: AppColors.secondary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  12,
                  horizontal,
                  0,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _FloorPlanHeader(
                      counts: counts,
                      statusColor: _statusColor,
                      statusLabel: _statusLabel,
                    ),
                    const SizedBox(height: 8),
                    _StatusLegend(
                      statusColor: _statusColor,
                      statusLabel: _statusLabel,
                    ),
                    const SizedBox(height: 8),
                  ]),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  0,
                  horizontal,
                  bottomPad,
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: grid.columns,
                    mainAxisSpacing: grid.spacing,
                    crossAxisSpacing: grid.spacing,
                    childAspectRatio: grid.aspectRatio,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final table = tables[index];
                      final order = table.currentOrder;

                      return TableCard(
                        number: table.number,
                        statusLabel: table.isSplit
                            ? '${_statusLabel(table.status)} · ${table.activePartyCount} parties'
                            : _statusLabel(table.status),
                        statusColor: _statusColor(table.status),
                        capacity: table.capacity,
                        orderTotal: order != null
                            ? formatCurrency(order.total)
                            : null,
                        orderItemCount: order?.itemCount,
                        onTap: () => _openTableDetail(table),
                        onNewOrder: () => _openTableSession(table),
                        onViewOrder: () => _openTableSession(table),
                      );
                    },
                    childCount: tables.length,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  _TablesGridConfig _gridConfig(BuildContext context, double width) {
    final columns = context.gridColumns(
      width: width,
      minTileWidth: context.isMobile ? 156 : 180,
      minColumns: 2,
      maxColumns: context.isDesktop ? 6 : 4,
    );

    final aspectRatio = context.responsiveValue(
      mobile: 1.05,
      tablet: 0.92,
      desktop: 0.84,
      wide: 0.8,
    );

    return _TablesGridConfig(
      columns: columns,
      aspectRatio: aspectRatio,
      spacing: 6,
    );
  }
}

class _TablesGridConfig {
  const _TablesGridConfig({
    required this.columns,
    required this.aspectRatio,
    required this.spacing,
  });

  final int columns;
  final double aspectRatio;
  final double spacing;
}

class _FloorPlanHeader extends StatelessWidget {
  const _FloorPlanHeader({
    required this.counts,
    required this.statusColor,
    required this.statusLabel,
  });

  final Map<TableStatus, int> counts;
  final Color Function(TableStatus) statusColor;
  final String Function(TableStatus) statusLabel;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 400;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, compact ? 20 : 16, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: AppColors.heroGradient,
        ),
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FLOOR PLAN — LIVE',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: compact ? 10 : 0,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final status in TableStatus.values) ...[
                          _CountChip(
                            count: counts[status] ?? 0,
                            label: statusLabel(status),
                            color: statusColor(status),
                          ),
                          if (!compact && status != TableStatus.values.last)
                            Container(
                              width: 1,
                              height: 14,
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (!compact)
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Icon(
                    Icons.grid_view_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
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
              color: Colors.white.withValues(alpha: 0.55),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusLegend extends StatelessWidget {
  const _StatusLegend({
    required this.statusColor,
    required this.statusLabel,
  });

  final Color Function(TableStatus) statusColor;
  final String Function(TableStatus) statusLabel;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: TableStatus.values.map((status) {
        final color = statusColor(status);
        return Row(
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
              statusLabel(status),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}
