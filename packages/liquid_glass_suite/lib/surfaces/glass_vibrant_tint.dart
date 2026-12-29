import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';

import '../theme/glass_theme.dart';

/// Applies Apple iOS 27.2 Liquid Glass vibrancy to icons, labels, or filled
/// rounded-rect pills over an already-rendered glass surface.
///
/// On live glass (`enabled && !reduceTransparency && color.a >= 0.999`), the
/// default constructor samples composited pixels directly beneath [child]
/// through an **un-grouped** [BackdropFilterLayer] with a fitted 4x5
/// [ColorFilter.matrix] and clips the result to the child's alpha mask via
/// [BlendMode.dstIn] (falling back to a [ColorFilterLayer] tinted with [color]
/// if [child] requires its own compositing layer, so `PaintingContext` never
/// leaves an unbalanced `saveLayer`).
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

  /// Computes the 4x5 color matrix reproducing Apple iOS 27.2 dark and light
  /// Liquid Glass vibrancy for [color] and [brightness].
  @visibleForTesting
  static List<double> colorMatrixFor(Color color, Brightness brightness) {
    if (brightness == Brightness.dark) {
      const k = 0.596;
      final sum = color.r + color.g + color.b;
      final wR = sum > 0.001 ? k * color.r / sum : 0.0;
      final wG = sum > 0.001 ? k * color.g / sum : 0.0;
      final wB = sum > 0.001 ? k * color.b / sum : 0.0;
      return <double>[
        wR,
        wG,
        wB,
        0,
        color.r * 255.0,
        wR,
        wG,
        wB,
        0,
        color.g * 255.0,
        wR,
        wG,
        wB,
        0,
        color.b * 255.0,
        0,
        0,
        0,
        1,
        0,
      ];
    }

    const k = 0.36;
    final cr = 1.0 - color.r;
    final cg = 1.0 - color.g;
    final cb = 1.0 - color.b;
    final csum = cr + cg + cb;
    final effectiveK = csum > 0.001 ? k : 0.0;
    final wR = csum > 0.001 ? k * cr / csum : 0.0;
    final wG = csum > 0.001 ? k * cg / csum : 0.0;
    final wB = csum > 0.001 ? k * cb / csum : 0.0;
    final sr = 0.5 + 0.5 * color.r;
    final sg = 0.5 + 0.5 * color.g;
    final sb = 0.5 + 0.5 * color.b;
    return <double>[
      sr * wR,
      sr * wG,
      sr * wB,
      0,
      (color.r - sr * effectiveK) * 255.0,
      sg * wR,
      sg * wG,
      sg * wB,
      0,
      (color.g - sg * effectiveK) * 255.0,
      sb * wR,
      sb * wG,
      sb * wB,
      0,
      (color.b - sb * effectiveK) * 255.0,
      0,
      0,
      0,
      1,
      0,
    ];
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
