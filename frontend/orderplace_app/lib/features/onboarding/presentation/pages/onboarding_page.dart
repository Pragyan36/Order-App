import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:introduction_screen/introduction_screen.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/food_images.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  void _complete(BuildContext context) {
    context.read<AuthBloc>().add(const AuthOnboardingCompleted());
  }

  @override
  Widget build(BuildContext context) {
    final bodyStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: AppColors.textSecondary,
          height: 1.55,
          fontSize: 16,
        );

    final titleStyle = Theme.of(context).textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: AppColors.textPrimary,
        );

    final slides = [
      (
        title: 'Scan & Order Instantly',
        body:
            'Point your camera at the table QR code and start browsing the full menu in seconds.',
        image: FoodImages.onboarding[0],
      ),
      (
        title: 'Curated Menu Experience',
        body:
            'Explore dishes with beautiful photos, categories, variants, and chef recommendations.',
        image: FoodImages.onboarding[1],
      ),
      (
        title: 'Live Order Tracking',
        body:
            'Watch your order move from kitchen to table — placed, preparing, ready, and served.',
        image: FoodImages.onboarding[2],
      ),
    ];

    return IntroductionScreen(
      globalBackgroundColor: AppColors.background,
      safeAreaList: const [true, true, true, true],
      pages: slides
          .map(
            (slide) => PageViewModel(
              titleWidget: Text(slide.title, style: titleStyle),
              bodyWidget: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  slide.body,
                  style: bodyStyle,
                  textAlign: TextAlign.center,
                ),
              ),
              image: _OnboardFoodPhoto(imageUrl: slide.image),
            ),
          )
          .toList(),
      onDone: () => _complete(context),
      onSkip: () => _complete(context),
      showSkipButton: true,
      skip: Text(
        'Skip',
        style: TextStyle(
          color: AppColors.textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
      next: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
      ),
      done: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Text(
          'Get Started',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      dotsDecorator: DotsDecorator(
        size: const Size(8, 8),
        activeSize: const Size(28, 8),
        color: AppColors.border,
        activeColor: AppColors.secondary,
        spacing: const EdgeInsets.symmetric(horizontal: 4),
        activeShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

class _OnboardFoodPhoto extends StatelessWidget {
  const _OnboardFoodPhoto({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      height: 300,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: imageUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: AppColors.border),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.primary.withValues(alpha: 0.35),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
