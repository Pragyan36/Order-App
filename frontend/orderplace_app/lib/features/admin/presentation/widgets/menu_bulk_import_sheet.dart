import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/utils/menu_excel_import.dart';
import '../../../../core/utils/xlsx_file_picker.dart';
import '../../../../core/widgets/ui_components.dart';

/// Import menu items from an Excel spreadsheet (.xlsx).
class MenuBulkImportSheet extends StatefulWidget {
  const MenuBulkImportSheet({
    super.key,
    required this.onImported,
    this.initialParseResult,
  });

  final VoidCallback onImported;
  final MenuExcelParseResult? initialParseResult;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onImported,
    MenuExcelParseResult? initialParseResult,
  }) {
    if (kIsWeb) {
      return showDialog<void>(
        context: context,
        barrierDismissible: !_hasImportPreview(initialParseResult),
        builder: (dialogContext) => Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.9,
            ),
            child: MenuBulkImportSheet(
              onImported: onImported,
              initialParseResult: initialParseResult,
            ),
          ),
        ),
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MenuBulkImportSheet(
        onImported: onImported,
        initialParseResult: initialParseResult,
      ),
    );
  }

  static bool _hasImportPreview(MenuExcelParseResult? result) {
    return result != null && result.fileError == null && result.rows.isNotEmpty;
  }

  @override
  State<MenuBulkImportSheet> createState() => _MenuBulkImportSheetState();
}

class _MenuBulkImportSheetState extends State<MenuBulkImportSheet> {
  final _repository = getIt<MenuRepository>();
  MenuExcelParseResult? _parseResult;
  bool _importing = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _parseResult = widget.initialParseResult;
  }

  List<MenuImportRow> get _validRows => _parseResult?.validRows ?? [];

  Future<void> _downloadTemplate() async {
    try {
      final bytes = MenuExcelImport.buildTemplateBytes();
      const filename = 'menu_import_template.xlsx';
      const mimeType =
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

      final file = XFile.fromData(
        bytes,
        name: filename,
        mimeType: mimeType,
      );

      if (kIsWeb) {
        await file.saveTo(filename);
      } else {
        await SharePlus.instance.share(
          ShareParams(
            files: [file],
            downloadFallbackEnabled: true,
          ),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Template ready to download')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            apiErrorMessage(e, fallback: 'Failed to create template'),
          ),
        ),
      );
    }
  }

  Future<void> _pickExcelFile() async {
    if (_importing) return;

    try {
      final picked = await pickXlsxFile();
      if (!mounted || picked == null) return;

      final extension = picked.name?.split('.').last.toLowerCase();
      if (extension != null && extension.isNotEmpty && extension != 'xlsx') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please choose an .xlsx Excel file'),
          ),
        );
        return;
      }

      setState(() {
        _parseResult = MenuExcelImport.parseBytes(picked.bytes);
        _statusMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            apiErrorMessage(e, fallback: 'Could not open file picker'),
          ),
        ),
      );
    }
  }

  Future<void> _importRows() async {
    final rows = _validRows;
    if (rows.isEmpty) return;

    setState(() {
      _importing = true;
      _statusMessage = null;
    });

    try {
      final result = await _repository.bulkCreateMenuItems(
        rows.map((row) => row.toJson()).toList(),
      );
      if (!mounted) return;

      setState(() {
        _importing = false;
        _statusMessage = result.failed == 0
            ? '${result.created} item(s) imported'
            : '${result.created} imported, ${result.failed} failed';
      });

      if (result.created > 0) {
        widget.onImported();
      }

      if (result.errors.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Import issues'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: result.errors
                    .map(
                      (error) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('Row ${error.row}: ${error.message}'),
                      ),
                    )
                    .toList(),
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      } else if (result.created > 0) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${result.created} menu item(s) imported')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _importing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            apiErrorMessage(e, fallback: 'Bulk import failed'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final parseResult = _parseResult;
    final invalidRows = parseResult?.invalidRows ?? [];

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: kIsWeb
          ? _buildSheetBody(context, parseResult, invalidRows)
          : Container(
              margin: const EdgeInsets.all(16),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.9,
              ),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: _buildSheetBody(context, parseResult, invalidRows),
            ),
    );
  }

  Widget _buildSheetBody(
    BuildContext context,
    MenuExcelParseResult? parseResult,
    List<MenuImportRow> invalidRows,
  ) {
    return Padding(
      padding: kIsWeb ? const EdgeInsets.fromLTRB(24, 12, 24, 24) : EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!kIsWeb)
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          if (!kIsWeb) const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bulk import from Excel',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (kIsWeb)
                IconButton(
                  onPressed: _importing ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
            const SizedBox(height: 8),
            Text(
              'Use an .xlsx file with columns: Category, Name, Price, '
              'Description, Image URL, Vegetarian (yes/no). '
              'New categories are created automatically.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _importing ? null : _downloadTemplate,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Template'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _importing ? null : _pickExcelFile,
                    icon: const Icon(Icons.upload_file_rounded, size: 18),
                    label: const Text('Choose file'),
                  ),
                ),
              ],
            ),
            if (parseResult?.fileError != null) ...[
              const SizedBox(height: 12),
              Text(
                parseResult!.fileError!,
                style: const TextStyle(color: AppColors.error),
              ),
            ],
            if (parseResult != null && parseResult.fileError == null) ...[
              const SizedBox(height: 16),
              Text(
                '${_validRows.length} ready · ${invalidRows.length} invalid',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 220,
                child: ListView.separated(
                  itemCount: parseResult.rows.length.clamp(0, 8),
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final row = parseResult.rows[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        row.name.isEmpty ? 'Row ${row.rowNumber}' : row.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: row.isValid
                              ? AppColors.textPrimary
                              : AppColors.error,
                        ),
                      ),
                      subtitle: Text(
                        row.error ??
                            '${row.category} · ${formatCurrency(row.price)}',
                      ),
                      trailing: row.isVegetarian
                          ? const Icon(
                              Icons.eco,
                              size: 18,
                              color: AppColors.success,
                            )
                          : null,
                    );
                  },
                ),
              ),
              if (parseResult.rows.length > 8)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '+ ${parseResult.rows.length - 8} more rows',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _statusMessage!,
                style: const TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Import ${_validRows.length} item(s)',
              isLoading: _importing,
              icon: Icons.cloud_upload_outlined,
              onPressed: _validRows.isEmpty || _importing ? null : _importRows,
            ),
        ],
      ),
    );
  }
}
