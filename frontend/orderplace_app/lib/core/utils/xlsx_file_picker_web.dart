import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart';

import 'xlsx_file_picker_types.dart';

Future<PickedXlsxFile?> pickXlsxFile() async {
  final completer = Completer<PickedXlsxFile?>();
  final input = document.createElement('input') as HTMLInputElement
    ..type = 'file'
    ..accept =
        '.xlsx,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    ..multiple = false
    ..style.display = 'none';

  var settled = false;

  void finish(PickedXlsxFile? value) {
    if (settled) return;
    settled = true;
    input.remove();
    if (!completer.isCompleted) {
      completer.complete(value);
    }
  }

  input.addEventListener(
    'change',
    ((Event event) {
      final files = input.files;
      if (files == null || files.length == 0) {
        finish(null);
        return;
      }

      final file = files.item(0);
      if (file == null) {
        finish(null);
        return;
      }

      final reader = FileReader();
      reader.addEventListener(
        'loadend',
        ((Event _) {
          final buffer = (reader.result as JSArrayBuffer?)?.toDart;
          if (buffer == null) {
            finish(null);
            return;
          }
          finish(
            PickedXlsxFile(
              bytes: buffer.asUint8List(),
              name: file.name,
            ),
          );
        }).toJS,
      );
      reader.addEventListener(
        'error',
        ((Event _) => finish(null)).toJS,
      );
      reader.readAsArrayBuffer(file);
    }).toJS,
  );

  document.body?.appendChild(input);
  input.click();

  Timer(const Duration(minutes: 2), () => finish(null));

  return completer.future;
}
