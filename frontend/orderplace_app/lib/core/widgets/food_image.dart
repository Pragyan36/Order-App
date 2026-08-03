import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../constants/app_colors.dart';
import '../constants/food_images.dart';

/// Displays a food photo with shimmer loading and name-based fallback.
class FoodImage extends StatelessWidget {
  const FoodImage({
    super.key,
    this.imageUrl,
    this.itemName,
    required this.width,
    required this.height,
    this.borderRadius = BorderRadius.zero,
    this.fit = BoxFit.cover,
  });

  final String? imageUrl;
  final String? itemName;
  final double width;
  final double height;
  final BorderRadius borderRadius;
  final BoxFit fit;

  String get _resolvedUrl =>
      FoodImages.sanitizeUrl(_rawUrl);

  String get _rawUrl {
    if (imageUrl != null && imageUrl!.isNotEmpty) return imageUrl!;
    if (itemName != null) {
      return FoodImages.forMenuItem(itemName!) ??
          FoodImages.menuItems.values.first;
    }
    return FoodImages.menuItems.values.first;
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width,
        height: height,
        child: CachedNetworkImage(
          imageUrl: _resolvedUrl,
          fit: fit,
          placeholder: (_, __) => Shimmer.fromColors(
            baseColor: AppColors.border,
            highlightColor: AppColors.card,
            child: Container(color: AppColors.border),
          ),
          errorWidget: (_, __, ___) => _FallbackPlate(itemName: itemName),
        ),
      ),
    );
  }
}

class _FallbackPlate extends StatelessWidget {
  const _FallbackPlate({this.itemName});

  final String? itemName;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final iconSize = (side * 0.45).clamp(14.0, 32.0);
        final showLabel = itemName != null && side >= 56;

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.secondary.withValues(alpha: 0.15),
                AppColors.primary.withValues(alpha: 0.08),
              ],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.restaurant_rounded,
                  color: AppColors.textMuted,
                  size: iconSize,
                ),
                if (showLabel) ...[
                  SizedBox(height: side >= 72 ? 6 : 2),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: side >= 72 ? 8 : 4),
                    child: Text(
                      itemName!,
                      maxLines: side >= 72 ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: side >= 72 ? 11 : 9,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
