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
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/ui_components.dart';
import '../widgets/onboard_company_card.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class TricoreDashboardPage extends StatefulWidget {
  const TricoreDashboardPage({super.key});

  @override
  State<TricoreDashboardPage> createState() => _TricoreDashboardPageState();
}

class _TricoreDashboardPageState extends State<TricoreDashboardPage> {
  final _repository = getIt<PlatformRepository>();
  PlatformOverview? _overview;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final overview = await _repository.getOverview();
      if (mounted) {
        setState(() {
          _overview = overview;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load company apps');
          _loading = false;
        });
      }
    }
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
          SkeletonLoader(height: 40, width: double.infinity, borderRadius: 12),
          SizedBox(height: 16),
          SkeletonLoader(height: 188, width: double.infinity, borderRadius: 28),
          SizedBox(height: 24),
          SkeletonLoader(height: 220, width: double.infinity, borderRadius: 20),
        ],
      );
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: _error!,
        action: ElevatedButton(onPressed: _load, child: const Text('Retry')),
      );
    }

    final overview = _overview!;
    final dateLabel =
        DateFormat('EEEE, MMM d').format(DateTime.now()).toUpperCase();
    final authState = context.watch<AuthBloc>().state;
    final name = authState is AuthAuthenticated
        ? authState.user?.firstName ?? 'Tricore'
        : 'Tricore';

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.secondary,
      child: ListView(
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, bottomPad),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Company Apps',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                ),
              ),
              Material(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: _load,
                  borderRadius: BorderRadius.circular(12),
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(Icons.sync_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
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
              padding: const EdgeInsets.fromLTRB(22, 22, 18, 18),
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
                    'Hello, $name',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create and manage a separate order app for each company you sell to.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Divider(color: Colors.white.withValues(alpha: 0.22)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroStat(
                          value: '${overview.activeCompanies}',
                          label: 'Company apps',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                      Expanded(
                        child: _HeroStat(
                          value: '${overview.activeDevices}',
                          label: 'Devices running',
                          valueColor: const Color(0xFFFDE68A),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                      Expanded(
                        child: _HeroStat(
                          value: formatCurrency(overview.todayRevenue),
                          label: 'Today revenue',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const OnboardCompanyCard(),
          const SizedBox(height: 24),
          const SectionLabel('App network'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: tileWidth,
                    child: StatCard(
                      icon: Icons.apartment_rounded,
                      iconColor: AppColors.glanceOrdersIcon,
                      iconBg: AppColors.glanceOrdersIconBg,
                      value: '${overview.totalCompanies}',
                      title: 'Companies',
                      footer: '${overview.activeCompanies} with live apps',
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: StatCard(
                      icon: Icons.storefront_rounded,
                      iconColor: AppColors.glanceRevenueIcon,
                      iconBg: AppColors.glanceRevenueIconBg,
                      value: '${overview.totalRestaurants}',
                      title: 'Order locations',
                      footer: '${overview.activeRestaurants} active',
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: StatCard(
                      icon: Icons.devices_rounded,
                      iconColor: AppColors.glanceTablesIcon,
                      iconBg: AppColors.glanceTablesIconBg,
                      value: '${overview.activeDevices}',
                      title: 'Devices online',
                      footer: 'Last 15 minutes',
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: StatCard(
                      icon: Icons.vpn_key_rounded,
                      iconColor: AppColors.glancePendingIcon,
                      iconBg: AppColors.glancePendingIconBg,
                      value: '${overview.unusedCodes}',
                      title: 'Launch codes',
                      footer: 'Ready for new companies',
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          const SectionLabel('30-day performance'),
          const SizedBox(height: 12),
          AppCard(
            variant: AppCardVariant.light,
            borderRadius: AppRadius.lg,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${overview.monthOrders}',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Text(
                        'Orders from all company apps',
                        style: TextStyle(color: AppColors.cardLabel),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatCurrency(overview.monthRevenue),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.secondary,
                      ),
                    ),
                    const Text(
                      'Total revenue',
                      style: TextStyle(color: AppColors.cardLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionLabel('Recent company apps'),
          const SizedBox(height: 12),
          if (overview.recentCompanies.isEmpty)
            const AppCard(
              variant: AppCardVariant.light,
              borderRadius: AppRadius.lg,
              child: Text('No company apps yet. Generate a launch code to create one.'),
            )
          else
            ...overview.recentCompanies.map(
              (company) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  variant: AppCardVariant.light,
                  borderRadius: AppRadius.lg,
                  onTap: () => context.push(
                    AppRoutes.tricoreCompanyDetail.replaceAll(':id', company.id),
                  ),
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              company.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${company.restaurantCount} locations • ${company.code}',
                              style: const TextStyle(color: AppColors.cardLabel),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        status: !company.isSetupComplete
                            ? 'PENDING SETUP'
                            : company.isActive
                                ? 'ACTIVE'
                                : 'INACTIVE',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Generate company APK',
            icon: Icons.android_rounded,
            onPressed: () => context.go(AppRoutes.tricoreApkBuilder),
          ),
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Add company',
            icon: Icons.person_add_rounded,
            onPressed: () => context.go(AppRoutes.tricoreCodes),
          ),
        ],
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
