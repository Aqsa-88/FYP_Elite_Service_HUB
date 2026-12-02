import 'dart:typed_data';

Future<String> savePdfBytes(Uint8List bytes, String fileName) async {
  return 'Prepared ${bytes.length} PDF bytes ($fileName)';
}
