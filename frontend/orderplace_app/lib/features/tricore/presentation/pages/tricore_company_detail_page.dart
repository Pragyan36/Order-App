import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/ui_components.dart';

class TricoreCompanyDetailPage extends StatefulWidget {
  const TricoreCompanyDetailPage({super.key, required this.companyId});

  final String companyId;

  @override
  State<TricoreCompanyDetailPage> createState() =>
      _TricoreCompanyDetailPageState();
}

class _TricoreCompanyDetailPageState extends State<TricoreCompanyDetailPage> {
  final _repository = getIt<PlatformRepository>();
  CompanyDetail? _detail;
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
      final detail = await _repository.getCompany(widget.companyId);
      if (mounted) {
        setState(() {
          _detail = detail;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load company');
          _loading = false;
        });
      }
    }
  }

  Future<void> _toggleActive() async {
    final detail = _detail;
    if (detail == null) return;
    try {
      final isActive = await _repository.toggleCompanyActive(widget.companyId);
      if (mounted) {
        setState(() {
          _detail = CompanyDetail(
            summary: CompanySummary(
              id: detail.summary.id,
              name: detail.summary.name,
              code: detail.summary.code,
              slug: detail.summary.slug,
              appName: detail.summary.appName,
              packageName: detail.summary.packageName,
              launchCode: detail.summary.launchCode,
              contactEmail: detail.summary.contactEmail,
              contactPhone: detail.summary.contactPhone,
              isActive: isActive,
              isSetupComplete: detail.summary.isSetupComplete,
              restaurantCount: detail.summary.restaurantCount,
              apkBuiltAt: detail.summary.apkBuiltAt,
              apkFileName: detail.summary.apkFileName,
            ),
            restaurants: detail.restaurants,
            devices: detail.devices,
            admin: detail.admin,
          );
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(apiErrorMessage(e))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = context.bottomNavPadding;
    final horizontal = context.pagePadding.left;

    if (_loading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: ListView(
          padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, bottomPad),
          children: const [
            SkeletonLoader(height: 40, width: 40, borderRadius: 12),
            SizedBox(height: 16),
            SkeletonLoader(height: 160, width: double.infinity, borderRadius: 20),
          ],
        ),
      );
    }

    if (_error != null || _detail == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: EmptyState(
          icon: Icons.apartment_outlined,
          title: _error ?? 'Company not found',
          action: ElevatedButton(onPressed: _load, child: const Text('Retry')),
        ),
      );
    }

    final company = _detail!.summary;
    final restaurants = _detail!.restaurants;
    final devices = _detail!.devices;
    final admin = _detail!.admin;
    final onlineDevices = devices.where((d) => d.isOnline).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.secondary,
        child: ListView(
          padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, bottomPad),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Row(
              children: [
                Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: () => context.pop(),
                    borderRadius: BorderRadius.circular(12),
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(Icons.arrow_back_rounded, color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    company.name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              variant: AppCardVariant.light,
              borderRadius: AppRadius.lg,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Company code: ${company.code}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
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
                  if (company.contactEmail != null) ...[
                    const SizedBox(height: 8),
                    Text(company.contactEmail!),
                  ],
                  if (admin != null) ...[
                    const SizedBox(height: 16),
                    const SectionLabel('Admin login'),
                    const SizedBox(height: 8),
                    Text(
                      admin.fullName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(admin.email),
                    const SizedBox(height: 6),
                    const Text(
                      'Share the password you set when creating this company.',
                      style: TextStyle(color: AppColors.cardLabel, fontSize: 12),
                    ),
                  ],
                  if (company.appName != null) ...[
                    const SizedBox(height: 8),
                    Text('App name: ${company.appName}'),
                  ],
                  if (company.packageName != null) ...[
                    const SizedBox(height: 4),
                    Text('Package: ${company.packageName}'),
                  ],
                  if (company.launchCode != null) ...[
                    const SizedBox(height: 4),
                    Text('Launch code: ${company.launchCode}'),
                  ],
                  if (company.apkFileName != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'APK: ${company.apkFileName}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: company.apkFileName != null ? 'Rebuild APK' : 'Generate APK',
                    icon: Icons.android_rounded,
                    onPressed: () {
                      final code = company.launchCode ?? company.code;
                      context.push(
                        '${AppRoutes.tricoreApkBuilder}?code=${Uri.encodeComponent(code)}',
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _toggleActive,
                    icon: Icon(
                      company.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline,
                    ),
                    label: Text(company.isActive ? 'Disable company' : 'Enable company'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionLabel('Order locations'),
            const SizedBox(height: 12),
            if (restaurants.isEmpty)
              const AppCard(
                variant: AppCardVariant.light,
                borderRadius: AppRadius.lg,
                child: Text(
                  'Waiting for client setup. Share the launch code link so they can create their admin account and first order location.',
                ),
              )
            else
              ...restaurants.map(
                (restaurant) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    variant: AppCardVariant.light,
                    borderRadius: AppRadius.lg,
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                restaurant.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            StatusBadge(
                              status: restaurant.isActive ? 'ACTIVE' : 'INACTIVE',
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${restaurant.activeDevices} devices live • ${restaurant.staffCount} staff • ${restaurant.tableCount} tables',
                          style: const TextStyle(color: AppColors.cardLabel),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${restaurant.orders30d} orders (30d) • ${formatCurrency(restaurant.revenue30d)} revenue',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            SectionLabel('Devices ($onlineDevices online)'),
            const SizedBox(height: 12),
            if (devices.isEmpty)
              const AppCard(
                variant: AppCardVariant.light,
                borderRadius: AppRadius.lg,
                child: Text('No devices have connected yet.'),
              )
            else
              AppCard(
                variant: AppCardVariant.light,
                borderRadius: AppRadius.lg,
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                child: Column(
                  children: devices.map((device) {
                    final time = DateFormat('MMM d, h:mm a').format(device.lastSeenAt.toLocal());
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: device.isOnline
                                  ? AppColors.success
                                  : AppColors.textMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  device.deviceName ?? device.deviceId,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '${device.platform.toUpperCase()} • ${device.restaurantName ?? 'No location'}',
                                  style: const TextStyle(
                                    color: AppColors.cardLabel,
                                    fontSize: 12,
                                  ),
                                ),
                                if (device.userName != null)
                                  Text(
                                    '${device.userName} (${device.userRole ?? ''})',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            time,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.cardLabel,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
