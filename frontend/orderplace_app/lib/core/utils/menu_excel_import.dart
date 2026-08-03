import 'dart:typed_data';

import 'package:excel/excel.dart';

class MenuImportRow {
  const MenuImportRow({
    required this.rowNumber,
    required this.category,
    required this.name,
    required this.price,
    this.description,
    this.image,
    this.isVegetarian = false,
    this.error,
  });

  final int rowNumber;
  final String category;
  final String name;
  final double price;
  final String? description;
  final String? image;
  final bool isVegetarian;
  final String? error;

  bool get isValid => error == null;

  Map<String, dynamic> toJson() => {
        'category': category,
        'name': name,
        'price': price,
        if (description != null && description!.isNotEmpty)
          'description': description,
        if (image != null && image!.isNotEmpty) 'image': image,
        'isVegetarian': isVegetarian,
      };
}

class MenuExcelParseResult {
  const MenuExcelParseResult({
    required this.rows,
    this.fileError,
  });

  final List<MenuImportRow> rows;
  final String? fileError;

  List<MenuImportRow> get validRows =>
      rows.where((row) => row.isValid).toList();

  List<MenuImportRow> get invalidRows =>
      rows.where((row) => !row.isValid).toList();
}

class BulkImportResult {
  const BulkImportResult({
    required this.created,
    required this.failed,
    required this.errors,
  });

  final int created;
  final int failed;
  final List<BulkImportError> errors;

  factory BulkImportResult.fromJson(Map<String, dynamic> json) =>
      BulkImportResult(
        created: json['created'] as int? ?? 0,
        failed: json['failed'] as int? ?? 0,
        errors: (json['errors'] as List<dynamic>?)
                ?.map(
                  (e) => BulkImportError.fromJson(e as Map<String, dynamic>),
                )
                .toList() ??
            [],
      );
}

class BulkImportError {
  const BulkImportError({required this.row, required this.message});

  final int row;
  final String message;

  factory BulkImportError.fromJson(Map<String, dynamic> json) =>
      BulkImportError(
        row: json['row'] as int? ?? 0,
        message: json['message'] as String? ?? 'Import failed',
      );
}

class MenuExcelImport {
  static const headers = [
    'Category',
    'Name',
    'Price',
    'Description',
    'Image URL',
    'Vegetarian',
  ];

  static Uint8List buildTemplateBytes() {
    final excel = Excel.createExcel();
    final sheet = excel[excel.getDefaultSheet()!];

    sheet.appendRow(headers.map(TextCellValue.new).toList());
    sheet.appendRow([
      TextCellValue('Starters'),
      TextCellValue('Paneer Tikka'),
      const DoubleCellValue(280),
      TextCellValue('Grilled cottage cheese with spices'),
      TextCellValue(''),
      TextCellValue('yes'),
    ]);
    sheet.appendRow([
      TextCellValue('Main Course'),
      TextCellValue('Butter Chicken'),
      const DoubleCellValue(420),
      TextCellValue('Creamy tomato curry'),
      TextCellValue(''),
      TextCellValue('no'),
    ]);

    final bytes = excel.encode();
    if (bytes == null) {
      throw StateError('Failed to generate Excel template');
    }
    return Uint8List.fromList(bytes);
  }

  static MenuExcelParseResult parseBytes(Uint8List bytes) {
    try {
      final excel = Excel.decodeBytes(bytes);
      if (excel.tables.isEmpty) {
        return const MenuExcelParseResult(
          rows: [],
          fileError: 'The spreadsheet has no sheets',
        );
      }

      final sheet = excel.tables.values.first;
      if (sheet.maxRows <= 1) {
        return const MenuExcelParseResult(
          rows: [],
          fileError: 'Add menu rows below the header row',
        );
      }

      final headerRow = sheet.rows.first;
      final columnIndex = _resolveColumns(headerRow);
      if (columnIndex.category == null ||
          columnIndex.name == null ||
          columnIndex.price == null) {
        return const MenuExcelParseResult(
          rows: [],
          fileError:
              'Missing required columns. Use: Category, Name, Price',
        );
      }

      final rows = <MenuImportRow>[];
      for (var i = 1; i < sheet.rows.length; i++) {
        final row = sheet.rows[i];
        if (_isEmptyRow(row)) continue;

        final rowNumber = i + 1;
        final category =
            _cellText(row, columnIndex.category!).trim();
        final name = _cellText(row, columnIndex.name!).trim();
        final priceText = _cellText(row, columnIndex.price!).trim();
        final description = columnIndex.description == null
            ? null
            : _cellText(row, columnIndex.description!).trim();
        final image = columnIndex.image == null
            ? null
            : _cellText(row, columnIndex.image!).trim();
        final vegetarianText = columnIndex.vegetarian == null
            ? ''
            : _cellText(row, columnIndex.vegetarian!).trim();

        String? error;
        if (category.isEmpty || name.isEmpty) {
          error = 'Category and name are required';
        }

        final price = double.tryParse(priceText.replaceAll(',', ''));
        if (error == null && (price == null || price < 0)) {
          error = 'Enter a valid price';
        }

        rows.add(
          MenuImportRow(
            rowNumber: rowNumber,
            category: category,
            name: name,
            price: price ?? 0,
            description: description?.isEmpty ?? true ? null : description,
            image: image?.isEmpty ?? true ? null : image,
            isVegetarian: _parseBool(vegetarianText),
            error: error,
          ),
        );
      }

      if (rows.isEmpty) {
        return const MenuExcelParseResult(
          rows: [],
          fileError: 'No menu rows found in the spreadsheet',
        );
      }

      return MenuExcelParseResult(rows: rows);
    } catch (_) {
      return const MenuExcelParseResult(
        rows: [],
        fileError: 'Could not read the Excel file. Use .xlsx format',
      );
    }
  }

  static bool _isEmptyRow(List<Data?> row) {
    for (var i = 0; i < row.length; i++) {
      if (_cellText(row, i).trim().isNotEmpty) return false;
    }
    return true;
  }

  static String _cellText(List<Data?> row, int index) {
    if (index < 0 || index >= row.length) return '';
    final cell = row[index];
    if (cell == null || cell.value == null) return '';

    final value = cell.value;
    if (value is TextCellValue) return value.value.text ?? '';
    if (value is IntCellValue) return value.value.toString();
    if (value is DoubleCellValue) {
      final number = value.value;
      if (number == number.roundToDouble()) {
        return number.toInt().toString();
      }
      return number.toString();
    }
    if (value is BoolCellValue) return value.value ? 'yes' : 'no';
    return value.toString();
  }

  static bool _parseBool(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized == 'yes' ||
        normalized == 'y' ||
        normalized == 'true' ||
        normalized == '1' ||
        normalized == 'veg' ||
        normalized == 'vegetarian';
  }

  static _ColumnIndex _resolveColumns(List<Data?> headerRow) {
    int? category;
    int? name;
    int? price;
    int? description;
    int? image;
    int? vegetarian;

    for (var i = 0; i < headerRow.length; i++) {
      final header = _cellText(headerRow, i).trim().toLowerCase();
      if (header.isEmpty) continue;

      if (_matches(header, const ['category', 'cat'])) {
        category = i;
      } else if (_matches(header, const ['name', 'item', 'dish', 'menu item'])) {
        name = i;
      } else if (_matches(header, const ['price', 'amount', 'cost'])) {
        price = i;
      } else if (_matches(header, const ['description', 'desc', 'details'])) {
        description = i;
      } else if (_matches(header, const ['image', 'image url', 'photo', 'url'])) {
        image = i;
      } else if (_matches(
        header,
        const ['vegetarian', 'veg', 'is vegetarian', 'is_vegetarian'],
      )) {
        vegetarian = i;
      }
    }

    return _ColumnIndex(
      category: category,
      name: name,
      price: price,
      description: description,
      image: image,
      vegetarian: vegetarian,
    );
  }

  static bool _matches(String header, List<String> options) {
    return options.any((option) => header == option || header.contains(option));
  }
}

class _ColumnIndex {
  const _ColumnIndex({
    this.category,
    this.name,
    this.price,
    this.description,
    this.image,
    this.vegetarian,
  });

  final int? category;
  final int? name;
  final int? price;
  final int? description;
  final int? image;
  final int? vegetarian;
}
