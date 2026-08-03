import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class AppBottomNavItem {
  const AppBottomNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badge,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int? badge;
}

class AppBottomNavCenterAction {
  const AppBottomNavCenterAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
}

class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
    this.centerAction,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<AppBottomNavItem> items;
  final AppBottomNavCenterAction? centerAction;

  @override
  Widget build(BuildContext context) {
    final splitAt = centerAction != null ? (items.length / 2).ceil() : items.length;
    final leftItems = items.sublist(0, splitAt);
    final rightItems =
        centerAction != null ? items.sublist(splitAt) : const <AppBottomNavItem>[];

    return SafeArea(
      top: false,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: const Border(top: BorderSide(color: AppColors.border)),
              boxShadow: AppShadows.navBar,
            ),
            padding: EdgeInsets.fromLTRB(
              8,
              centerAction != null ? 10 : 8,
              8,
              8,
            ),
            child: Row(
              children: [
                for (var i = 0; i < leftItems.length; i++)
                  Expanded(
                    child: _NavItem(
                      item: leftItems[i],
                      selected: selectedIndex == i,
                      onTap: () => onSelected(i),
                    ),
                  ),
                if (centerAction != null) const SizedBox(width: 72),
                for (var i = 0; i < rightItems.length; i++)
                  Expanded(
                    child: _NavItem(
                      item: rightItems[i],
                      selected: selectedIndex == splitAt + i,
                      onTap: () => onSelected(splitAt + i),
                    ),
                  ),
              ],
            ),
          ),
          if (centerAction != null)
            Positioned(
              top: -22,
              child: _CenterScanButton(action: centerAction!),
            ),
        ],
      ),
    );
  }
}

class _CenterScanButton extends StatelessWidget {
  const _CenterScanButton({required this.action});

  final AppBottomNavCenterAction action;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: action.onTap,
        customBorder: const CircleBorder(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: action.selected
                      ? AppColors.accentGradient
                      : [
                          AppColors.primary,
                          AppColors.primaryLight,
                        ],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                action.icon,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              action.label,
              style: TextStyle(
                color: action.selected
                    ? AppColors.primary
                    : AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppBottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textMuted;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildIcon(color),
              const SizedBox(height: 4),
              Text(
                item.label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: selected ? 6 : 0,
                height: 6,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryLight : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(Color color) {
    final icon = Icon(
      selected ? item.selectedIcon : item.icon,
      color: color,
      size: 24,
    );
    final badge = item.badge;
    if (badge == null || badge <= 0) return icon;
    return Badge(
      label: Text(
        badge > 99 ? '99+' : '$badge',
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
      ),
      backgroundColor: AppColors.secondary,
      child: icon,
    );
  }
}

/// Height to pad scrollable content above the bottom navigation bar.
const double kBottomNavPadding = 96;
