import 'dart:io';
import 'dart:typed_data';

/// Resolves a user-accessible export directory (Downloads -> Documents -> systemTemp).
Directory resolvePdfExportDirectory({Directory? overrideDir}) {
  if (overrideDir != null) return overrideDir;

  final candidates = <String>[
    if (Platform.isAndroid) '/storage/emulated/0/Download',
    if (Platform.environment['USERPROFILE'] != null) ...[
      '${Platform.environment['USERPROFILE']}${Platform.pathSeparator}Downloads',
      '${Platform.environment['USERPROFILE']}${Platform.pathSeparator}Documents',
    ],
    if (Platform.environment['HOME'] != null) ...[
      '${Platform.environment['HOME']}${Platform.pathSeparator}Downloads',
      '${Platform.environment['HOME']}${Platform.pathSeparator}Documents',
    ],
  ];

  for (final path in candidates) {
    try {
      final dir = Directory(path);
      if (dir.existsSync()) {
        return dir;
      }
    } catch (_) {
      // Scoped storage or permission-restricted directories fall through safely.
    }
  }
  return Directory.systemTemp;
}

/// Saves PDF bytes to Downloads/Documents (falling back to systemTemp if needed).
Future<String> savePdfBytes(
  Uint8List bytes,
  String fileName, {
  Directory? overrideDir,
}) async {
  final primaryDir = resolvePdfExportDirectory(overrideDir: overrideDir);
  final sep = Platform.pathSeparator;
  try {
    final file = File('${primaryDir.path}$sep$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  } catch (_) {
    final fallback = File('${Directory.systemTemp.path}$sep$fileName');
    await fallback.writeAsBytes(bytes, flush: true);
    return fallback.path;
  }
}
