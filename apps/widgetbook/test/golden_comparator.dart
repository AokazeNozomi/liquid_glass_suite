import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Cross-OS tolerant golden comparator using pure `dart:ui` RGBA decoding.
///
/// Absorbs small Skia gradient/blur rounding and anti-aliasing differences
/// between ARM64 macOS and x86_64 Linux CI runners while still failing on real
/// layout, contrast, or styling regressions.
class TolerantGoldenFileComparator extends LocalFileComparator {
  TolerantGoldenFileComparator(
    super.testFile, {
    this.channelTolerance = 10,
    this.pixelDiffTolerance = 0.005,
  });

  /// Maximum allowed per-channel delta (`0–255`) before a pixel counts as
  /// changed.
  final int channelTolerance;

  /// Maximum allowed fraction of changed pixels (`0.005` = `0.5%`).
  final double pixelDiffTolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final masterBytes = Uint8List.fromList(await getGoldenBytes(golden));
    final actualImage = await _decode(imageBytes);
    final masterImage = await _decode(masterBytes);

    try {
      if (actualImage.width != masterImage.width ||
          actualImage.height != masterImage.height) {
        return await super.compare(imageBytes, golden);
      }

      final actualData = await actualImage.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final masterData = await masterImage.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (actualData == null || masterData == null) {
        return await super.compare(imageBytes, golden);
      }

      final actualRgba = actualData.buffer.asUint8List();
      final masterRgba = masterData.buffer.asUint8List();
      final totalPixels = actualImage.width * actualImage.height;
      var changedPixels = 0;
      var maxDelta = 0;

      for (var i = 0; i < actualRgba.length; i += 4) {
        final dr = (actualRgba[i] - masterRgba[i]).abs();
        final dg = (actualRgba[i + 1] - masterRgba[i + 1]).abs();
        final db = (actualRgba[i + 2] - masterRgba[i + 2]).abs();
        final da = (actualRgba[i + 3] - masterRgba[i + 3]).abs();
        final pixelMax = math.max(math.max(dr, dg), math.max(db, da));
        if (pixelMax > maxDelta) {
          maxDelta = pixelMax;
        }
        if (pixelMax > channelTolerance) {
          changedPixels++;
        }
      }

      final diffRatio = totalPixels == 0 ? 0.0 : changedPixels / totalPixels;
      if (diffRatio <= pixelDiffTolerance) {
        return true;
      }

      final result = await GoldenFileComparator.compareLists(
        imageBytes,
        masterBytes,
      );
      await generateFailureOutput(result, golden, basedir);
      throw FlutterError(
        'Golden "$golden" failed tolerance check: '
        '$changedPixels/$totalPixels pixels '
        '(${(diffRatio * 100).toStringAsFixed(3)}%) exceeded '
        'channelTolerance=$channelTolerance (maxDelta=$maxDelta, '
        'pixelDiffTolerance=${(pixelDiffTolerance * 100).toStringAsFixed(2)}%).',
      );
    } finally {
      actualImage.dispose();
      masterImage.dispose();
    }
  }

  Future<ui.Image> _decode(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      final frame = await codec.getNextFrame();
      return frame.image;
    } finally {
      codec.dispose();
    }
  }
}
