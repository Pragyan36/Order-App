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
import '../../../../core/constants/food_images.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../../core/widgets/ui_components.dart';
import '../../../../core/widgets/responsive_layout.dart';

class RestaurantSelectionPage extends StatefulWidget {
  const RestaurantSelectionPage({super.key});

  @override
  State<RestaurantSelectionPage> createState() =>
      _RestaurantSelectionPageState();
}

class _RestaurantSelectionPageState extends State<RestaurantSelectionPage> {
  final _repository = getIt<RestaurantRepository>();
  List<RestaurantModel>? _restaurants;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRestaurants();
  }

  Future<void> _loadRestaurants() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final restaurants = await _repository.getRestaurants();
      if (mounted) {
        setState(() {
          _restaurants = restaurants;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load restaurants');
          _loading = false;
        });
      }
    }
  }

  void _selectRestaurant(RestaurantModel restaurant) {
    context.read<SessionCubit>().setRestaurant(restaurant);
    context.go(AppRoutes.qrScan);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BrandHeader(
            title: 'Select Restaurant',
            subtitle: 'Choose where you\'d like to dine today',
            compact: true,
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final bottomPad = context.bottomNavPadding;

    if (_loading) {
      return _buildRestaurantList(
        itemCount: 4,
        bottomPad: bottomPad,
        itemBuilder: (_, __) => const AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonLoader(height: 140, width: double.infinity),
              SizedBox(height: AppSpacing.md),
              SkeletonLoader(height: 20, width: 180),
              SizedBox(height: AppSpacing.sm),
              SkeletonLoader(height: 14, width: 240),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.restaurant_outlined,
        title: _error!,
        subtitle: 'Please check your connection and try again',
        action: ElevatedButton(
          onPressed: _loadRestaurants,
          child: const Text('Retry'),
        ),
      );
    }

    final restaurants = _restaurants ?? [];
    if (restaurants.isEmpty) {
      return const EmptyState(
        icon: Icons.store_outlined,
        title: 'No restaurants found',
        subtitle: 'Check back later for available locations',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadRestaurants,
      child: _buildRestaurantList(
        itemCount: restaurants.length,
        bottomPad: bottomPad,
        itemBuilder: (context, index) {
          final restaurant = restaurants[index];
          return _RestaurantCard(
            restaurant: restaurant,
            onTap: () => _selectRestaurant(restaurant),
          );
        },
      ),
    );
  }

  Widget _buildRestaurantList({
    required int itemCount,
    required double bottomPad,
    required IndexedWidgetBuilder itemBuilder,
  }) {
    return ResponsiveListGrid(
      padding: context.listPadding(top: AppSpacing.sm).copyWith(
        bottom: bottomPad,
      ),
      listBreakpoint: Responsive.mobile,
      minTileWidth: context.responsiveValue(
        mobile: 300.0,
        tablet: 340.0,
        desktop: 380.0,
      ),
      childAspectRatio: context.responsiveValue(
        mobile: 0.72,
        tablet: 0.78,
        desktop: 0.82,
      ),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: itemCount,
      itemBuilder: itemBuilder,
    );
  }
}

class _RestaurantCard extends StatelessWidget {
  const _RestaurantCard({
    required this.restaurant,
    required this.onTap,
  });

  final RestaurantModel restaurant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
            child: SizedBox(
              height: 160,
              width: double.infinity,
              child: FoodImage(
                imageUrl: restaurant.coverImage ?? FoodImages.restaurantCover,
                width: double.infinity,
                height: 160,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: FoodImage(
                    imageUrl: restaurant.logo ?? FoodImages.restaurantLogo,
                    width: 52,
                    height: 52,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        restaurant.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (restaurant.description != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          restaurant.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        'Tax ${restaurant.taxRate.toStringAsFixed(0)}% · Service ${restaurant.serviceChargeRate.toStringAsFixed(0)}%',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.secondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
