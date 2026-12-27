import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final outPath =
      Platform.environment['SNAPSHOT_OUT_DIR'] ?? '../../.visual_review/latest';
  final outDir = Directory(outPath);
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  await integrationDriver(
    onScreenshot:
        (String name, List<int> image, [Map<String, Object?>? args]) async {
          File('${outDir.path}/$name.png').writeAsBytesSync(image);
          return true;
        },
    responseDataCallback: (Map<String, dynamic>? data) async {
      final rawSnapshots = data?['snapshots'];
      if (rawSnapshots is Map) {
        for (final entry in rawSnapshots.entries) {
          final stem = entry.key.toString();
          final b64 = entry.value;
          if (b64 is String && b64.isNotEmpty) {
            File('${outDir.path}/$stem.png')
                .writeAsBytesSync(base64Decode(b64));
          }
        }
      }

      final metadata = data?['metadata'] is Map
          ? Map<String, Object?>.from(data!['metadata'] as Map)
          : <String, Object?>{};
      metadata['branch'] = _git(['rev-parse', '--abbrev-ref', 'HEAD']);
      metadata['commit'] = _git(['rev-parse', '--short', 'HEAD']);
      metadata['timestamp'] = DateTime.now().toUtc().toIso8601String();

      File(
        '${outDir.path}/manifest.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(metadata));
    },
  );
}

String _git(List<String> args) {
  try {
    final result = Process.runSync('git', args);
    if (result.exitCode == 0) {
      return result.stdout.toString().trim();
    }
  } catch (_) {}
  return 'unknown';
}
