import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Shared pill thumb that morphs from a resting opaque or backdrop-filtered
/// surface into a clear refractive lens during press and drag interactions.
///
/// Used by `GlassSwitch`, `GlassSlider`, `GlassSegmentedControl`, and
/// `GlassTabBar` so lens optics, [LiquidGlassCapture] scoping, high-contrast
/// outlines, and Reduce Transparency handling stay consistent in one place.
class GlassLensThumb extends StatelessWidget {
  const GlassLensThumb({
    super.key,
    required this.lensProgress,
    required this.shape,
    required this.restingColor,
    this.restingBlendMode,
    this.restingBackdropMatrix,
    this.restingBackdropBlurSigma = 0.0,
    this.restingShadows = const [],
    this.restingMinOpacity = 0.10,
    this.scaleX = 1.0,
    this.scaleY = 1.0,
    this.wrapInCapture = true,
  }) : assert(
         restingBackdropMatrix == null || restingBackdropMatrix.length == 20,
         'restingBackdropMatrix must contain 20 entries',
       );

  /// Exact 4x5 `colorMatrix` extracted from iOS 27.2 `_UITabSelectionView`
  /// in Dark Mode (`gaussianBlur(radius: 2)` + BT.709 saturation boost,
  /// darkening, and `-0.07` offset).
  static const List<double> ios27TabSelectionDarkMatrix = <double>[
    1.12980, -0.23610, -0.02370, 0.0, -0.07000 * 255.0, //
    -0.07010, 0.96400, -0.02380, 0.0, -0.07000 * 255.0, //
    -0.07020, -0.23600, 1.17620, 0.0, -0.07000 * 255.0, //
    0.0, 0.0, 0.0, 1.0, 0.0, //
  ];

  /// Exact 4x5 `colorMatrix` extracted from iOS 27.2 `_UITabSelectionView`
  /// in Light Mode (`gaussianBlur(radius: 2)` + slight darkening and `-0.20`
  /// offset).
  static const List<double> ios27TabSelectionLightMatrix = <double>[
    1.18510, -0.05020, -0.00500, 0.0, -0.20000 * 255.0, //
    -0.01490, 1.14990, -0.00510, 0.0, -0.20000 * 255.0, //
    -0.01490, -0.05000, 1.19490, 0.0, -0.20000 * 255.0, //
    0.0, 0.0, 0.0, 1.0, 0.0, //
  ];

  /// Transition progress from resting pill (`0.0`) to clear optical lens (`1.0`).
  final double lensProgress;

  /// Continuous pill silhouette shape.
  final LiquidShape shape;

  /// Fill color of the resting pill.
  final Color restingColor;

  /// Optional blend mode used when painting [restingColor] over live glass.
  ///
  /// Ignored under Reduce Transparency so opaque fallbacks stay standard.
  final BlendMode? restingBlendMode;

  /// Optional un-grouped 4x5 [ColorFilter.matrix] applied to the composited
  /// glass surface directly behind the resting pill (matching Apple's iOS 27.2
  /// `_UITabSelectionView`).
  ///
  /// Ignored under Reduce Transparency.
  final List<double>? restingBackdropMatrix;

  /// Optional Gaussian blur sigma composed ahead of [restingBackdropMatrix].
  final double restingBackdropBlurSigma;

  /// Drop shadow stack painted under the resting pill.
  final List<BoxShadow> restingShadows;

  /// Remaining opacity factor of [restingColor] (or backdrop filter strength)
  /// when [lensProgress] is `1.0`.
  final double restingMinOpacity;

  /// Horizontal scale applied around the thumb center.
  final double scaleX;

  /// Vertical scale applied around the thumb center.
  final double scaleY;

  /// Wraps the active glass lens layer in [LiquidGlassCapture] to limit
  /// Impeller backdrop readback to the thumb region.
  final bool wrapInCapture;

  static List<double> _lerpFromIdentity(List<double> target, double t) {
    final result = List<double>.filled(20, 0.0);
    for (var i = 0; i < 20; i++) {
      final identity = (i == 0 || i == 6 || i == 12 || i == 18) ? 1.0 : 0.0;
      result[i] = identity + (target[i] - identity) * t;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final brightness = GlassTheme.brightnessOf(context);
    final isDark = brightness == Brightness.dark;
    final theme = GlassTheme.of(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final highContrast = GlassTheme.highContrastOf(context);

    final clampedProgress = lensProgress.clamp(0.0, 1.0);
    final showGlassLens = !reduceTransparency && clampedProgress > 0.01;
    final alphaFactor = showGlassLens
        ? (1.0 - clampedProgress * (1.0 - restingMinOpacity)).clamp(0.0, 1.0)
        : 1.0;

    final borderSide = highContrast
        ? BorderSide(
            color: isDark ? const Color(0x66FFFFFF) : const Color(0x52000000),
            width: 1.0,
          )
        : BorderSide.none;

    final effectiveShape = highContrast
        ? shape.copyWith(side: borderSide)
        : shape;

    final effectiveFill = restingColor.withValues(
      alpha: restingColor.a * alphaFactor,
    );
    Widget thumb;
    if (restingBackdropMatrix != null && !reduceTransparency) {
      final matrix = _lerpFromIdentity(restingBackdropMatrix!, alphaFactor);
      final sigma = (restingBackdropBlurSigma * alphaFactor).clamp(
        0.0,
        double.infinity,
      );
      final ui.ImageFilter filter = sigma > 0.05
          ? ui.ImageFilter.compose(
              outer: ColorFilter.matrix(matrix),
              inner: ui.ImageFilter.blur(
                sigmaX: sigma,
                sigmaY: sigma,
                tileMode: TileMode.clamp,
              ),
            )
          : ColorFilter.matrix(matrix);
      thumb = ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: filter,
          child: highContrast
              ? DecoratedBox(decoration: ShapeDecoration(shape: effectiveShape))
              : const SizedBox.expand(),
        ),
      );
    } else if (restingBlendMode != null && !reduceTransparency) {
      thumb = CustomPaint(
        painter: _BlendedThumbPainter(
          shape: shape,
          fillColor: effectiveFill,
          blendMode: restingBlendMode!,
          borderSide: highContrast ? borderSide : null,
        ),
      );
    } else {
      thumb = DecoratedBox(
        decoration: ShapeDecoration(
          shape: effectiveShape,
          color: effectiveFill,
          shadows: [
            for (final shadow in restingShadows)
              shadow.copyWith(
                color: shadow.color.withValues(
                  alpha: shadow.color.a * alphaFactor,
                ),
              ),
          ],
        ),
      );
    }

    if (showGlassLens) {
      final lensSpec = GlassPresets.resolve(
        brightness: brightness,
        profile: theme.profile,
        role: GlassSurfaceRole.clearLens,
        tintAmount: theme.tintAmount,
        highContrast: highContrast,
      );
      Widget lensLayer = LiquidGlassVisibility(
        visibility: clampedProgress,
        child: LiquidGlass.withOwnLayer(
          shape: shape,
          settings: lensSpec.settings,
          appearance: lensSpec.appearance,
          shadows: lensSpec.shadows,
          fake: false,
          child: const SizedBox.expand(),
        ),
      );
      if (wrapInCapture) {
        lensLayer = LiquidGlassCapture(child: lensLayer);
      }
      thumb = Stack(fit: StackFit.expand, children: [thumb, lensLayer]);
    }

    if (scaleX != 1.0 || scaleY != 1.0) {
      thumb = Transform.scale(scaleX: scaleX, scaleY: scaleY, child: thumb);
    }

    return thumb;
  }
}

class _BlendedThumbPainter extends CustomPainter {
  const _BlendedThumbPainter({
    required this.shape,
    required this.fillColor,
    required this.blendMode,
    this.borderSide,
  });

  final LiquidShape shape;
  final Color fillColor;
  final BlendMode blendMode;
  final BorderSide? borderSide;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final path = shape.getOuterPath(Offset.zero & size);
    if (fillColor.a > 0.001) {
      canvas.drawPath(
        path,
        Paint()
          ..color = fillColor
          ..blendMode = blendMode,
      );
    }
    final side = borderSide;
    if (side != null && side.width > 0 && side.style != BorderStyle.none) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = side.width
          ..color = side.color,
      );
    }
  }

  @override
  bool shouldRepaint(_BlendedThumbPainter oldDelegate) =>
      shape != oldDelegate.shape ||
      fillColor != oldDelegate.fillColor ||
      blendMode != oldDelegate.blendMode ||
      borderSide != oldDelegate.borderSide;
}
