import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../widgets/add_staff_sheet.dart';

class StaffManagementPage extends StatefulWidget {
  const StaffManagementPage({super.key});

  @override
  State<StaffManagementPage> createState() => _StaffManagementPageState();
}

class _StaffManagementPageState extends State<StaffManagementPage> {
  final _repository = getIt<StaffRepository>();
  List<UserModel>? _staff;
  String? _error;
  bool _loading = true;

  bool get _isAdmin {
    final authState = context.read<AuthBloc>().state;
    return authState is AuthAuthenticated && authState.role.toUpperCase() == 'ADMIN';
  }

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    if (!_isAdmin) {
      setState(() {
        _loading = false;
        _error = 'Only admins can manage employee accounts';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final staff = await _repository.getStaffMembers();
      if (mounted) {
        setState(() {
          _staff = staff;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load staff');
          _loading = false;
        });
      }
    }
  }

  void _openCreateStaff() {
    if (!_isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only admins can create employee accounts')),
      );
      return;
    }
    AddStaffSheet.show(context, onAdded: _loadStaff);
  }

  Future<void> _deactivateStaff(UserModel member) async {
    if (!_isAdmin) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove employee?'),
        content: Text(
          'Deactivate ${member.fullName}\'s account? They will no longer be able to sign in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Deactivate', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _repository.deactivateStaffMember(member.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${member.fullName} deactivated')),
      );
      _loadStaff();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            apiErrorMessage(e, fallback: 'Failed to deactivate employee'),
          ),
        ),
      );
    }
  }

  String _roleLabel(UserRole role) {
    switch (role) {
      case UserRole.superAdmin:
        return 'Tricore Admin';
      case UserRole.admin:
        return 'Admin';
      case UserRole.staff:
        return 'Waiter';
      case UserRole.kitchen:
        return 'Kitchen';
      case UserRole.customer:
        return 'Customer';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Management'),
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: _openCreateStaff,
              icon: const Icon(Icons.person_add),
              label: const Text('Add employee'),
            )
          : null,
      body: !_isAdmin
          ? const EmptyState(
              icon: Icons.lock_outline,
              title: 'Admin access only',
              subtitle: 'Only restaurant admins can create employee accounts',
            )
          : _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? EmptyState(
                      icon: Icons.groups_outlined,
                      title: _error!,
                      action: ElevatedButton(
                        onPressed: _loadStaff,
                        child: const Text('Retry'),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadStaff,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.md,
                          AppSpacing.md,
                          88,
                        ),
                        children: [
                          AppCard(
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(AppRadius.md),
                                  ),
                                  child: const Icon(
                                    Icons.groups,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${_staff?.length ?? 0} team members',
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                      Text(
                                        'Create waiter and kitchen logins here',
                                        style: Theme.of(context).textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if ((_staff ?? []).isEmpty)
                            const EmptyState(
                              icon: Icons.person_add_alt_1_outlined,
                              title: 'No employees yet',
                              subtitle:
                                  'Tap Add employee to create waiter or kitchen accounts',
                            )
                          else
                            ..._staff!.map(
                              (member) => Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                child: AppCard(
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: AppColors.secondary
                                            .withValues(alpha: 0.12),
                                        child: Text(
                                          member.firstName
                                              .substring(0, 1)
                                              .toUpperCase(),
                                          style: const TextStyle(
                                            color: AppColors.secondary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              member.fullName,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall,
                                            ),
                                            Text(
                                              member.email ?? _roleLabel(member.role),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.08),
                                          borderRadius:
                                              BorderRadius.circular(AppRadius.full),
                                        ),
                                        child: Text(
                                          _roleLabel(member.role),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                      if (member.role != UserRole.admin) ...[
                                        const SizedBox(width: 4),
                                        IconButton(
                                          tooltip: 'Deactivate',
                                          onPressed: () => _deactivateStaff(member),
                                          icon: const Icon(
                                            Icons.person_remove_outlined,
                                            color: AppColors.error,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
    );
  }
}
