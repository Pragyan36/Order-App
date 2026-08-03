import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/cubits/app_cubits.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/router/app_router.dart';
import '../../../customer/presentation/widgets/table_party_picker.dart';
import '../../../../core/utils/restaurant_bootstrap.dart';
import '../../../../core/utils/table_status_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class QrScanPage extends StatefulWidget {
  const QrScanPage({super.key});

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> {
  final _tableRepository = getIt<TableRepository>();
  final _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  bool _processing = false;
  bool _useManual = false;
  bool _loadingRestaurant = true;
  bool _tablesLoading = false;
  String? _error;
  String? _selectedTableId;
  RestaurantTableOverview? _tablesOverview;

  @override
  void initState() {
    super.initState();
    _bootstrapRestaurant();
  }

  Future<void> _bootstrapRestaurant() async {
    try {
      await ensureDefaultRestaurant(context.read<SessionCubit>());
    } finally {
      if (mounted) setState(() => _loadingRestaurant = false);
    }
  }

  Future<void> _loadAvailableTables() async {
    final restaurant = context.read<SessionCubit>().state.restaurant;
    if (restaurant == null) return;

    setState(() => _tablesLoading = true);
    try {
      final overview =
          await _tableRepository.getPublicTableOverview(restaurant.id);
      if (mounted) {
        setState(() {
          _tablesOverview = overview;
          _tablesLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _tablesLoading = false);
    }
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _handleQrCode(String qrCode) async {
    if (_processing) return;
    final session = context.read<SessionCubit>();
    final currentUserId = context.read<AuthBloc>().state.currentUserId;
    setState(() {
      _processing = true;
      _error = null;
    });

    try {
      final table = await _tableRepository.getTableByQr(qrCode.trim());
      if (!mounted) return;

      TablePartyModel? party = table.selectedParty;
      if (table.requiresPartySelection && party == null) {
        party = await showTablePartyPicker(context, table: table);
        if (party == null) {
          if (mounted) setState(() => _processing = false);
          return;
        }
      }

      if (!mounted) return;
      session.setTable(
        table,
        party: party,
        currentUserId: currentUserId,
      );
      context.go(AppRoutes.home);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Could not find that table. Pick an available seat below.';
          _processing = false;
        });
      }
    }
  }

  Future<void> _confirmManualSelection() async {
    final tables = _availableTables();
    final selected = tables.where((t) => t.id == _selectedTableId).firstOrNull;
    if (selected == null) {
      setState(() => _error = 'Please select an available seat');
      return;
    }
    await _handleQrCode(selected.qrCode);
  }

  List<TableSummaryModel> _availableTables() {
    final sessionTableId = context.read<SessionCubit>().state.table?.id;
    return (_tablesOverview?.tables ?? [])
        .where(
          (table) =>
              table.status == TableStatus.available ||
              table.id == sessionTableId,
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = context.watch<SessionCubit>().state.restaurant;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Table QR'),
        automaticallyImplyLeading: false,
      ),
      body: _loadingRestaurant
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (restaurant != null)
                    AppCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: const Icon(
                              Icons.restaurant,
                              color: AppColors.secondary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  restaurant.name,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  _useManual
                                      ? 'Choose an open seat to start ordering'
                                      : 'Scan the QR code on your table',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Scan'),
                        icon: Icon(Icons.qr_code_scanner),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text('Pick seat'),
                        icon: Icon(Icons.event_seat_outlined),
                      ),
                    ],
                    selected: {_useManual},
                    onSelectionChanged: (value) {
                      setState(() {
                        _useManual = value.first;
                        _error = null;
                        _selectedTableId = null;
                      });
                      if (value.first) _loadAvailableTables();
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_useManual) _buildManualEntry() else _buildScanner(),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (_processing) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildScanner() {
    return AppCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: AspectRatio(
          aspectRatio: 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                controller: _scannerController,
                onDetect: (capture) {
                  final barcodes = capture.barcodes;
                  for (final barcode in barcodes) {
                    final value = barcode.rawValue;
                    if (value != null && value.isNotEmpty) {
                      _handleQrCode(value);
                      break;
                    }
                  }
                },
              ),
              Center(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.secondary, width: 3),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                ),
              ),
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: const Text(
                    'Align the QR code within the frame',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildManualEntry() {
    if (_tablesLoading) {
      return const AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SkeletonLoader(height: 18, width: 180),
            SizedBox(height: AppSpacing.md),
            SkeletonLoader(height: 56, width: double.infinity),
            SizedBox(height: AppSpacing.sm),
            SkeletonLoader(height: 56, width: double.infinity),
          ],
        ),
      );
    }

    final available = _availableTables();

    if (available.isEmpty) {
      return EmptyState(
        icon: Icons.event_seat_outlined,
        title: 'No seats available',
        subtitle: 'All tables are currently in use. Try again shortly.',
        action: OutlinedButton.icon(
          onPressed: _loadAvailableTables,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Refresh'),
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Available seats',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${available.length} open · tap your table to select',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: available.map((table) {
              final selected = _selectedTableId == table.id;
              final color = tableStatusColor(table.status);
              return InkWell(
                onTap: _processing
                    ? null
                    : () => setState(() {
                          _selectedTableId = table.id;
                          _error = null;
                        }),
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 108,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withValues(alpha: 0.14)
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: selected ? color : AppColors.border,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.table_restaurant_rounded,
                        color: selected ? color : AppColors.textMuted,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Table ${table.number}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${table.capacity} seats',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            onPressed: _processing || _selectedTableId == null
                ? null
                : _confirmManualSelection,
            child: const Text('Continue to Menu'),
          ),
        ],
      ),
    );
  }
}
