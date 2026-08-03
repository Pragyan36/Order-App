import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/cubits/app_cubits.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/restaurant_bootstrap.dart';
import '../../../../core/utils/table_status_utils.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../customer/presentation/widgets/table_floor_overview.dart';
import '../../../customer/presentation/widgets/table_order_sheet.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  final _menuRepository = getIt<MenuRepository>();
  final _tableRepository = getIt<TableRepository>();
  final _searchController = TextEditingController();

  List<CategoryModel> _categories = [];
  List<MenuItemModel> _menuItems = [];
  String? _selectedCategoryId;
  String _searchQuery = '';
  bool _loading = true;
  bool _tableLoading = false;
  bool _tablesOverviewLoading = false;
  String? _error;
  TableModel? _activeTable;
  RestaurantTableOverview? _tablesOverview;
  Timer? _liveRefreshTimer;

  @override
  void initState() {
    super.initState();
    _loadData();
    _refreshTableStatus();
    _loadTablesOverview();
    _liveRefreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      _loadTablesOverview();
      if (context.read<SessionCubit>().state.table != null) {
        _refreshTableStatus();
      }
    });
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text);
      _loadMenuItems();
    });
  }

  @override
  void dispose() {
    _liveRefreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final session = context.read<SessionCubit>();
    var restaurant = session.state.restaurant;
    if (restaurant == null) {
      final authState = context.read<AuthBloc>().state;
      final restaurantId = authState is AuthAuthenticated
          ? authState.user?.restaurantId
          : null;
      restaurant = await ensureDefaultRestaurant(
        session,
        restaurantId: restaurantId,
      );
      if (restaurant == null) {
        if (mounted) {
          setState(() {
            _error = 'Restaurant unavailable';
            _loading = false;
          });
        }
        return;
      }
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _menuRepository.getCategories(restaurant.id),
        _menuRepository.getMenuItems(restaurant.id),
      ]);
      if (mounted) {
        setState(() {
          _categories = results[0] as List<CategoryModel>;
          _menuItems = results[1] as List<MenuItemModel>;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load menu');
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadMenuItems() async {
    final restaurant = context.read<SessionCubit>().state.restaurant;
    if (restaurant == null) return;

    try {
      final items = await _menuRepository.getMenuItems(
        restaurant.id,
        categoryId: _selectedCategoryId,
        search: _searchQuery.isEmpty ? null : _searchQuery,
      );
      if (mounted) setState(() => _menuItems = items);
    } catch (_) {}
  }

  Future<void> _loadTablesOverview() async {
    final session = context.read<SessionCubit>();
    var restaurant = session.state.restaurant;
    restaurant ??= await ensureDefaultRestaurant(session);
    if (restaurant == null) return;

    setState(() => _tablesOverviewLoading = true);
    try {
      final overview =
          await _tableRepository.getPublicTableOverview(restaurant.id);
      if (mounted) {
        setState(() {
          _tablesOverview = overview;
          _tablesOverviewLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _tablesOverviewLoading = false);
    }
  }

  Future<void> _refreshTableStatus() async {
    final session = context.read<SessionCubit>();
    final sessionTable = session.state.table;
    final sessionParty = session.state.tableParty;
    if (sessionTable == null) {
      if (mounted) setState(() => _activeTable = null);
      return;
    }

    setState(() => _tableLoading = true);
    try {
      final table = await _tableRepository.getTableByQr(sessionTable.qrCode);
      if (!mounted) return;
      TablePartyModel? party = sessionParty;
      if (party != null) {
        party = table.parties.where((p) => p.id == party!.id).firstOrNull ??
            party;
      }
      session.setTable(
        table,
        party: party,
        currentUserId: context.read<AuthBloc>().state.currentUserId,
      );
      setState(() {
        _activeTable = table;
        _tableLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _activeTable = sessionTable;
          _tableLoading = false;
        });
      }
    }
  }

  Future<void> _reloadAll() async {
    await Future.wait([
      _loadData(),
      _refreshTableStatus(),
      _loadTablesOverview(),
    ]);
  }

  void _selectCategory(String? categoryId) {
    setState(() => _selectedCategoryId = categoryId);
    _loadMenuItems();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final cart = context.watch<CartCubit>();
    final cartCount = cart.itemCount;
    final cartTotal = cart.subtotal;
    final horizontal = context.pagePadding.left;
    final bottomPad = cartCount > 0
        ? context.bottomNavPadding + 56
        : context.bottomNavPadding;
    final gridMetrics = _menuGridMetrics(context, horizontal);
    final contentWidth = context.screenWidth > context.contentMaxWidth
        ? context.contentMaxWidth
        : context.screenWidth;

    return Scaffold(
      appBar: AppBar(
        title: Text(session.restaurant?.name ?? 'Home'),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: contentWidth),
                child: RefreshIndicator(
                  onRefresh: _reloadAll,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    AppSpacing.sm,
                    horizontal,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _TableStatusCard(
                      table: _activeTable ?? session.table,
                      tableParty: session.tableParty,
                      loading: _tableLoading,
                      canAddMore: session.hasOpenOrder,
                      onScan: () => context.go(AppRoutes.qrScan),
                      onChangeTable: () => context.go(AppRoutes.qrScan),
                      onTap: () async {
                        final table = _activeTable ?? session.table;
                        if (table != null) {
                          await CustomerTableOrderSheet.show(
                            context,
                            table: table,
                          );
                          if (mounted) await _refreshTableStatus();
                        }
                      },
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    0,
                    horizontal,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: TableFloorOverview(
                      overview: _tablesOverview,
                      loading: _tablesOverviewLoading,
                      selectedTableId: (_activeTable ?? session.table)?.id,
                      onTableTap: (table) async {
                        await CustomerTableOrderSheet.show(
                          context,
                          summary: table,
                        );
                        if (mounted) await _refreshTableStatus();
                      },
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    0,
                    horizontal,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search dishes...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () => _searchController.clear(),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
                if (!_loading && _categories.isNotEmpty)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: horizontal),
                        children: [
                          _CategoryChip(
                            label: 'All',
                            selected: _selectedCategoryId == null,
                            onTap: () => _selectCategory(null),
                          ),
                          ..._categories.map(
                            (c) => _CategoryChip(
                              label: c.name,
                              selected: _selectedCategoryId == c.id,
                              onTap: () => _selectCategory(c.id),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    AppSpacing.sm,
                    horizontal,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'Menu',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ),
                ..._buildMenuSlivers(
                  bottomPad: bottomPad,
                  gridMetrics: gridMetrics,
                  horizontal: horizontal,
                ),
              ],
            ),
          ),
            ),
          ),
          ),
          if (cartCount > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: context.bottomNavPadding - AppSpacing.sm,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: context.contentMaxWidth,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: _StickyCartBar(
                      itemCount: cartCount,
                      total: cartTotal,
                      onTap: () => context.go(AppRoutes.cart),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  _MenuGridMetrics _menuGridMetrics(BuildContext context, double horizontal) {
    final contentWidth = context.screenWidth > context.contentMaxWidth
        ? context.contentMaxWidth
        : context.screenWidth;
    final gridWidth = contentWidth - horizontal * 2;
    const spacing = AppSpacing.md;
    final minTileWidth = context.responsiveValue(
      mobile: 148.0,
      tablet: 168.0,
      desktop: 184.0,
      wide: 196.0,
    );
    final maxColumns = context.responsiveValue(
      mobile: 2,
      tablet: 3,
      desktop: 4,
      wide: 5,
    );
    final columns = context.gridColumns(
      minTileWidth: minTileWidth,
      maxColumns: maxColumns,
      width: gridWidth,
    );
    final tileWidth = (gridWidth - spacing * (columns - 1)) / columns;
    const detailsHeight = 56.0;
    final imageHeight = context.responsiveValue(
      mobile: 92.0,
      tablet: 104.0,
      desktop: 116.0,
      wide: 124.0,
    );
    final tileHeight = imageHeight + detailsHeight;
    return _MenuGridMetrics(
      columns: columns,
      aspectRatio: tileWidth / tileHeight,
    );
  }

  List<Widget> _buildMenuSlivers({
    required double bottomPad,
    required _MenuGridMetrics gridMetrics,
    required double horizontal,
  }) {
    final gridPadding =
        EdgeInsets.fromLTRB(horizontal, 0, horizontal, bottomPad);
    final gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: gridMetrics.columns,
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: gridMetrics.aspectRatio,
    );

    if (_loading) {
      return [
        SliverPadding(
          padding: gridPadding,
          sliver: SliverGrid(
            gridDelegate: gridDelegate,
            delegate: SliverChildBuilderDelegate(
              (_, __) => AppCard(
                padding: EdgeInsets.zero,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const detailsHeight = 56.0;
                    final maxHeight = constraints.hasBoundedHeight
                        ? constraints.maxHeight
                        : 148.0;
                    final imageHeight =
                        (maxHeight - detailsHeight).clamp(48.0, maxHeight);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: imageHeight,
                          child: const SkeletonLoader(
                            height: double.infinity,
                            width: double.infinity,
                            borderRadius: 0,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.all(AppSpacing.sm),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonLoader(height: 14, width: 100),
                              SizedBox(height: 6),
                              SkeletonLoader(height: 12, width: 60),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              childCount: 6,
            ),
          ),
        ),
      ];
    }

    if (_error != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: gridPadding,
            child: EmptyState(
              icon: Icons.restaurant_menu,
              title: _error!,
              action: ElevatedButton(
                onPressed: _loadData,
                child: const Text('Retry'),
              ),
            ),
          ),
        ),
      ];
    }

    if (_menuItems.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: gridPadding,
            child: const EmptyState(
              icon: Icons.search_off,
              title: 'No items found',
              subtitle: 'Try a different category or search term',
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: gridPadding,
        sliver: SliverGrid(
          gridDelegate: gridDelegate,
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final item = _menuItems[index];
              return _MenuItemCard(
                item: item,
                onTap: () => context.push('/product/${item.id}'),
              );
            },
            childCount: _menuItems.length,
          ),
        ),
      ),
    ];
  }
}

class _MenuGridMetrics {
  const _MenuGridMetrics({
    required this.columns,
    required this.aspectRatio,
  });

  final int columns;
  final double aspectRatio;
}

class _TableStatusCard extends StatelessWidget {
  const _TableStatusCard({
    required this.table,
    this.tableParty,
    required this.loading,
    required this.canAddMore,
    required this.onScan,
    required this.onChangeTable,
    this.onTap,
  });

  final TableModel? table;
  final TablePartyModel? tableParty;
  final bool loading;
  final bool canAddMore;
  final VoidCallback onScan;
  final VoidCallback onChangeTable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (table == null) {
      return AppCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Icon(
                Icons.table_restaurant_outlined,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No table selected',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    'Scan the QR on your table to order',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: onScan,
              child: const Text('Scan'),
            ),
          ],
        ),
      );
    }

    final order = tableParty?.currentOrder ?? table!.effectiveOrder;
    final statusColor = tableStatusColor(table!.status);
    final splitLabel = tableParty != null
        ? tableParty!.label
        : table!.splitBadgeLabel;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  Icons.table_bar_rounded,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      table!.displayTitle(party: tableParty),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (splitLabel != null) ...[
                      const SizedBox(height: 6),
                      TableSplitBadge(label: splitLabel, compact: true),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tableStatusLabel(table!.status),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        if (loading) ...[
                          const SizedBox(width: 8),
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onChangeTable,
                child: const Text('Change'),
              ),
            ],
          ),
          if (order != null) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Order ${orderStatusLabel(order.status)} · ${order.itemCount} items',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Text(
                  formatCurrency(order.total),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                ),
              ],
            ),
          ],
          if (canAddMore) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.restaurant_menu,
                    size: 18,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Add more food from the menu below — same table order',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primary.withValues(alpha: 0.12),
        checkmarkColor: AppColors.primary,
        labelStyle: TextStyle(
          color: selected ? AppColors.primary : AppColors.textSecondary,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  const _MenuItemCard({required this.item, required this.onTap});

  final MenuItemModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const detailsHeight = 56.0;
          final maxHeight = constraints.hasBoundedHeight
              ? constraints.maxHeight
              : 148.0;
          final imageHeight =
              (maxHeight - detailsHeight).clamp(48.0, maxHeight);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: imageHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FoodImage(
                      imageUrl: item.image,
                      itemName: item.name,
                      width: constraints.maxWidth,
                      height: imageHeight,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.lg),
                      ),
                    ),
                    if (item.isVegetarian)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                            border:
                                Border.all(color: AppColors.success, width: 2),
                          ),
                          child: const Icon(
                            Icons.eco,
                            size: 12,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    if (item.isFeatured)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: const Text(
                            'Popular',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontSize: context.isMobile ? 12 : 13,
                            height: 1.2,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatCurrency(item.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w700,
                            fontSize: context.isMobile ? 13 : 14,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StickyCartBar extends StatelessWidget {
  const _StickyCartBar({
    required this.itemCount,
    required this.total,
    required this.onTap,
  });

  final int itemCount;
  final double total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.card,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Material(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      '$itemCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Expanded(
                    child: Text(
                      'View Cart',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Text(
                    formatCurrency(total),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
