import 'package:flutter/material.dart';

class AppColors {
  // Forest / nature theme
  static const primary = Color(0xFF1A3B32);
  static const primaryLight = Color(0xFF2D6A4F);
  static const secondary = Color(0xFFC5A03C);
  static const secondaryDark = Color(0xFFA8842F);
  static const accent = Color(0xFF2D6A4F);
  static const background = Color(0xFFF4F9F6);
  static const surface = Color(0xFFFFFFFF);
  static const card = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF1A3B32);
  static const textSecondary = Color(0xFF4A6B5D);
  static const textMuted = Color(0xFF7A9A8C);
  static const border = Color(0xFFD8E8DF);
  static const borderLight = Color(0xFFE8F2EC);
  static const error = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);
  static const success = Color(0xFF2D6A4F);

  static const placed = Color(0xFF3B82F6);
  static const accepted = Color(0xFF8B5CF6);
  static const preparing = Color(0xFFC5A03C);
  static const ready = Color(0xFF2D6A4F);
  static const served = Color(0xFF06B6D4);
  static const completed = Color(0xFF4A6B5D);

  static const tableAvailable = Color(0xFF2D6A4F);
  static const tableOccupied = Color(0xFFC5A03C);
  static const tableReserved = Color(0xFF3B82F6);
  static const tableCleaning = Color(0xFF94A3B8);

  static const primaryGradient = [
    Color(0xFF136A3A),
    Color(0xFF1A3B32),
    Color(0xFF2D6A4F),
  ];

  static const heroGradient = [
    Color(0xFF1B5E20),
    Color(0xFF388E5C),
    Color(0xFF81C784),
  ];

  static const brandGradient = [
    Color(0xFF136A3A),
    Color(0xFF1A3B32),
    Color(0xFF136A3A),
  ];

  static const accentGradient = [
    Color(0xFFC5A03C),
    Color(0xFFD4B44E),
  ];

  // Cards & surfaces
  static const darkCard = Color(0xFF1A3B32);
  static const darkCardAlt = Color(0xFFFFFFFF);
  static const darkCardMuted = Color(0xFFE8F2EC);
  static const sectionTitle = Color(0xFF1A3B32);
  static const cardLabel = Color(0xFF4A6B5D);
  static const cardDetail = Color(0xFF6B8A7C);
  static const cardMeta = Color(0xFF7A9A8C);
  static const heroAmber = Color(0xFFC5A03C);
  static const heroAmberGlow = Color(0xFFD4B44E);
  static const iconBoxLight = Color(0xFFE8F5EE);
  static const quickActionBg = Color(0xFFF0F7F3);
  static const completedPillBg = Color(0xFFE8F5EE);
  static const completedPillText = Color(0xFF1A3B32);
  static const emptyPillBg = Color(0xFFE8F2EC);
  static const emptyPillText = Color(0xFF7A9A8C);
  static const trendGreen = Color(0xFF2D6A4F);

  static const glanceOrdersIconBg = Color(0xFFE8F5EE);
  static const glanceOrdersIcon = Color(0xFF2D6A4F);
  static const glanceRevenueIconBg = Color(0xFFFFF0E0);
  static const glanceRevenueIcon = Color(0xFFC5A03C);
  static const glanceTablesIconBg = Color(0xFFE0F4F1);
  static const glanceTablesIcon = Color(0xFF2A9D8F);
  static const glancePendingIconBg = Color(0xFFEDE8F5);
  static const glancePendingIcon = Color(0xFF7B6BA8);
}

class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

class AppRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const card = 16.0;
  static const cardLg = 24.0;
  static const full = 999.0;
}

class AppShadows {
  static List<BoxShadow> get soft => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.06),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get card => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.02),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get elevated => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.08),
          blurRadius: 32,
          offset: const Offset(0, 12),
        ),
      ];

  static List<BoxShadow> get navBar => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.08),
          blurRadius: 24,
          offset: const Offset(0, -4),
        ),
      ];
}
