import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

void main() {
  tearDown(() => GlassRuntime.resetForTesting());

  group('GlassRuntime', () {
    test('resetForTesting updates backend state cleanly', () {
      GlassRuntime.resetForTesting(backend: GlassRenderBackend.nativeGpu);
      expect(GlassRuntime.backend, GlassRenderBackend.nativeGpu);
      expect(GlassRuntime.isNativeGpuReady, isTrue);
      expect(GlassRuntime.fallbackReason, isNull);

      GlassRuntime.resetForTesting(
        backend: GlassRenderBackend.fakeGlass,
        fallbackReason: 'Missing GPU bundle',
      );
      expect(GlassRuntime.backend, GlassRenderBackend.fakeGlass);
      expect(GlassRuntime.isNativeGpuReady, isFalse);
      expect(GlassRuntime.fallbackReason, 'Missing GPU bundle');
    });

    test('concurrent precache calls share one future and restore FlutterError.onError', () async {
      final originalOnError = FlutterError.onError;
      final f1 = GlassRuntime.precache();
      final f2 = GlassRuntime.precache();
      expect(identical(f1, f2), isTrue);
      await Future.wait([f1, f2]);
      expect(FlutterError.onError, same(originalOnError));
    });
  });
}
