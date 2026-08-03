import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/utils/company_setup_link.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/ui_components.dart';

class TricoreCodesPage extends StatefulWidget {
  const TricoreCodesPage({super.key});

  @override
  State<TricoreCodesPage> createState() => _TricoreCodesPageState();
}

class _TricoreCodesPageState extends State<TricoreCodesPage> {
  final _repository = getIt<PlatformRepository>();
  final _companyNameController = TextEditingController();
  final _restaurantController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _expiresController = TextEditingController(text: '30');

  List<ProvisionCodeModel> _codes = [];
  String? _error;
  bool _loading = true;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _restaurantController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _expiresController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final codes = await _repository.getProvisionCodes();
      if (mounted) {
        setState(() {
          _codes = codes;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load codes');
          _loading = false;
        });
      }
    }
  }

  Future<void> _createCode() async {
    final companyName = _companyNameController.text.trim();
    final restaurantName = _restaurantController.text.trim();
    final adminEmail = _emailController.text.trim();
    final adminPassword = _passwordController.text;
    final adminFirstName = _firstNameController.text.trim();
    final adminLastName = _lastNameController.text.trim();

    if (companyName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a company name')),
      );
      return;
    }
    if (restaurantName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the first order location name')),
      );
      return;
    }
    if (adminFirstName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter admin first name')),
      );
      return;
    }
    if (adminEmail.isEmpty || !adminEmail.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid admin email')),
      );
      return;
    }
    if (adminPassword.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Admin password must be at least 6 characters')),
      );
      return;
    }

    setState(() => _creating = true);
    try {
      final expiresInDays = int.tryParse(_expiresController.text.trim());
      final code = await _repository.createProvisionCode(
        companyName: companyName,
        expiresInDays: expiresInDays,
        restaurantName: restaurantName,
        adminEmail: adminEmail,
        adminPassword: adminPassword,
        adminFirstName: adminFirstName,
        adminLastName: adminLastName.isEmpty ? null : adminLastName,
      );
      if (mounted) {
        _companyNameController.clear();
        _restaurantController.clear();
        _firstNameController.clear();
        _lastNameController.clear();
        _emailController.clear();
        _passwordController.clear();
        setState(() {
          _codes = [code, ..._codes];
          _creating = false;
        });
        await _showCreatedCode(code);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _creating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(apiErrorMessage(e))),
        );
      }
    }
  }

  Future<void> _showCreatedCode(ProvisionCodeModel code) async {
    final setupUrl = CompanySetupLink.shareUrl(launchCode: code.code);
    final adminEmail = code.adminEmail ?? code.usedByEmail;
    final credentialsText = adminEmail != null && code.adminPassword != null
        ? '''
Company: ${code.companyName}
Admin email: $adminEmail
Admin password: ${code.adminPassword}

Client can sign in at the main login page with these credentials.
'''
        : null;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final maxWidth = MediaQuery.sizeOf(dialogContext).width - 32;
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth.clamp(280, 480)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      code.setupComplete ? 'Company ready' : 'Company invite ready',
                      style: Theme.of(dialogContext).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      code.setupComplete
                          ? '${code.companyName} is live with an admin account.'
                          : 'Send this to ${code.companyName}:',
                    ),
                    if (code.setupComplete && adminEmail != null) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Admin login',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.cardLabel,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Email: $adminEmail'),
                      if (code.adminPassword != null) ...[
                        const SizedBox(height: 4),
                        Text('Password: ${code.adminPassword}'),
                      ],
                      const SizedBox(height: 8),
                      const Text(
                        'Share these credentials with the company admin so they can sign in.',
                        style: TextStyle(color: AppColors.cardLabel, fontSize: 13),
                      ),
                    ] else ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Launch code',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.cardLabel,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        code.code,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Client setup link',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.cardLabel,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        setupUrl,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 20),
                    if (credentialsText != null)
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: credentialsText.trim()));
                          Navigator.pop(dialogContext);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Admin credentials copied')),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Copy credentials'),
                      ),
                    if (!code.setupComplete) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: code.code));
                          Navigator.pop(dialogContext);
                        },
                        icon: const Icon(Icons.vpn_key_rounded, size: 18),
                        label: const Text('Copy code'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: setupUrl));
                          Navigator.pop(dialogContext);
                        },
                        icon: const Icon(Icons.link_rounded, size: 18),
                        label: const Text('Copy link'),
                      ),
                    ],
                    if (code.companyId != null) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          context.push(
                            AppRoutes.tricoreCompanyDetail.replaceAll(':id', code.companyId!),
                          );
                        },
                        icon: const Icon(Icons.apartment_rounded, size: 18),
                        label: const Text('View company'),
                      ),
                    ],
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = context.bottomNavPadding;
    final horizontal = context.pagePadding.left;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _loading
          ? ListView(
              padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, bottomPad),
              children: const [
                SkeletonLoader(height: 28, width: 160),
                SizedBox(height: 16),
                SkeletonLoader(height: 180, width: double.infinity, borderRadius: 20),
              ],
            )
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.secondary,
              child: ListView(
                padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, bottomPad),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Text(
                    'Launch codes',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Each code lets one company spin up its own branded order app.',
                    style: TextStyle(color: AppColors.cardLabel),
                  ),
                  const SizedBox(height: 20),
                  AppCard(
                    variant: AppCardVariant.light,
                    borderRadius: AppRadius.lg,
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionLabel('New launch code'),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _companyNameController,
                          decoration: const InputDecoration(
                            labelText: 'Company name',
                            hintText: 'e.g. Himalayan Foods Pvt Ltd',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _restaurantController,
                          decoration: const InputDecoration(
                            labelText: 'First order location name',
                            hintText: 'e.g. Himalayan Foods Thamel',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _firstNameController,
                          decoration: const InputDecoration(
                            labelText: 'Admin first name',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _lastNameController,
                          decoration: const InputDecoration(
                            labelText: 'Admin last name (optional)',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Admin email',
                            hintText: 'admin@company.com',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Admin password',
                            hintText: 'Minimum 6 characters',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _expiresController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Expires in days (optional)',
                          ),
                        ),
                        const SizedBox(height: 16),
                        PrimaryButton(
                          label: 'Add company & create admin',
                          icon: Icons.person_add_rounded,
                          isLoading: _creating,
                          onPressed: _creating ? null : _createCode,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SectionLabel('All launch codes'),
                  const SizedBox(height: 12),
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: AppColors.error))
                  else if (_codes.isEmpty)
                    const AppCard(
                      variant: AppCardVariant.light,
                      borderRadius: AppRadius.lg,
                      child: Text('No launch codes yet.'),
                    )
                  else
                    ..._codes.map((code) {
                      final status = code.isUsed
                          ? 'USED'
                          : code.isExpired
                              ? 'EXPIRED'
                              : 'AVAILABLE';
                      return Padding(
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
                                      code.code,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 18,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                  StatusBadge(status: status),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                code.companyName,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Created ${DateFormat('MMM d, yyyy').format(code.createdAt.toLocal())}'
                                '${code.expiresAt != null ? ' • Expires ${DateFormat('MMM d').format(code.expiresAt!.toLocal())}' : ''}',
                                style: const TextStyle(
                                  color: AppColors.cardLabel,
                                  fontSize: 12,
                                ),
                              ),
                              if (code.isUsed) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Used by ${code.usedByEmail ?? 'unknown'}'
                                  '${code.companyNameUsed != null ? ' → ${code.companyNameUsed}' : ''}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                              if (!code.isUsed) ...[
                                const SizedBox(height: 10),
                                TextButton.icon(
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: code.code));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Code copied')),
                                    );
                                  },
                                  icon: const Icon(Icons.copy_rounded, size: 18),
                                  label: const Text('Copy code'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
