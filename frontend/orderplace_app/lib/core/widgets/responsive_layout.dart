import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'app_bottom_nav.dart';

/// Responsive helpers driven by [MediaQuery] and [LayoutBuilder].
class Responsive {
  Responsive._();

  static const double mobile = 600;
  static const double tablet = 900;
  static const double desktop = 1200;
  static const double maxContentWidth = 1280;

  /// Column count from available width (uses MediaQuery-driven layout width).
  static int columnsForWidth(
    double width, {
    double minTileWidth = 160,
    double spacing = AppSpacing.md,
    int minColumns = 1,
    int maxColumns = 8,
  }) {
    if (width.isInfinite || width <= 0) return minColumns;
    final columns = ((width + spacing) / (minTileWidth + spacing)).floor();
    return columns.clamp(minColumns, maxColumns);
  }

  static double railWidth(double screenWidth) {
    if (screenWidth < tablet) return 0;
    return screenWidth >= desktop ? 200 : 72;
  }
}

enum ScreenSize { mobile, tablet, desktop, wide }

extension ResponsiveContext on BuildContext {
  MediaQueryData get mediaQuery => MediaQuery.of(this);

  double get screenWidth => mediaQuery.size.width;

  double get screenHeight => mediaQuery.size.height;

  EdgeInsets get viewPadding => mediaQuery.padding;

  ScreenSize get screenSize {
    final width = screenWidth;
    if (width < Responsive.mobile) return ScreenSize.mobile;
    if (width < Responsive.tablet) return ScreenSize.tablet;
    if (width < Responsive.desktop) return ScreenSize.desktop;
    return ScreenSize.wide;
  }

  bool get isMobile => screenWidth < Responsive.mobile;

  bool get isTablet =>
      screenWidth >= Responsive.mobile && screenWidth < Responsive.tablet;

  bool get isDesktop => screenWidth >= Responsive.tablet;

  bool get useNavigationRail => screenWidth >= Responsive.desktop;

  double get contentMaxWidth => Responsive.maxContentWidth;

  /// Width available for page content after rail + max-width cap.
  double get usableContentWidth {
    final rail = Responsive.railWidth(screenWidth);
    final width = screenWidth - rail;
    return width > contentMaxWidth ? contentMaxWidth : width;
  }

  EdgeInsets get pagePadding {
    final horizontal = mediaQuery.size.width < Responsive.mobile
        ? AppSpacing.md
        : mediaQuery.size.width < Responsive.tablet
            ? AppSpacing.lg
            : AppSpacing.xl;
    return EdgeInsets.symmetric(
      horizontal: horizontal,
      vertical: AppSpacing.md,
    );
  }

  EdgeInsets listPadding({double top = AppSpacing.sm}) {
    final horizontal = pagePadding.horizontal / 2;
    return EdgeInsets.fromLTRB(
      horizontal,
      top,
      horizontal,
      bottomNavPadding,
    );
  }

  double get bottomNavPadding =>
      useNavigationRail ? AppSpacing.lg : kBottomNavPadding;

  int gridColumns({
    double minTileWidth = 160,
    int minColumns = 1,
    int maxColumns = 8,
    double? width,
  }) {
    return Responsive.columnsForWidth(
      width ?? usableContentWidth,
      minTileWidth: minTileWidth,
      minColumns: minColumns,
      maxColumns: maxColumns,
    );
  }

  T responsiveValue<T>({
    required T mobile,
    T? tablet,
    T? desktop,
    T? wide,
  }) {
    switch (screenSize) {
      case ScreenSize.mobile:
        return mobile;
      case ScreenSize.tablet:
        return tablet ?? mobile;
      case ScreenSize.desktop:
        return desktop ?? tablet ?? mobile;
      case ScreenSize.wide:
        return wide ?? desktop ?? tablet ?? mobile;
    }
  }

  SliverGridDelegate responsiveGridDelegate({
    required double width,
    double minTileWidth = 160,
    double childAspectRatio = 1,
    double spacing = AppSpacing.md,
    int minColumns = 1,
    int maxColumns = 8,
  }) {
    final columns = Responsive.columnsForWidth(
      width,
      minTileWidth: minTileWidth,
      spacing: spacing,
      minColumns: minColumns,
      maxColumns: maxColumns,
    );

    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      mainAxisSpacing: spacing,
      crossAxisSpacing: spacing,
      childAspectRatio: childAspectRatio,
    );
  }

  SliverGridDelegate fluidGridDelegate({
    double maxTileWidth = 160,
    double childAspectRatio = 1,
    double spacing = AppSpacing.md,
  }) {
    return SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: maxTileWidth,
      mainAxisSpacing: spacing,
      crossAxisSpacing: spacing,
      childAspectRatio: childAspectRatio,
    );
  }
}

/// Rebuilds when [MediaQuery] size changes.
class MediaQueryBuilder extends StatelessWidget {
  const MediaQueryBuilder({
    super.key,
    required this.builder,
  });

  final Widget Function(BuildContext context, Size size, ScreenSize screenSize)
      builder;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return builder(context, size, context.screenSize);
  }
}

/// Centers page content and limits width on large screens.
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mq = MediaQuery.of(context);
        final maxW = mq.size.width >= Responsive.tablet
            ? Responsive.maxContentWidth
            : constraints.maxWidth;

        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: maxW.clamp(0, constraints.maxWidth),
            height: constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : null,
            child: child,
          ),
        );
      },
    );
  }
}

/// Adaptive shell: bottom nav on mobile, side rail on tablet/desktop.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.child,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
    this.centerAction,
    this.railTitle = 'OrderPlace',
  });

  final Widget child;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<AppBottomNavItem> items;
  final AppBottomNavCenterAction? centerAction;
  final String railTitle;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width >= Responsive.desktop) {
      return _buildRailLayout(context);
    }
    return _buildBottomNavLayout(context);
  }

  Widget _buildBottomNavLayout(BuildContext context) {
    return Scaffold(
      body: ResponsiveBody(child: child),
      bottomNavigationBar: AppBottomNavBar(
        selectedIndex: selectedIndex,
        onSelected: onSelected,
        items: items,
        centerAction: centerAction,
      ),
    );
  }

  Widget _buildRailLayout(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final extended = screenWidth >= Responsive.desktop;

    return Scaffold(
      floatingActionButton: centerAction == null
          ? null
          : FloatingActionButton.extended(
              onPressed: centerAction!.onTap,
              backgroundColor: AppColors.primary,
              icon: Icon(centerAction!.icon),
              label: Text(centerAction!.label),
            ),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: selectedIndex,
            onDestinationSelected: onSelected,
            extended: extended,
            minWidth: 72,
            minExtendedWidth: 200,
            labelType: extended
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            backgroundColor: AppColors.surface,
            indicatorColor: AppColors.primary.withValues(alpha: 0.1),
            selectedIconTheme: const IconThemeData(color: AppColors.primary),
            unselectedIconTheme: const IconThemeData(color: AppColors.textMuted),
            selectedLabelTextStyle: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            unselectedLabelTextStyle: const TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
            leading: extended
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: AppColors.accentGradient,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.restaurant_menu_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            railTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              letterSpacing: -0.3,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 8),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: AppColors.accentGradient,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.restaurant_menu_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
            destinations: items
                .map(
                  (item) => NavigationRailDestination(
                    icon: _RailIcon(item: item, selected: false),
                    selectedIcon: _RailIcon(item: item, selected: true),
                    label: Text(item.label),
                  ),
                )
                .toList(),
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: ResponsiveBody(child: child)),
        ],
      ),
    );
  }
}

class _RailIcon extends StatelessWidget {
  const _RailIcon({required this.item, required this.selected});

  final AppBottomNavItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(selected ? item.selectedIcon : item.icon);
    if (item.badge != null && item.badge! > 0) {
      return Badge(
        label: Text(
          item.badge! > 99 ? '99+' : '${item.badge}',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppColors.secondary,
        child: icon,
      );
    }
    return icon;
  }
}

/// Fluid grid — columns recalculate from [LayoutBuilder] width on resize.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.minTileWidth = 160,
    this.maxColumns = 8,
    this.minColumns = 1,
    this.childAspectRatio = 1,
    this.spacing = AppSpacing.md,
    this.padding,
    this.controller,
    this.physics,
    this.shrinkWrap = false,
    this.useFluidExtent = true,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double minTileWidth;
  final int maxColumns;
  final int minColumns;
  final double childAspectRatio;
  final double spacing;
  final EdgeInsetsGeometry? padding;
  final ScrollController? controller;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final bool useFluidExtent;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final gridDelegate = useFluidExtent
            ? SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: minTileWidth,
                mainAxisSpacing: spacing,
                crossAxisSpacing: spacing,
                childAspectRatio: childAspectRatio,
              )
            : context.responsiveGridDelegate(
                width: width,
                minTileWidth: minTileWidth,
                childAspectRatio: childAspectRatio,
                spacing: spacing,
                minColumns: minColumns,
                maxColumns: maxColumns,
              );

        return GridView.builder(
          shrinkWrap: shrinkWrap,
          controller: controller,
          physics: physics,
          padding: padding ?? context.listPadding(top: 0),
          gridDelegate: gridDelegate,
          itemCount: itemCount,
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}

/// Shrink-wrapped grid for dashboard-style stat blocks.
class ResponsiveCountGrid extends StatelessWidget {
  const ResponsiveCountGrid({
    super.key,
    required this.children,
    this.minTileWidth = 220,
    this.maxColumns = 4,
    this.childAspectRatio = 1.25,
    this.spacing = AppSpacing.md,
  });

  final List<Widget> children;
  final double minTileWidth;
  final int maxColumns;
  final double childAspectRatio;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = Responsive.columnsForWidth(
          constraints.maxWidth,
          minTileWidth: minTileWidth,
          spacing: spacing,
          minColumns: 1,
          maxColumns: maxColumns,
        );

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: columns,
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
          childAspectRatio: childAspectRatio,
          children: children,
        );
      },
    );
  }
}

/// List on narrow screens, fluid grid on wider screens.
class ResponsiveListGrid extends StatelessWidget {
  const ResponsiveListGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.listBreakpoint = Responsive.tablet,
    this.minTileWidth = 320,
    this.childAspectRatio = 0.85,
    this.spacing = AppSpacing.md,
    this.padding,
    this.physics,
    this.separatorHeight = AppSpacing.md,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double listBreakpoint;
  final double minTileWidth;
  final double childAspectRatio;
  final double spacing;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final double separatorHeight;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    if (width < listBreakpoint) {
      return ListView.separated(
        padding: padding ?? context.listPadding(),
        physics: physics ?? const AlwaysScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (_, __) => SizedBox(height: separatorHeight),
        itemBuilder: itemBuilder,
      );
    }

    return ResponsiveGrid(
      itemCount: itemCount,
      itemBuilder: itemBuilder,
      minTileWidth: minTileWidth,
      childAspectRatio: childAspectRatio,
      spacing: spacing,
      padding: padding,
      physics: physics,
    );
  }
}
