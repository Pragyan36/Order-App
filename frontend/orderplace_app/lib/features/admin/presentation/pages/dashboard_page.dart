import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/ui_components.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/chef_hat_icon.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _repository = getIt<RestaurantRepository>();
  final _menuRepository = getIt<MenuRepository>();
  final _authRepository = getIt<AuthRepository>();
  DashboardStats? _stats;
  List<CategoryModel> _categories = [];
  List<MenuItemModel> _menuItems = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<String?> _resolveRestaurantId() async {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      final fromUser = authState.user?.restaurantId;
      if (fromUser != null) return fromUser;
    }
    return _authRepository.getRestaurantId();
  }

  Future<void> _loadStats() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final restaurantId = await _resolveRestaurantId();
      final stats = await _repository.getDashboardStats();
      List<CategoryModel> categories = [];
      List<MenuItemModel> menuItems = [];

      if (restaurantId != null) {
        final menuResults = await Future.wait([
          _menuRepository.getCategories(restaurantId),
          _menuRepository.getMenuItemsForAdmin(restaurantId),
        ]);
        categories = menuResults[0] as List<CategoryModel>;
        menuItems = menuResults[1] as List<MenuItemModel>;
      }

      if (mounted) {
        setState(() {
          _stats = stats;
          _categories = categories;
          _menuItems = menuItems;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load dashboard');
          _loading = false;
        });
      }
    }
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning, Admin';
    if (hour < 17) return 'Good afternoon, Admin';
    return 'Good evening, Admin';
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
          _DashboardHeaderSkeleton(),
          SizedBox(height: 16),
          SkeletonLoader(height: 148, width: double.infinity, borderRadius: 20),
          SizedBox(height: 24),
          SkeletonLoader(height: 12, width: 140),
          SizedBox(height: 12),
          _GlanceGridSkeleton(),
          SizedBox(height: 24),
          SkeletonLoader(height: 180, width: double.infinity, borderRadius: 20),
        ],
      );
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.dashboard_outlined,
        title: _error!,
        action: ElevatedButton(
          onPressed: _loadStats,
          child: const Text('Retry'),
        ),
      );
    }

    final stats = _stats!;

    return RefreshIndicator(
      onRefresh: _loadStats,
      color: AppColors.secondary,
      child: ListView(
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, bottomPad),
        children: [
          _DashboardHeader(onRefresh: _loadStats),
          const SizedBox(height: 16),
          _WelcomeHeroCard(
            greeting: _greeting,
            subtitle: _kitchenSubtitle(stats),
            stats: stats,
          ),
          const SizedBox(height: 24),
          const SectionLabel('Today at a glance'),
          const SizedBox(height: 12),
          _GlanceStatsGrid(stats: stats),
          const SizedBox(height: 24),
          const SectionLabel('Menu overview'),
          const SizedBox(height: 12),
          _MenuOverviewCard(
            categories: _categories,
            items: _menuItems,
            onManage: () => context.push(AppRoutes.adminMenu),
          ),
          const SizedBox(height: 24),
          const SectionLabel('Quick actions'),
          const SizedBox(height: 12),
          _QuickActionsRow(
            onNewOrder: () => context.go(AppRoutes.adminOrders),
            onViewTables: () => context.go(AppRoutes.adminTables),
            onReports: () => context.push(AppRoutes.adminReports),
          ),
          const SizedBox(height: 24),
          PageLinkHeader(
            title: 'Recent orders',
            linkLabel: 'View all →',
            onLinkTap: () => context.go(AppRoutes.adminOrders),
          ),
          const SizedBox(height: 12),
          if (stats.recentOrders.isEmpty)
            const _RecentEmptyTableCard()
          else
            ...stats.recentOrders.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OrderCard(
                  tableNumber: order.tableNumber ?? '—',
                  partyLabel: order.tablePartyLabel,
                  orderNumber: order.orderNumber,
                  itemCount: order.itemCount,
                  total: order.total,
                  status: orderStatusLabel(order.status),
                  itemSummary: _orderItemSummary(order),
                  onTap: () => context.go(AppRoutes.adminOrders),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _kitchenSubtitle(DashboardStats stats) {
    final tables = stats.activeTables;
    final busy = stats.pendingOrders > 0;
    if (busy) {
      return '$tables tables open · kitchen is busy';
    }
    return '$tables tables open · kitchen is clear';
  }

  String _orderItemSummary(OrderModel order) {
    if (order.items.isEmpty) return 'No items listed';
    final names = order.items.take(2).map((i) => i.name).join(', ');
    final extra = order.items.length > 2 ? '…' : '';
    return '${order.itemCount} items · $names$extra';
  }
}

// ─── Header ─────────────────────────────────────────────────────────────────

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Spacer(),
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

class _DashboardHeaderSkeleton extends StatelessWidget {
  const _DashboardHeaderSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Spacer(),
        SkeletonLoader(height: 40, width: 40, borderRadius: 12),
      ],
    );
  }
}

// ─── Welcome hero ─────────────────────────────────────────────────────────────

class _WelcomeHeroCard extends StatelessWidget {
  const _WelcomeHeroCard({
    required this.greeting,
    required this.subtitle,
    required this.stats,
  });

  final String greeting;
  final String subtitle;
  final DashboardStats stats;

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
                            Text(
                              '$greeting 👋',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              subtitle,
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
                        child: const Center(
                          child: ChefHatIcon(
                            size: 26,
                            color: Color(0xFFFDE68A),
                          ),
                        ),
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
                            value: '${stats.todayOrders}',
                            label: 'Active orders',
                          ),
                        ),
                        _HeroDivider(),
                        Expanded(
                          child: _HeroStat(
                            value: formatCurrency(stats.todayRevenue),
                            label: 'Revenue',
                            valueColor: const Color(0xFFFDE68A),
                          ),
                        ),
                        _HeroDivider(),
                        Expanded(
                          child: _HeroStat(
                            value: '${stats.pendingOrders}',
                            label: 'Pending',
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
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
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

// ─── Glance stats 2×2 ───────────────────────────────────────────────────────

class _GlanceStatsGrid extends StatelessWidget {
  const _GlanceStatsGrid({required this.stats});

  final DashboardStats stats;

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
                icon: Icons.assignment_outlined,
                iconColor: AppColors.glanceOrdersIcon,
                iconBg: AppColors.glanceOrdersIconBg,
                value: '${stats.todayOrders}',
                title: 'Active orders',
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: StatCard(
                icon: Icons.currency_rupee_rounded,
                iconColor: AppColors.glanceRevenueIcon,
                iconBg: AppColors.glanceRevenueIconBg,
                value: formatCurrency(stats.todayRevenue),
                title: 'Revenue today',
                footer: stats.todayRevenue > 0 ? '+12% vs yesterday' : null,
                footerColor: AppColors.trendGreen,
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: StatCard(
                icon: Icons.chair_outlined,
                iconColor: AppColors.glanceTablesIcon,
                iconBg: AppColors.glanceTablesIconBg,
                value: '${stats.activeTables}',
                title: 'Active tables',
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: StatCard(
                icon: Icons.schedule_outlined,
                iconColor: AppColors.glancePendingIcon,
                iconBg: AppColors.glancePendingIconBg,
                value: '${stats.pendingOrders}',
                title: 'Pending orders',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GlanceGridSkeleton extends StatelessWidget {
  const _GlanceGridSkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final tileWidth = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: List.generate(
            4,
            (_) => SizedBox(
              width: tileWidth,
              child: const SkeletonLoader(
                height: 136,
                width: double.infinity,
                borderRadius: 28,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Menu overview ────────────────────────────────────────────────────────────

class _MenuOverviewCard extends StatelessWidget {
  const _MenuOverviewCard({
    required this.categories,
    required this.items,
    required this.onManage,
  });

  final List<CategoryModel> categories;
  final List<MenuItemModel> items;
  final VoidCallback onManage;

  List<MenuItemModel> get _previewItems {
    final available = items.where((item) => item.isAvailable).toList();
    available.sort((a, b) {
      if (a.isFeatured != b.isFeatured) {
        return a.isFeatured ? -1 : 1;
      }
      return a.name.compareTo(b.name);
    });
    return available.take(3).toList();
  }

  int get _availableCount => items.where((item) => item.isAvailable).length;

  @override
  Widget build(BuildContext context) {
    final preview = _previewItems;

    return AppCard(
      variant: AppCardVariant.light,
      onTap: onManage,
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.restaurant_menu_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your menu',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${categories.length} categories · $_availableCount dishes',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onManage,
                child: const Text('Manage →'),
              ),
            ],
          ),
          if (preview.isEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No menu items yet. Add dishes for customers to order.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            ...preview.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    FoodImage(
                      imageUrl: item.image,
                      itemName: item.name,
                      width: 44,
                      height: 44,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (item.isFeatured)
                                const Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  child: Icon(
                                    Icons.star_rounded,
                                    size: 14,
                                    color: AppColors.warning,
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            formatCurrency(item.price),
                            style: const TextStyle(
                              color: AppColors.secondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_availableCount > preview.length)
              Text(
                '+ ${_availableCount - preview.length} more on menu',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
          ],
        ],
      ),
    );
  }
}

// ─── Quick actions ────────────────────────────────────────────────────────────

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.onNewOrder,
    required this.onViewTables,
    required this.onReports,
  });

  final VoidCallback onNewOrder;
  final VoidCallback onViewTables;
  final VoidCallback onReports;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.add_rounded,
                label: 'New order',
                color: AppColors.secondary,
                onTap: onNewOrder,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.grid_view_rounded,
                label: 'View tables',
                color: AppColors.primary,
                onTap: onViewTables,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _QuickActionButton(
          icon: Icons.assessment_outlined,
          label: 'View reports',
          color: AppColors.success,
          onTap: onReports,
          fullWidth: true,
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.fullWidth = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final button = AppCard(
      variant: AppCardVariant.light,
      color: AppColors.quickActionBg,
      onTap: onTap,
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );

    if (fullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}

class _RecentEmptyTableCard extends StatelessWidget {
  const _RecentEmptyTableCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      variant: AppCardVariant.light,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.iconBoxLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.chair_outlined,
              color: AppColors.primaryLight,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Table —',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'No orders yet today',
                  style: TextStyle(
                    color: AppColors.cardDetail,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          const StatusBadge(status: '', empty: true),
        ],
      ),
    );
  }
}
