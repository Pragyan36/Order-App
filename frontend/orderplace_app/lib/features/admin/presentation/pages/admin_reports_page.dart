import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/ui_components.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  final _repository = getIt<RestaurantRepository>();
  AdminReports? _reports;
  String? _error;
  bool _loading = true;
  int _selectedPeriod = 0;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  ReportPeriodSummary get _currentPeriod {
    final reports = _reports;
    if (reports == null) {
      return const ReportPeriodSummary(
        orders: 0,
        revenue: 0,
        averageOrderValue: 0,
      );
    }
    switch (_selectedPeriod) {
      case 1:
        return reports.week;
      case 2:
        return reports.month;
      default:
        return reports.today;
    }
  }

  String get _periodSubtitle {
    switch (_selectedPeriod) {
      case 1:
        return 'Rolling last 7 days';
      case 2:
        return 'Rolling last 30 days';
      default:
        return 'Today only';
    }
  }

  Future<void> _loadReports() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final reports = await _repository.getReports();
      if (mounted) {
        setState(() {
          _reports = reports;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load reports');
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final bottomPad = context.bottomNavPadding;
    final horizontal = context.pagePadding.left;

    if (_loading) {
      return ListView(
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, bottomPad),
        children: const [
          _ReportsHeaderSkeleton(),
          SizedBox(height: 16),
          SkeletonLoader(height: 188, width: double.infinity, borderRadius: 28),
          SizedBox(height: 24),
          SkeletonLoader(height: 12, width: 140),
          SizedBox(height: 12),
          SkeletonLoader(height: 220, width: double.infinity, borderRadius: 20),
        ],
      );
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.assessment_outlined,
        title: _error!,
        action: ElevatedButton(
          onPressed: _loadReports,
          child: const Text('Retry'),
        ),
      );
    }

    final reports = _reports!;
    final current = _currentPeriod;

    return RefreshIndicator(
      onRefresh: _loadReports,
      color: AppColors.secondary,
      child: ListView(
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, bottomPad),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _ReportsHeader(
            onBack: () => context.pop(),
            onRefresh: _loadReports,
          ),
          const SizedBox(height: 16),
          _ReportsHeroCard(
            selectedPeriod: _selectedPeriod,
            periodSubtitle: _periodSubtitle,
            current: current,
            onPeriodChanged: (index) => setState(() => _selectedPeriod = index),
          ),
          const SizedBox(height: 24),
          const SectionLabel('Performance overview'),
          const SizedBox(height: 12),
          _PerformanceGrid(
            current: current,
            periodLabel: _selectedPeriod == 1
                ? '7 days'
                : _selectedPeriod == 2
                    ? '30 days'
                    : 'Today',
          ),
          const SizedBox(height: 24),
          const SectionLabel('Last 7 days'),
          const SizedBox(height: 12),
          _DailySalesCard(points: reports.dailySales),
          const SizedBox(height: 24),
          const SectionLabel('Orders by status'),
          const SizedBox(height: 12),
          _StatusBreakdownCard(ordersByStatus: reports.ordersByStatus),
          const SizedBox(height: 24),
          const SectionLabel('Top items (30 days)'),
          const SizedBox(height: 12),
          _TopItemsCard(items: reports.topItems),
        ],
      ),
    );
  }
}

class _ReportsHeader extends StatelessWidget {
  const _ReportsHeader({
    required this.onBack,
    required this.onRefresh,
  });

  final VoidCallback onBack;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(12),
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Icon(Icons.arrow_back_rounded, color: AppColors.primary),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Reports',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
          ),
        ),
        Material(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onRefresh,
            borderRadius: BorderRadius.circular(12),
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Icon(Icons.sync_rounded, color: Colors.white, size: 20),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReportsHeaderSkeleton extends StatelessWidget {
  const _ReportsHeaderSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SkeletonLoader(height: 40, width: 40, borderRadius: 12),
        SizedBox(width: 12),
        Expanded(child: SkeletonLoader(height: 24, width: 120)),
        SkeletonLoader(height: 40, width: 40, borderRadius: 12),
      ],
    );
  }
}

class _ReportsHeroCard extends StatelessWidget {
  const _ReportsHeroCard({
    required this.selectedPeriod,
    required this.periodSubtitle,
    required this.current,
    required this.onPeriodChanged,
  });

  final int selectedPeriod;
  final String periodSubtitle;
  final ReportPeriodSummary current;
  final ValueChanged<int> onPeriodChanged;

  @override
  Widget build(BuildContext context) {
    final dateLabel =
        DateFormat('EEEE, MMM d').format(DateTime.now()).toUpperCase();

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.cardLg),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.heroGradient,
          ),
          boxShadow: AppShadows.soft,
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              right: -36,
              top: -48,
              child: _HeroGlowCircle(
                size: 170,
                color: const Color(0xFFFDE68A).withValues(alpha: 0.22),
              ),
            ),
            Positioned(
              right: 24,
              bottom: -52,
              child: _HeroGlowCircle(
                size: 130,
                color: const Color(0xFFD9F99D).withValues(alpha: 0.18),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 18, 18),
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
                              dateLabel,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Sales reports',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              periodSubtitle,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 14,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                        ),
                        child: const Icon(
                          Icons.assessment_rounded,
                          color: Color(0xFFFDE68A),
                          size: 26,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _PeriodChip(
                        label: 'Today',
                        selected: selectedPeriod == 0,
                        onTap: () => onPeriodChanged(0),
                      ),
                      _PeriodChip(
                        label: '7 days',
                        selected: selectedPeriod == 1,
                        onTap: () => onPeriodChanged(1),
                      ),
                      _PeriodChip(
                        label: '30 days',
                        selected: selectedPeriod == 2,
                        onTap: () => onPeriodChanged(2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                  const SizedBox(height: 14),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _HeroStat(
                            value: '${current.orders}',
                            label: 'Orders',
                          ),
                        ),
                        _HeroDivider(),
                        Expanded(
                          child: _HeroStat(
                            value: formatCurrency(current.revenue),
                            label: 'Revenue',
                            valueColor: const Color(0xFFFDE68A),
                          ),
                        ),
                        _HeroDivider(),
                        Expanded(
                          child: _HeroStat(
                            value: formatCurrency(current.averageOrderValue),
                            label: 'Avg order',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? Colors.white.withValues(alpha: 0.22)
          : Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(
              color: selected
                  ? Colors.white.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.12),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: selected ? 1 : 0.82),
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroGlowCircle extends StatelessWidget {
  const _HeroGlowCircle({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color,
            color.withValues(alpha: 0.08),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.value,
    required this.label,
    this.valueColor,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: Colors.white.withValues(alpha: 0.25),
    );
  }
}

class _PerformanceGrid extends StatelessWidget {
  const _PerformanceGrid({
    required this.current,
    required this.periodLabel,
  });

  final ReportPeriodSummary current;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const gap = 12.0;
        final tileWidth = (width - gap) / 2;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(
              width: tileWidth,
              child: StatCard(
                icon: Icons.receipt_long_outlined,
                iconColor: AppColors.glanceOrdersIcon,
                iconBg: AppColors.glanceOrdersIconBg,
                value: '${current.orders}',
                title: 'Total orders',
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: StatCard(
                icon: Icons.currency_rupee_rounded,
                iconColor: AppColors.glanceRevenueIcon,
                iconBg: AppColors.glanceRevenueIconBg,
                value: formatCurrency(current.revenue),
                title: 'Total revenue',
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: StatCard(
                icon: Icons.trending_up_rounded,
                iconColor: AppColors.glanceTablesIcon,
                iconBg: AppColors.glanceTablesIconBg,
                value: formatCurrency(current.averageOrderValue),
                title: 'Average order',
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: StatCard(
                icon: Icons.date_range_rounded,
                iconColor: AppColors.glancePendingIcon,
                iconBg: AppColors.glancePendingIconBg,
                value: periodLabel,
                title: 'Time range',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DailySalesCard extends StatelessWidget {
  const _DailySalesCard({required this.points});

  final List<DailySalesPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxRevenue = points.fold<double>(
      0,
      (max, point) => point.revenue > max ? point.revenue : max,
    );

    return AppCard(
      variant: AppCardVariant.light,
      borderRadius: AppRadius.lg,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        children: points.map((point) {
          final date = DateTime.tryParse(point.date);
          final label = date != null
              ? DateFormat('EEE, MMM d').format(date)
              : point.date;
          final ratio = maxRevenue > 0 ? point.revenue / maxRevenue : 0.0;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '${point.orders} orders',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.cardLabel,
                          ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      formatCurrency(point.revenue),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 8,
                    backgroundColor: AppColors.border,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StatusBreakdownCard extends StatelessWidget {
  const _StatusBreakdownCard({required this.ordersByStatus});

  final Map<String, int> ordersByStatus;

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PLACED':
        return AppColors.warning;
      case 'ACCEPTED':
      case 'PREPARING':
        return AppColors.secondary;
      case 'READY':
      case 'SERVED':
        return AppColors.success;
      case 'CANCELLED':
        return AppColors.error;
      default:
        return AppColors.primary;
    }
  }

  String _statusLabel(String status) {
    return status
        .toLowerCase()
        .split('_')
        .map(
          (part) =>
              part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    if (ordersByStatus.isEmpty) {
      return const AppCard(
        variant: AppCardVariant.light,
        borderRadius: AppRadius.lg,
        child: Text('No order status data yet.'),
      );
    }

    final total = ordersByStatus.values.fold<int>(0, (sum, count) => sum + count);
    final entries = ordersByStatus.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return AppCard(
      variant: AppCardVariant.light,
      borderRadius: AppRadius.lg,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        children: entries.map((entry) {
          final ratio = total > 0 ? entry.value / total : 0.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _statusColor(entry.key),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _statusLabel(entry.key),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '${entry.value}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '${(ratio * 100).round()}%',
                        textAlign: TextAlign.right,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.cardLabel,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor: AppColors.border,
                    color: _statusColor(entry.key),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TopItemsCard extends StatelessWidget {
  const _TopItemsCard({required this.items});

  final List<TopSellingItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const AppCard(
        variant: AppCardVariant.light,
        borderRadius: AppRadius.lg,
        child: Text('No item sales recorded in the last 30 days yet.'),
      );
    }

    return AppCard(
      variant: AppCardVariant.light,
      borderRadius: AppRadius.lg,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final isLast = index == items.length - 1;

          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        '${item.quantity} sold',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.cardLabel,
                            ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatCurrency(item.revenue),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
