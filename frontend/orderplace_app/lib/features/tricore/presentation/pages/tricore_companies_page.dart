import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/shared_widgets.dart';

class TricoreCompaniesPage extends StatefulWidget {
  const TricoreCompaniesPage({super.key});

  @override
  State<TricoreCompaniesPage> createState() => _TricoreCompaniesPageState();
}

class _TricoreCompaniesPageState extends State<TricoreCompaniesPage> {
  final _repository = getIt<PlatformRepository>();
  List<CompanySummary> _companies = [];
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
      final companies = await _repository.getCompanies();
      if (mounted) {
        setState(() {
          _companies = companies;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load companies');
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
          SkeletonLoader(height: 28, width: 180),
          SizedBox(height: 16),
          SkeletonLoader(height: 100, width: double.infinity, borderRadius: 20),
          SizedBox(height: 12),
          SkeletonLoader(height: 100, width: double.infinity, borderRadius: 20),
        ],
      );
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.apartment_outlined,
        title: _error!,
        action: ElevatedButton(onPressed: _load, child: const Text('Retry')),
      );
    }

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
                  'Companies',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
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
          const SizedBox(height: 8),
          Text(
            '${_companies.length} companies with their own order apps',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.cardLabel,
                ),
          ),
          const SizedBox(height: 20),
          if (_companies.isEmpty)
            const AppCard(
              variant: AppCardVariant.light,
              borderRadius: AppRadius.lg,
              child: Text('No company apps yet. Create a launch code and share it with your client.'),
            )
          else
            ..._companies.map((company) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  variant: AppCardVariant.light,
                  borderRadius: AppRadius.lg,
                  onTap: () => context.push(
                    AppRoutes.tricoreCompanyDetail.replaceAll(':id', company.id),
                  ),
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              company.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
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
                      const SizedBox(height: 6),
                      Text(
                        'Code ${company.code}'
                        '${company.launchCode != null ? ' • Launch ${company.launchCode}' : ''}',
                        style: const TextStyle(color: AppColors.cardLabel),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          _MetricChip(
                            icon: Icons.storefront_outlined,
                            label: '${company.restaurantCount} order locations',
                          ),
                          _MetricChip(
                            icon: Icons.devices_rounded,
                            label: '${company.activeDevices} devices live',
                          ),
                          _MetricChip(
                            icon: Icons.receipt_long_outlined,
                            label: '${company.orders30d} orders (30d)',
                          ),
                          _MetricChip(
                            icon: Icons.currency_rupee_rounded,
                            label: formatCurrency(company.revenue30d),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.secondary),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
