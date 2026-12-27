import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'golden_comparator.dart';

Uint8List _filledCanvas(
  int width,
  int height, {
  int r = 255,
  int g = 255,
  int b = 255,
  int a = 255,
}) {
  final buffer = Uint8List(width * height * 4);
  for (var i = 0; i < buffer.length; i += 4) {
    buffer[i] = r;
    buffer[i + 1] = g;
    buffer[i + 2] = b;
    buffer[i + 3] = a;
  }
  return buffer;
}

void _fillRect(
  Uint8List rgba,
  int width,
  int left,
  int top,
  int rectWidth,
  int rectHeight, {
  required int r,
  required int g,
  required int b,
  int a = 255,
}) {
  for (var y = top; y < top + rectHeight; y++) {
    for (var x = left; x < left + rectWidth; x++) {
      final i = (y * width + x) * 4;
      rgba[i] = r;
      rgba[i + 1] = g;
      rgba[i + 2] = b;
      rgba[i + 3] = a;
    }
  }
}

void _setPixel(
  Uint8List rgba,
  int width,
  int x,
  int y, {
  required int r,
  required int g,
  required int b,
  int a = 255,
}) {
  final i = (y * width + x) * 4;
  rgba[i] = r;
  rgba[i + 1] = g;
  rgba[i + 2] = b;
  rgba[i + 3] = a;
}

TolerantGoldenFileComparator _comparator({int spatialRadius = 1}) {
  return TolerantGoldenFileComparator(
    Uri.file('${Directory.current.path}/test/golden_comparator_test.dart'),
    spatialRadius: spatialRadius,
  );
}

void main() {
  const size = 20;

  test('identical buffers report zero changed pixels', () {
    final master = _filledCanvas(size, size);
    _fillRect(master, size, 5, 5, 10, 10, r: 0, g: 0, b: 0);
    final actual = Uint8List.fromList(master);

    final metrics = _comparator().evaluateRgba(actual, master, size, size);

    expect(metrics.changedPixels, 0);
    expect(metrics.diffRatio, 0.0);
    expect(metrics.totalPixels, size * size);
  });

  test('absorbs 1px emboldening expansion with spatialRadius=1 only', () {
    final master = _filledCanvas(size, size);
    _fillRect(master, size, 5, 5, 10, 10, r: 0, g: 0, b: 0);

    final actual = _filledCanvas(size, size);
    _fillRect(actual, size, 4, 4, 12, 12, r: 0, g: 0, b: 0);

    final tolerant = _comparator(spatialRadius: 1)
        .evaluateRgba(actual, master, size, size);
    final strict = _comparator(spatialRadius: 0)
        .evaluateRgba(actual, master, size, size);

    expect(tolerant.changedPixels, 0);
    expect(strict.changedPixels, greaterThan(0));
  });

  test('absorbs anti-aliased boundary pixels on high-contrast edges', () {
    final master = _filledCanvas(size, size);
    _fillRect(master, size, 5, 5, 10, 10, r: 0, g: 0, b: 0);

    final actual = Uint8List.fromList(master);
    for (var x = 5; x < 15; x++) {
      _setPixel(actual, size, x, 4, r: 128, g: 128, b: 128);
      _setPixel(actual, size, x, 15, r: 96, g: 96, b: 96);
    }
    for (var y = 5; y < 15; y++) {
      _setPixel(actual, size, 4, y, r: 180, g: 180, b: 180);
      _setPixel(actual, size, 15, y, r: 64, g: 64, b: 64);
    }

    final metrics = _comparator(spatialRadius: 1)
        .evaluateRgba(actual, master, size, size);

    expect(metrics.changedPixels, 0);
  });

  test('fails on solid-region color or theme regressions', () {
    final master = _filledCanvas(size, size, r: 220, g: 220, b: 220);
    final actual = _filledCanvas(size, size, r: 220, g: 220, b: 220);
    _fillRect(actual, size, 6, 6, 8, 8, r: 180, g: 180, b: 180);

    final metrics = _comparator(spatialRadius: 1)
        .evaluateRgba(actual, master, size, size);

    expect(metrics.changedPixels, greaterThan(0));
    expect(metrics.diffRatio, greaterThan(0.005));
    expect(metrics.maxDelta, 40);
  });

  test('fails on layout shifts larger than spatialRadius', () {
    final master = _filledCanvas(size, size);
    _fillRect(master, size, 3, 5, 10, 10, r: 0, g: 0, b: 0);

    final actual = _filledCanvas(size, size);
    _fillRect(actual, size, 6, 5, 10, 10, r: 0, g: 0, b: 0);

    final metrics = _comparator(spatialRadius: 1)
        .evaluateRgba(actual, master, size, size);

    expect(metrics.changedPixels, greaterThan(0));
  });
}
