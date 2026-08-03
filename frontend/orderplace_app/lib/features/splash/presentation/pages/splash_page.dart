import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) {
        context.read<AuthBloc>().add(const AuthCheckRequested());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthOnboarding) {
          context.go(AppRoutes.onboarding);
        } else if (state is AuthUnauthenticated) {
          context.go(AppRoutes.login);
        } else if (state is AuthAuthenticated) {
          _navigateByRole(context, state.role);
        }
      },
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final metrics = _SplashMetrics.fromContext(context);
            final size = MediaQuery.sizeOf(context);

            return Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: AppColors.brandGradient,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -size.width * 0.14,
                    top: size.height * 0.08,
                    child: Container(
                      width: metrics.blobLarge,
                      height: metrics.blobLarge,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.secondary.withValues(alpha: 0.15),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -size.width * 0.1,
                    bottom: size.height * 0.12,
                    child: Container(
                      width: metrics.blobSmall,
                      height: metrics.blobSmall,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.pagePadding.left,
                          vertical: AppSpacing.lg,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight -
                                MediaQuery.paddingOf(context).vertical -
                                AppSpacing.lg * 2,
                            maxWidth: context.responsiveValue(
                              mobile: double.infinity,
                              tablet: 520,
                              desktop: 560,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (metrics.topSpacer > 0)
                                SizedBox(height: metrics.topSpacer),
                              Container(
                                width: metrics.logoSize,
                                height: metrics.logoSize,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: AppColors.accentGradient,
                                  ),
                                  borderRadius:
                                      BorderRadius.circular(metrics.logoRadius),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.secondary
                                          .withValues(alpha: 0.45),
                                      blurRadius: metrics.logoSize * 0.36,
                                      offset: Offset(0, metrics.logoSize * 0.14),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.restaurant_menu_rounded,
                                  color: Colors.white,
                                  size: metrics.logoIcon,
                                ),
                              )
                                  .animate()
                                  .scale(
                                    duration: 700.ms,
                                    curve: Curves.easeOutBack,
                                  )
                                  .fadeIn(),
                              SizedBox(height: metrics.titleGap),
                              Text(
                                'OrderPlace',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: metrics.titleSize,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.2,
                                  height: 1.1,
                                ),
                              )
                                  .animate()
                                  .fadeIn(delay: 250.ms)
                                  .slideY(begin: 0.2, end: 0),
                              SizedBox(height: metrics.subtitleGap),
                              Text(
                                'Premium restaurant ordering',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: metrics.subtitleSize,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0.2,
                                  height: 1.35,
                                ),
                              ).animate().fadeIn(delay: 450.ms),
                              SizedBox(height: metrics.loaderGap),
                              SizedBox(
                                width: metrics.spinnerSize,
                                height: metrics.spinnerSize,
                                child: CircularProgressIndicator(
                                  strokeWidth: metrics.spinnerSize * 0.08,
                                  color: Colors.white.withValues(alpha: 0.6),
                                ),
                              ).animate().fadeIn(delay: 800.ms),
                              SizedBox(height: metrics.bottomPadding),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _navigateByRole(BuildContext context, String role) {
    switch (role.toUpperCase()) {
      case 'SUPER_ADMIN':
        context.go(AppRoutes.tricoreDashboard);
      case 'ADMIN':
        context.go(AppRoutes.adminDashboard);
      case 'STAFF':
        context.go(AppRoutes.home);
      case 'KITCHEN':
        context.go(AppRoutes.kitchen);
      default:
        context.go(AppRoutes.home);
    }
  }
}

class _SplashMetrics {
  const _SplashMetrics({
    required this.logoSize,
    required this.logoIcon,
    required this.logoRadius,
    required this.titleSize,
    required this.subtitleSize,
    required this.titleGap,
    required this.subtitleGap,
    required this.loaderGap,
    required this.bottomPadding,
    required this.spinnerSize,
    required this.blobLarge,
    required this.blobSmall,
    required this.topSpacer,
  });

  final double logoSize;
  final double logoIcon;
  final double logoRadius;
  final double titleSize;
  final double subtitleSize;
  final double titleGap;
  final double subtitleGap;
  final double loaderGap;
  final double bottomPadding;
  final double spinnerSize;
  final double blobLarge;
  final double blobSmall;
  final double topSpacer;

  factory _SplashMetrics.fromContext(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = size.width;
    final height = size.height;
    final isLandscape = width > height;
    final isShort = height < 560;
    final scale = (size.shortestSide / 390).clamp(0.78, 1.2);

    double responsive({
      required double mobile,
      double? tablet,
      double? desktop,
      double? wide,
    }) =>
        context.responsiveValue(
          mobile: mobile,
          tablet: tablet,
          desktop: desktop,
          wide: wide,
        );

    final logoSize = responsive(mobile: 88, tablet: 100, desktop: 120) * scale;
    final titleSize =
        responsive(mobile: 34, tablet: 38, desktop: 44) * scale.clamp(0.9, 1.15);
    final subtitleSize =
        responsive(mobile: 15, tablet: 16, desktop: 18) * scale.clamp(0.9, 1.1);

    return _SplashMetrics(
      logoSize: logoSize,
      logoIcon: logoSize * 0.5,
      logoRadius: logoSize * 0.3,
      titleSize: titleSize,
      subtitleSize: subtitleSize,
      titleGap: isLandscape ? 20 : responsive(mobile: 28, tablet: 32, desktop: 36),
      subtitleGap: isLandscape ? 8 : 12,
      loaderGap: isLandscape ? 24 : responsive(mobile: 40, tablet: 48, desktop: 56),
      bottomPadding:
          isShort ? 16 : responsive(mobile: 40, tablet: 48, desktop: 56),
      spinnerSize: responsive(mobile: 28, tablet: 32, desktop: 36),
      blobLarge: width * responsive(mobile: 0.48, tablet: 0.38, desktop: 0.28),
      blobSmall: width * responsive(mobile: 0.34, tablet: 0.28, desktop: 0.2),
      topSpacer: isLandscape || isShort ? 0 : responsive(mobile: 24, tablet: 32),
    );
  }
}
