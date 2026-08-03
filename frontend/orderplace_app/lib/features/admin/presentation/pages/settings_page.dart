import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _repository = getIt<RestaurantRepository>();
  final _authRepository = getIt<AuthRepository>();
  final _taxRateController = TextEditingController();
  final _serviceRateController = TextEditingController();

  RestaurantModel? _restaurant;
  bool _taxEnabled = true;
  bool _serviceEnabled = true;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRestaurant();
  }

  @override
  void dispose() {
    _taxRateController.dispose();
    _serviceRateController.dispose();
    super.dispose();
  }

  Future<String?> _resolveRestaurantId() async {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      final fromUser = authState.user?.restaurantId;
      if (fromUser != null) return fromUser;
    }
    return _authRepository.getRestaurantId();
  }

  Future<void> _loadRestaurant() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final restaurantId = await _resolveRestaurantId();
      if (restaurantId == null) {
        setState(() {
          _loading = false;
          _error = 'Restaurant not found';
        });
        return;
      }

      final restaurant = await _repository.getRestaurant(restaurantId);
      if (!mounted) return;

      setState(() {
        _restaurant = restaurant;
        _taxEnabled = restaurant.taxEnabled;
        _serviceEnabled = restaurant.serviceChargeEnabled;
        _taxRateController.text = restaurant.taxRate.toStringAsFixed(
          restaurant.taxRate.truncateToDouble() == restaurant.taxRate ? 0 : 1,
        );
        _serviceRateController.text = restaurant.serviceChargeRate
            .toStringAsFixed(
          restaurant.serviceChargeRate.truncateToDouble() ==
                  restaurant.serviceChargeRate
              ? 0
              : 1,
        );
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = apiErrorMessage(e, fallback: 'Failed to load settings');
      });
    }
  }

  double? _parseRate(String value) {
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed < 0) return null;
    return parsed;
  }

  Future<void> _saveCharges() async {
    final restaurant = _restaurant;
    if (restaurant == null) return;

    final taxRate = _parseRate(_taxRateController.text);
    final serviceRate = _parseRate(_serviceRateController.text);

    if (_taxEnabled && taxRate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid tax rate')),
      );
      return;
    }

    if (_serviceEnabled && serviceRate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid service charge rate')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final updated = await _repository.updateRestaurant(
        restaurant.id,
        taxRate: taxRate ?? restaurant.taxRate,
        taxEnabled: _taxEnabled,
        serviceChargeRate: serviceRate ?? restaurant.serviceChargeRate,
        serviceChargeEnabled: _serviceEnabled,
      );

      if (!mounted) return;

      setState(() {
        _restaurant = updated;
        _saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Restaurant settings saved')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            apiErrorMessage(e, fallback: 'Failed to save settings'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: Text(
                    user?.firstName.substring(0, 1).toUpperCase() ?? 'A',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'Admin',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (user?.email != null) Text(user!.email!),
                      const SizedBox(height: 4),
                      Text(
                        authState is AuthAuthenticated ? authState.role : 'ADMIN',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Management',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textMuted,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SettingsTile(
            icon: Icons.restaurant_menu,
            title: 'Menu Management',
            subtitle: 'Add and edit menu items',
            onTap: () => context.push(AppRoutes.adminMenu),
          ),
          if (authState is AuthAuthenticated && authState.role.toUpperCase() == 'ADMIN')
            _SettingsTile(
              icon: Icons.groups,
              title: 'Staff Management',
              subtitle: 'Create waiter and kitchen accounts',
              onTap: () => context.push(AppRoutes.adminStaff),
            ),
          if (authState is AuthAuthenticated && authState.role.toUpperCase() == 'ADMIN')
            _SettingsTile(
              icon: Icons.assessment_outlined,
              title: 'Reports',
              subtitle: 'Sales, orders, and top items',
              onTap: () => context.push(AppRoutes.adminReports),
            ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Restaurant Settings',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textMuted,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            AppCard(
              child: Column(
                children: [
                  Text(_error!, style: const TextStyle(color: AppColors.error)),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _loadRestaurant,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          else
            AppCard(
              child: Column(
                children: [
                  _ChargeSetting(
                    label: 'Tax Rate',
                    icon: Icons.percent,
                    enabled: _taxEnabled,
                    controller: _taxRateController,
                    onEnabledChanged: (value) =>
                        setState(() => _taxEnabled = value),
                  ),
                  const Divider(),
                  _ChargeSetting(
                    label: 'Service Charge',
                    icon: Icons.room_service,
                    enabled: _serviceEnabled,
                    controller: _serviceRateController,
                    onEnabledChanged: (value) =>
                        setState(() => _serviceEnabled = value),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _saveCharges,
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save Tax & Service Settings'),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                context.read<AuthBloc>().add(const AuthLogoutRequested());
                context.go(AppRoutes.login);
              },
              icon: const Icon(Icons.logout, color: AppColors.error),
              label: const Text('Logout', style: TextStyle(color: AppColors.error)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.error),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChargeSetting extends StatelessWidget {
  const _ChargeSetting({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.controller,
    required this.onEnabledChanged,
  });

  final String label;
  final IconData icon;
  final bool enabled;
  final TextEditingController controller;
  final ValueChanged<bool> onEnabledChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(icon, color: AppColors.primary),
            title: Text(label),
            subtitle: Text(enabled ? 'Applied to orders' : 'Disabled'),
            value: enabled,
            onChanged: onEnabledChanged,
          ),
          if (enabled) ...[
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: const InputDecoration(
                labelText: 'Rate (%)',
                suffixText: '%',
                isDense: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
