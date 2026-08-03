import 'dart:typed_data';

class PickedXlsxFile {
  const PickedXlsxFile({
    required this.bytes,
    this.name,
  });

  final Uint8List bytes;
  final String? name;
}
