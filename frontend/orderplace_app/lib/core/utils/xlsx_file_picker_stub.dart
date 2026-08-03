import 'package:file_picker/file_picker.dart';

import 'xlsx_file_picker_types.dart';

Future<PickedXlsxFile?> pickXlsxFile() async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['xlsx'],
    withData: true,
    allowMultiple: false,
    cancelUploadOnWindowBlur: false,
  );

  if (result == null || result.files.isEmpty) return null;

  final file = result.files.first;
  final bytes = file.bytes;
  if (bytes == null) return null;

  return PickedXlsxFile(
    bytes: bytes,
    name: file.name,
  );
}
