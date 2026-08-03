import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

enum AppCardVariant { dark, light, outlined }

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.margin,
    this.accentColor,
    this.variant = AppCardVariant.light,
    this.borderRadius,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;
  final Color? accentColor;
  final AppCardVariant variant;
  final double? borderRadius;
  final Color? color;

  Color get _background {
    switch (variant) {
      case AppCardVariant.dark:
        return AppColors.darkCard;
      case AppCardVariant.light:
        return AppColors.surface;
      case AppCardVariant.outlined:
        return AppColors.surface;
    }
  }

  double get _radius => borderRadius ?? AppRadius.card;

  BoxBorder? get _border {
    if (variant == AppCardVariant.outlined) {
      return Border.all(color: AppColors.border);
    }
    if (variant == AppCardVariant.light || variant == AppCardVariant.dark) {
      return Border.all(color: AppColors.border);
    }
    return null;
  }

  List<BoxShadow>? get _shadow {
    if (variant == AppCardVariant.dark) return null;
    return AppShadows.card;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = variant == AppCardVariant.dark;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? _background,
        borderRadius: BorderRadius.circular(_radius),
        border: _border,
        boxShadow: _shadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(_radius),
          splashColor: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : AppColors.primary.withValues(alpha: 0.06),
          highlightColor: isDark
              ? Colors.white.withValues(alpha: 0.03)
              : AppColors.primary.withValues(alpha: 0.03),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (accentColor != null)
                Container(
                  height: 3,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        accentColor!,
                        accentColor!.withValues(alpha: 0.5),
                      ],
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(_radius),
                    ),
                  ),
                ),
              Padding(
                padding: padding ?? const EdgeInsets.all(AppSpacing.md),
                child: isDark
                    ? Theme(
                        data: Theme.of(context).copyWith(
                          dividerColor: Colors.white.withValues(alpha: 0.1),
                        ),
                        child: DefaultTextStyle(
                          style: const TextStyle(color: Colors.white),
                          child: IconTheme(
                            data: IconThemeData(
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                            child: child,
                          ),
                        ),
                      )
                    : child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.iconColor,
    this.iconBg,
    this.footer,
    this.footerColor,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color? iconColor;
  final Color? iconBg;
  final String? footer;
  final Color? footerColor;

  @override
  Widget build(BuildContext context) {
    final fg = iconColor ?? AppColors.glanceOrdersIcon;
    final bg = iconBg ?? AppColors.glanceOrdersIconBg;

    return AppCard(
      variant: AppCardVariant.light,
      borderRadius: AppRadius.lg,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: fg, size: 22),
          ),
          const SizedBox(height: 18),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.cardLabel,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (footer != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.north_east_rounded,
                  size: 14,
                  color: footerColor ?? AppColors.trendGreen,
                ),
                const SizedBox(width: 4),
                Text(
                  footer!,
                  style: TextStyle(
                    color: footerColor ?? AppColors.trendGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, this.empty = false});

  final String status;
  final bool empty;

  String get _label {
    final s = status.toUpperCase();
    if (s.isEmpty) return status;
    return s[0] + s.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    if (empty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.emptyPillBg,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: const Text(
          'Empty',
          style: TextStyle(
            color: AppColors.emptyPillText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    final upper = status.toUpperCase();
    if (upper == 'COMPLETED' || upper == 'PAID' || upper == 'SERVED') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.completedPillBg,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Text(
          _label,
          style: const TextStyle(
            color: AppColors.completedPillText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    Color color;
    switch (upper) {
      case 'PLACED':
        color = AppColors.placed;
      case 'ACCEPTED':
        color = AppColors.accepted;
      case 'PREPARING':
        color = AppColors.preparing;
      case 'READY':
        color = AppColors.ready;
      default:
        color = AppColors.textMuted;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        _label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class TableSplitBadge extends StatelessWidget {
  const TableSplitBadge({
    super.key,
    required this.label,
    this.compact = false,
    this.light = false,
  });

  final String label;
  final bool compact;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final fg = light ? Colors.white : AppColors.secondary;
    final bg = light
        ? Colors.white.withValues(alpha: 0.18)
        : AppColors.secondary.withValues(alpha: 0.12);
    final border = light
        ? Colors.white.withValues(alpha: 0.28)
        : AppColors.secondary.withValues(alpha: 0.28);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.call_split_rounded,
            size: compact ? 12 : 14,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.tableNumber,
    required this.orderNumber,
    required this.itemCount,
    required this.total,
    required this.status,
    this.partyLabel,
    this.itemSummary,
    this.onTap,
  });

  final String tableNumber;
  final int orderNumber;
  final int itemCount;
  final double total;
  final String status;
  final String? partyLabel;
  final String? itemSummary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final summary = itemSummary ?? '$itemCount items';
    final statusLabel = status.toUpperCase();
    final displayStatus = statusLabel.isEmpty
        ? status
        : statusLabel[0] + statusLabel.substring(1).toLowerCase();

    return AppCard(
      variant: AppCardVariant.light,
      onTap: onTap,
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 15, height: 1.3),
                    children: [
                      TextSpan(
                        text: partyLabel != null && partyLabel!.isNotEmpty
                            ? 'Table $tableNumber · $partyLabel'
                            : 'Table $tableNumber',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(
                        text: ' #$orderNumber',
                        style: const TextStyle(
                          color: AppColors.cardMeta,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.cardDetail,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Rs ${total.toStringAsFixed(total.truncateToDouble() == total ? 0 : 2)}',
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          StatusBadge(status: displayStatus),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Icon(icon, size: 42, color: AppColors.cardMeta),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.textPrimary,
                  ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class SkeletonLoader extends StatefulWidget {
  const SkeletonLoader({
    super.key,
    this.height = 16,
    this.width,
    this.borderRadius = AppRadius.md,
    this.dark = false,
  });

  final double height;
  final double? width;
  final double borderRadius;
  final bool dark;

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.dark
        ? AppColors.darkCardAlt
        : AppColors.border.withValues(alpha: 0.5);
    final highlight = widget.dark
        ? AppColors.darkCardMuted.withValues(alpha: 0.35)
        : AppColors.borderLight;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(-1 + _controller.value * 2, 0),
              end: Alignment(1 + _controller.value * 2, 0),
              colors: [base, highlight, base],
            ),
          ),
        );
      },
    );
  }
}

class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.3),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 32),
          decoration: BoxDecoration(
            color: AppColors.darkCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.secondary,
                ),
              ),
              if (message != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  message!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class TableCard extends StatelessWidget {
  const TableCard({
    super.key,
    required this.number,
    required this.statusLabel,
    required this.statusColor,
    required this.capacity,
    this.orderTotal,
    this.orderItemCount,
    this.onTap,
    this.onNewOrder,
    this.onViewOrder,
  });

  final String number;
  final String statusLabel;
  final Color statusColor;
  final int capacity;
  final String? orderTotal;
  final int? orderItemCount;
  final VoidCallback? onTap;
  final VoidCallback? onNewOrder;
  final VoidCallback? onViewOrder;

  static Color statusSurfaceColor(String statusLabel) {
    switch (statusLabel.toLowerCase()) {
      case 'occupied':
        return const Color(0xFFF5E6DC);
      case 'reserved':
        return const Color(0xFFDCE8FA);
      case 'cleaning':
        return const Color(0xFFE8E8E8);
      default:
        return const Color(0xFFD8F3E7);
    }
  }

  String get _actionLabel {
    switch (statusLabel.toLowerCase()) {
      case 'occupied':
        return 'View order';
      case 'reserved':
        return 'Booking';
      case 'cleaning':
        return 'Mark ready';
      default:
        return 'New order';
    }
  }

  IconData get _actionIcon {
    switch (statusLabel.toLowerCase()) {
      case 'occupied':
        return Icons.receipt_long_outlined;
      case 'reserved':
        return Icons.event_available_outlined;
      case 'cleaning':
        return Icons.check_circle_outline_rounded;
      default:
        return Icons.add_rounded;
    }
  }

  String get _shortActionLabel {
    switch (statusLabel.toLowerCase()) {
      case 'occupied':
        return 'View';
      case 'reserved':
        return 'Book';
      case 'cleaning':
        return 'Ready';
      default:
        return 'Order';
    }
  }

  @override
  Widget build(BuildContext context) {
    final surface = statusSurfaceColor(statusLabel);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxHeight < 175 || constraints.maxWidth < 135;
        final chairSize = compact ? 40.0 : 52.0;
        final chairIcon = compact ? 22.0 : 28.0;
        final numberSize = compact ? 17.0 : 22.0;
        final detailSize = compact ? 10.0 : 12.0;
        final cardPadding = compact
            ? const EdgeInsets.fromLTRB(10, 6, 10, 6)
            : const EdgeInsets.fromLTRB(12, 8, 12, 8);
        final actionLabel = compact ? _shortActionLabel : _actionLabel;

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                children: [
                  Expanded(
                    flex: compact ? 3 : 4,
                    child: Container(
                      width: double.infinity,
                      color: surface,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: chairSize,
                            height: chairSize,
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(
                                compact ? 12 : 14,
                              ),
                            ),
                            child: Icon(
                              Icons.chair_outlined,
                              color: statusColor,
                              size: chairIcon,
                            ),
                          ),
                          Positioned(
                            top: compact ? 6 : 10,
                            right: compact ? 6 : 10,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 6 : 8,
                                vertical: compact ? 2 : 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.85),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                              ),
                              child: Text(
                                statusLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: compact ? 8 : 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: compact ? 5 : 6,
                    child: Container(
                      width: double.infinity,
                      padding: cardPadding,
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        border: Border(top: BorderSide(color: AppColors.border)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            number,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: numberSize,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              height: 1,
                            ),
                          ),
                          SizedBox(height: compact ? 2 : 4),
                          Text(
                            '$capacity seats',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.cardDetail,
                              fontSize: detailSize,
                            ),
                          ),
                          if (orderTotal != null && !compact) ...[
                            const SizedBox(height: 4),
                            Text(
                              orderItemCount != null
                                  ? '$orderTotal · $orderItemCount items'
                                  : orderTotal!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.secondary,
                                fontWeight: FontWeight.w700,
                                fontSize: detailSize,
                              ),
                            ),
                          ],
                          SizedBox(height: compact ? 4 : 6),
                          SizedBox(
                            width: double.infinity,
                            height: compact ? 32 : 36,
                            child: OutlinedButton.icon(
                              onPressed: switch (_actionLabel) {
                                'New order' => onNewOrder ?? onTap,
                                'View order' =>
                                  onViewOrder ?? onNewOrder ?? onTap,
                                _ => onTap,
                              },
                              icon: Icon(_actionIcon, size: compact ? 14 : 16),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(actionLabel),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.border),
                                padding: EdgeInsets.symmetric(
                                  vertical: compact ? 4 : 8,
                                  horizontal: compact ? 6 : 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                textStyle: TextStyle(
                                  fontSize: compact ? 11 : 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
