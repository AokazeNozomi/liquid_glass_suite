import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

/// Active rendering backend reported by [GlassRuntime].
enum GlassRenderBackend {
  /// Full Impeller + Flutter GPU shader refraction pipeline.
  nativeGpu,

  /// Shader-free or backdrop-filter fallback (`FakeGlass`).
  fakeGlass,
}

/// Tracks Liquid Glass precaching and truthful GPU backend availability.
abstract final class GlassRuntime {
  static GlassRenderBackend _backend = GlassRenderBackend.fakeGlass;
  static String? _fallbackReason;

  /// Currently detected rendering backend.
  static GlassRenderBackend get backend => _backend;

  /// Whether native Flutter GPU shader resources precached without error.
  static bool get isNativeGpuReady => _backend == GlassRenderBackend.nativeGpu;

  /// Human-readable reason when running on [GlassRenderBackend.fakeGlass],
  /// or `null` when native GPU rendering is ready.
  static String? get fallbackReason => _fallbackReason;

  /// Precaches `liquid_glass_renderer` shaders and records whether the native
  /// Flutter GPU geometry bundle loaded cleanly.
  static Future<GlassRenderBackend> precache() async {
    if (kIsWeb) {
      _backend = GlassRenderBackend.fakeGlass;
      _fallbackReason = 'Web platform uses FakeGlass';
      await LiquidGlass.precache();
      return _backend;
    }

    if (!ui.ImageFilter.isShaderFilterSupported) {
      _backend = GlassRenderBackend.fakeGlass;
      _fallbackReason = 'Impeller shader filters are unavailable';
      await LiquidGlass.precache();
      return _backend;
    }

    final previousOnError = FlutterError.onError;
    FlutterErrorDetails? rendererError;
    FlutterError.onError = (details) {
      if (rendererError == null &&
          details.library == 'liquid_glass_renderer') {
        rendererError = details;
      }
      previousOnError?.call(details);
    };

    try {
      await LiquidGlass.precache();
    } finally {
      FlutterError.onError = previousOnError;
    }

    if (rendererError != null) {
      _backend = GlassRenderBackend.fakeGlass;
      _fallbackReason = rendererError!.exceptionAsString();
    } else {
      _backend = GlassRenderBackend.nativeGpu;
      _fallbackReason = null;
    }
    return _backend;
  }

  /// Overrides runtime state for deterministic widget and unit tests.
  @visibleForTesting
  static void resetForTesting({
    GlassRenderBackend backend = GlassRenderBackend.fakeGlass,
    String? fallbackReason,
  }) {
    _backend = backend;
    _fallbackReason = fallbackReason;
  }
}
