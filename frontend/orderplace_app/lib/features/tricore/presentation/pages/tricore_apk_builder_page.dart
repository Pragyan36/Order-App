import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/ui_components.dart';

class TricoreApkBuilderPage extends StatefulWidget {
  const TricoreApkBuilderPage({super.key, this.initialCode});

  final String? initialCode;

  @override
  State<TricoreApkBuilderPage> createState() => _TricoreApkBuilderPageState();
}

class _TricoreApkBuilderPageState extends State<TricoreApkBuilderPage> {
  final _repository = getIt<PlatformRepository>();
  final _codeController = TextEditingController();

  ApkBuildPreview? _preview;
  ApkBuildResult? _lastBuild;
  String? _error;
  bool _checking = false;
  bool _building = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCode != null) {
      _codeController.text = widget.initialCode!;
      _checkCode();
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _checkCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;

    setState(() {
      _checking = true;
      _error = null;
      _lastBuild = null;
    });

    try {
      final preview = await _repository.getApkPreview(code);
      if (mounted) {
        setState(() {
          _preview = preview;
          _checking = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Could not read launch code');
          _preview = null;
          _checking = false;
        });
      }
    }
  }

  Future<void> _buildApk() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;

    setState(() {
      _building = true;
      _error = null;
    });

    try {
      final result = await _repository.buildApkByCode(code);
      final preview = await _repository.getApkPreview(code);
      if (mounted) {
        setState(() {
          _lastBuild = result;
          _preview = preview;
          _building = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'APK build failed');
          _building = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = context.bottomNavPadding;
    final horizontal = context.pagePadding.left;
    final preview = _preview;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, bottomPad),
        children: [
          Text(
            'Generate company APK',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Enter a launch code to build a separate Android app with its own name and package ID.',
            style: TextStyle(color: AppColors.cardLabel),
          ),
          const SizedBox(height: 20),
          AppCard(
            variant: AppCardVariant.light,
            borderRadius: AppRadius.lg,
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Launch code',
                    hintText: 'TRC-XXXX-XXXX',
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Check code',
                  icon: Icons.search_rounded,
                  isLoading: _checking,
                  onPressed: _checking ? null : _checkCode,
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            ErrorMessageBanner(message: _error!),
          ],
          if (preview != null) ...[
            const SizedBox(height: 24),
            const SectionLabel('App preview'),
            const SizedBox(height: 12),
            AppCard(
              variant: AppCardVariant.light,
              borderRadius: AppRadius.lg,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!preview.readyToBuild) ...[
                    Text(
                      preview.message ??
                          'This code is not ready for APK build yet.',
                      style: const TextStyle(color: AppColors.cardLabel),
                    ),
                    if (preview.suggestedAppName != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Planned app: ${preview.suggestedAppName}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ] else ...[
                    _InfoRow(label: 'Company', value: preview.companyName ?? '-'),
                    _InfoRow(label: 'App name', value: preview.appName ?? '-'),
                    _InfoRow(
                      label: 'Package ID',
                      value: preview.packageName ?? '-',
                    ),
                    _InfoRow(
                      label: 'Launch code',
                      value: preview.launchCode ?? '-',
                    ),
                    const SizedBox(height: 12),
                    StatusBadge(
                      status: preview.apkReady ? 'APK READY' : 'NOT BUILT',
                    ),
                    if (preview.apkBuiltAt != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Last built: ${preview.apkBuiltAt!.toLocal()}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.cardLabel,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: preview.apkReady ? 'Rebuild APK' : 'Generate APK',
                      icon: Icons.android_rounded,
                      isLoading: _building,
                      onPressed: _building ? null : _buildApk,
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (_lastBuild != null && preview?.companyId != null) ...[
            const SizedBox(height: 16),
            AppCard(
              variant: AppCardVariant.light,
              borderRadius: AppRadius.lg,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'APK generated',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_lastBuild!.appName} (${_lastBuild!.packageName})',
                    style: const TextStyle(color: AppColors.cardLabel),
                  ),
                  const SizedBox(height: 8),
                  Text('File: ${_lastBuild!.apkFileName}'),
                  const SizedBox(height: 12),
                  Text(
                    'Saved on server: backend/storage/apks/${_lastBuild!.apkFileName}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      final url = _repository.apkDownloadUrl(preview!.companyId!);
                      Clipboard.setData(ClipboardData(text: url));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Download URL copied')),
                      );
                    },
                    icon: const Icon(Icons.link_rounded, size: 18),
                    label: const Text('Copy download URL'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          const SectionLabel('How it works'),
          const SizedBox(height: 12),
          const AppCard(
            variant: AppCardVariant.light,
            borderRadius: AppRadius.lg,
            child: Text(
              '1. Generate a launch code (Launch codes page)\n'
              '2. Client redeems it to create their company order app\n'
              '3. Enter the same code here to build a unique APK\n'
              '4. Install that APK on devices — each company gets its own app icon and package',
            ),
          ),
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Manage launch codes',
            icon: Icons.vpn_key_rounded,
            onPressed: () => context.go(AppRoutes.tricoreCodes),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.cardLabel),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
