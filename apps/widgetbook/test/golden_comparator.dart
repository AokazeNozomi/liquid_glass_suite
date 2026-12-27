import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pixel comparison summary produced by [TolerantGoldenFileComparator.evaluateRgba].
typedef GoldenDiffMetrics = ({
  int changedPixels,
  int totalPixels,
  double diffRatio,
  int maxDelta,
});

/// Cross-OS tolerant golden comparator using pure `dart:ui` RGBA decoding.
///
/// Absorbs small Skia gradient/blur rounding and 1-pixel edge anti-aliasing or
/// FreeType emboldening differences between ARM64 macOS and x86_64 Linux CI
/// runners while still failing on real layout, contrast, or styling
/// regressions.
class TolerantGoldenFileComparator extends LocalFileComparator {
  TolerantGoldenFileComparator(
    super.testFile, {
    this.channelTolerance = 10,
    this.pixelDiffTolerance = 0.005,
    this.spatialRadius = 1,
  }) : assert(spatialRadius >= 0);

  /// Maximum allowed per-channel delta (`0–255`) before a pixel counts as
  /// changed.
  final int channelTolerance;

  /// Maximum allowed fraction of changed pixels (`0.005` = `0.5%`).
  final double pixelDiffTolerance;

  /// Radius in pixels for matching high-contrast edge anti-aliasing or 1px
  /// glyph emboldening against the master image's local per-channel range.
  final int spatialRadius;

  /// Compares two raw RGBA buffers of dimensions [width] × [height] using
  /// [channelTolerance] and [spatialRadius].
  GoldenDiffMetrics evaluateRgba(
    Uint8List actualRgba,
    Uint8List masterRgba,
    int width,
    int height,
  ) {
    final totalPixels = width * height;
    var changedPixels = 0;
    var maxDelta = 0;

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = (y * width + x) * 4;
        final ar = actualRgba[i];
        final ag = actualRgba[i + 1];
        final ab = actualRgba[i + 2];
        final aa = actualRgba[i + 3];
        final dr = (ar - masterRgba[i]).abs();
        final dg = (ag - masterRgba[i + 1]).abs();
        final db = (ab - masterRgba[i + 2]).abs();
        final da = (aa - masterRgba[i + 3]).abs();
        final pixelMax = math.max(math.max(dr, dg), math.max(db, da));
        if (pixelMax <= channelTolerance) {
          continue;
        }
        if (spatialRadius > 0 &&
            _matchesNeighborhood(
              masterRgba,
              width,
              height,
              x,
              y,
              ar,
              ag,
              ab,
              aa,
            )) {
          continue;
        }
        changedPixels++;
        if (pixelMax > maxDelta) {
          maxDelta = pixelMax;
        }
      }
    }

    final diffRatio = totalPixels == 0 ? 0.0 : changedPixels / totalPixels;
    return (
      changedPixels: changedPixels,
      totalPixels: totalPixels,
      diffRatio: diffRatio,
      maxDelta: maxDelta,
    );
  }

  bool _matchesNeighborhood(
    Uint8List masterRgba,
    int width,
    int height,
    int x,
    int y,
    int ar,
    int ag,
    int ab,
    int aa,
  ) {
    final minX = math.max(0, x - spatialRadius);
    final maxX = math.min(width - 1, x + spatialRadius);
    final minY = math.max(0, y - spatialRadius);
    final maxY = math.min(height - 1, y + spatialRadius);

    var minR = 255;
    var maxR = 0;
    var minG = 255;
    var maxG = 0;
    var minB = 255;
    var maxB = 0;
    var minA = 255;
    var maxA = 0;

    for (var ny = minY; ny <= maxY; ny++) {
      final rowOffset = ny * width;
      for (var nx = minX; nx <= maxX; nx++) {
        final ni = (rowOffset + nx) * 4;
        final mr = masterRgba[ni];
        final mg = masterRgba[ni + 1];
        final mb = masterRgba[ni + 2];
        final ma = masterRgba[ni + 3];
        if (mr < minR) minR = mr;
        if (mr > maxR) maxR = mr;
        if (mg < minG) minG = mg;
        if (mg > maxG) maxG = mg;
        if (mb < minB) minB = mb;
        if (mb > maxB) maxB = mb;
        if (ma < minA) minA = ma;
        if (ma > maxA) maxA = ma;
      }
    }

    return ar >= minR - channelTolerance &&
        ar <= maxR + channelTolerance &&
        ag >= minG - channelTolerance &&
        ag <= maxG + channelTolerance &&
        ab >= minB - channelTolerance &&
        ab <= maxB + channelTolerance &&
        aa >= minA - channelTolerance &&
        aa <= maxA + channelTolerance;
  }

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
      final metrics = evaluateRgba(
        actualRgba,
        masterRgba,
        actualImage.width,
        actualImage.height,
      );
      if (metrics.diffRatio <= pixelDiffTolerance) {
        return true;
      }

      final result = await GoldenFileComparator.compareLists(
        imageBytes,
        masterBytes,
      );
      await generateFailureOutput(result, golden, basedir);
      throw FlutterError(
        'Golden "$golden" failed tolerance check: '
        '${metrics.changedPixels}/${metrics.totalPixels} pixels '
        '(${(metrics.diffRatio * 100).toStringAsFixed(3)}%) exceeded '
        'channelTolerance=$channelTolerance (spatialRadius=$spatialRadius, '
        'maxDelta=${metrics.maxDelta}, '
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
