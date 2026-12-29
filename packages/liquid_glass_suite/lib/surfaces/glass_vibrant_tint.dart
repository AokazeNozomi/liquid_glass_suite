import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';

import '../theme/glass_theme.dart';

/// Applies Apple iOS 27.2 Liquid Glass vibrancy to icons, labels, or filled
/// rounded-rect pills over an already-rendered glass surface.
///
/// On live glass (`enabled && !reduceTransparency && color.a >= 0.999`), the
/// default constructor samples composited pixels directly beneath [child]
/// through an **un-grouped** [BackdropFilterLayer] with the exact 4x5
/// [ColorFilter.matrix] from Apple's iOS 27.2 `DesignLibrary`
/// `resolveAdaptiveColor` implementation and clips the result to the child's
/// alpha mask via [BlendMode.dstIn] (falling back to a [ColorFilterLayer]
/// tinted with [color] if [child] requires its own compositing layer, so
/// `PaintingContext` never leaves an unbalanced `saveLayer`).
///
/// Under Reduce Transparency, when [enabled] is `false`, or when [color] is
/// translucent, the default constructor falls back to [IconTheme.merge] and
/// [DefaultTextStyle.merge] with zero [BackdropFilterLayer] layers. For solid
/// rounded-rect pills and shapes that do not consume `IconTheme` or
/// `DefaultTextStyle`, use [GlassVibrantTint.fill].
class GlassVibrantTint extends StatelessWidget {
  const GlassVibrantTint({
    super.key,
    required this.color,
    required Widget this.child,
    this.brightness,
    this.enabled = true,
  }) : borderRadius = BorderRadius.zero,
       _isFill = false;

  /// Creates a solid rounded-rect vibrant fill pill over live glass that
  /// cleanly falls back to a [DecoratedBox] filled with [color] under Reduce
  /// Transparency, when disabled, or when [color] is translucent.
  const GlassVibrantTint.fill({
    super.key,
    required this.color,
    this.borderRadius = BorderRadius.zero,
    this.brightness,
    this.enabled = true,
  }) : child = null,
       _isFill = true;

  /// Canonical accent or tint color (typically `GlassColors.accent`).
  final Color color;

  /// Foreground glyph or text child to tint with live vibrancy (null for
  /// [GlassVibrantTint.fill]).
  final Widget? child;

  /// Corner radius applied to [GlassVibrantTint.fill].
  final BorderRadiusGeometry borderRadius;

  /// Optional brightness override; defaults to [GlassTheme.brightnessOf].
  final Brightness? brightness;

  /// Enables live backdrop vibrancy filtering when Reduce Transparency is off
  /// and [color] is opaque.
  final bool enabled;

  final bool _isFill;

  /// Computes the exact 4x5 color matrix matching Apple's iOS 27.2
  /// `DesignLibrary.GlassMaterialProvider.ResolvedStyleProvider.resolveAdaptiveColor`
  /// `vibrantColorMatrix` implementation for [color] and [brightness].
  @visibleForTesting
  static List<double> colorMatrixFor(Color color, Brightness brightness) {
    final r = color.r;
    final g = color.g;
    final b = color.b;
    final a = color.a;
    final maxC = math.max(r, math.max(g, b));
    final minC = math.min(r, math.min(g, b));

    // Monochrome / achromatic branch (identical in Light and Dark):
    // white -> diag(0.31250) + 0.93750, black -> diag(0.31250) - 0.25000.
    if (maxC - minC < 1e-6) {
      final l = 0.5 * (maxC + minC);
      final denom = (0.8 + 0.2 * l) * (1.0 - 0.2 * l);
      final s = 0.25 / denom;
      final bias = ((0.95 * l - 0.2) / denom) * 255.0;
      return <double>[
        s,
        0.0,
        0.0,
        0.0,
        bias,
        0.0,
        s,
        0.0,
        0.0,
        bias,
        0.0,
        0.0,
        s,
        0.0,
        bias,
        0.0,
        0.0,
        0.0,
        a,
        0.0,
      ];
    }

    final isDark = brightness == Brightness.dark;
    final sat = maxC > 0.0 ? (maxC - minC) / maxC : 0.0;
    final invSat = 1.0 - sat;
    final grayOffset = isDark ? 0.0 : 0.5;
    final rgb = <double>[r, g, b];

    final List<double> chroma;
    if (isDark) {
      final norm2 = r * r + g * g + b * b;
      if (norm2 <= 1e-6) {
        chroma = const <double>[
          -1.0, 0.0, 0.0, 1.0, //
          0.0, -1.0, 0.0, 1.0, //
          0.0, 0.0, -1.0, 1.0, //
        ];
      } else {
        final k = 0.5 / norm2;
        chroma = <double>[
          r * k, g * k, b * k, r, //
          r * k, g * k, b * k, g, //
          r * k, g * k, b * k, b, //
        ];
      }
    } else {
      final dr = 1.0 - r;
      final dg = 1.0 - g;
      final db = 1.0 - b;
      final norm2 = dr * dr + dg * dg + db * db;
      final sumD = dr + dg + db;
      if (norm2 <= 1e-6) {
        chroma = const <double>[
          -1.0, 0.0, 0.0, 1.0, //
          0.0, -1.0, 0.0, 1.0, //
          0.0, 0.0, -1.0, 1.0, //
        ];
      } else {
        final inv = 0.3 / norm2;
        final rsR = (0.5 + 0.5 * r) * inv;
        final rsG = (0.5 + 0.5 * g) * inv;
        final rsB = (0.5 + 0.5 * b) * inv;
        chroma = <double>[
          dr * rsR, dg * rsR, db * rsR, r - sumD * rsR, //
          dr * rsG, dg * rsG, db * rsG, g - sumD * rsG, //
          dr * rsB, dg * rsB, db * rsB, b - sumD * rsB, //
        ];
      }
    }

    final result = List<double>.filled(20, 0.0);
    for (var row = 0; row < 3; row++) {
      final dst = row * 5;
      final src = row * 4;
      for (var col = 0; col < 3; col++) {
        final mGray = row == col ? 0.5 : 0.0;
        result[dst + col] = invSat * mGray + sat * chroma[src + col];
      }
      final grayBias = rgb[row] - grayOffset;
      result[dst + 4] = (invSat * grayBias + sat * chroma[src + 3]) * 255.0;
    }
    result[18] = a;
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveBrightness = brightness ?? GlassTheme.brightnessOf(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final useLiveBackdrop = enabled && !reduceTransparency && color.a >= 0.999;

    if (_isFill) {
      if (!useLiveBackdrop) {
        return DecoratedBox(
          decoration: BoxDecoration(color: color, borderRadius: borderRadius),
        );
      }
      return ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ColorFilter.matrix(
            colorMatrixFor(color, effectiveBrightness),
          ),
          child: const SizedBox.expand(),
        ),
      );
    }

    if (!useLiveBackdrop) {
      return IconTheme.merge(
        data: IconThemeData(color: color),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: color),
          child: child!,
        ),
      );
    }

    return _VibrantMask(
      filter: ColorFilter.matrix(colorMatrixFor(color, effectiveBrightness)),
      fallbackColor: color,
      child: IconTheme.merge(
        data: const IconThemeData(color: CupertinoColors.white),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: CupertinoColors.white),
          child: child!,
        ),
      ),
    );
  }
}

class _VibrantMask extends SingleChildRenderObjectWidget {
  const _VibrantMask({
    required this.filter,
    required this.fallbackColor,
    required super.child,
  });

  final ColorFilter filter;
  final Color fallbackColor;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderVibrantMask(filter: filter, fallbackColor: fallbackColor);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderVibrantMask renderObject,
  ) {
    renderObject
      ..filter = filter
      ..fallbackColor = fallbackColor;
  }
}

class _RenderVibrantMask extends RenderProxyBox {
  _RenderVibrantMask({required this._filter, required this._fallbackColor});

  ColorFilter _filter;
  Color _fallbackColor;
  final LayerHandle<BackdropFilterLayer> _backdropLayer =
      LayerHandle<BackdropFilterLayer>();

  set filter(ColorFilter value) {
    if (_filter == value) return;
    _filter = value;
    markNeedsPaint();
  }

  set fallbackColor(Color value) {
    if (_fallbackColor == value) return;
    _fallbackColor = value;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void dispose() {
    _backdropLayer.layer = null;
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final currentChild = child;
    if (currentChild == null || size.isEmpty) {
      _backdropLayer.layer = null;
      layer = null;
      return;
    }

    if (currentChild.needsCompositing) {
      _backdropLayer.layer = null;
      layer = context.pushColorFilter(
        offset,
        ColorFilter.mode(_fallbackColor, BlendMode.srcIn),
        super.paint,
        oldLayer: layer is ColorFilterLayer ? layer! as ColorFilterLayer : null,
      );
      return;
    }

    final backdropLayer = _backdropLayer.layer ?? BackdropFilterLayer();
    backdropLayer
      ..filter = _filter
      ..blendMode = BlendMode.srcOver;
    _backdropLayer.layer = backdropLayer;

    layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      (PaintingContext clipContext, Offset clipOffset) {
        clipContext.pushLayer(backdropLayer, (
          PaintingContext filterContext,
          Offset filterOffset,
        ) {
          filterContext.canvas.saveLayer(
            filterOffset & size,
            Paint()..blendMode = BlendMode.dstIn,
          );
          filterContext.paintChild(currentChild, filterOffset);
          filterContext.canvas.restore();
        }, clipOffset);
      },
      clipBehavior: Clip.hardEdge,
      oldLayer: layer is ClipRectLayer ? layer! as ClipRectLayer : null,
    );
  }
}
