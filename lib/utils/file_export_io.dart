import 'dart:io';
import 'dart:typed_data';

Future<String> savePdfBytes(Uint8List bytes, String fileName) async {
  final dir = Directory.systemTemp;
  final sep = Platform.pathSeparator;
  final file = File('${dir.path}$sep$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
