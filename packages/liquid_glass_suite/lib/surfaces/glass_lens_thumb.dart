import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Shared pill thumb that morphs from a resting opaque surface into a clear
/// refractive lens during press and drag interactions.
///
/// Used by `GlassSwitch`, `GlassSlider`, and `GlassSegmentedControl` so lens
/// optics, [LiquidGlassCapture] scoping, high-contrast outlines, and Reduce
/// Transparency handling stay consistent in one place.
class GlassLensThumb extends StatelessWidget {
  const GlassLensThumb({
    super.key,
    required this.lensProgress,
    required this.shape,
    required this.restingColor,
    this.restingShadows = const [],
    this.restingMinOpacity = 0.10,
    this.scaleX = 1.0,
    this.scaleY = 1.0,
    this.wrapInCapture = true,
  });

  /// Transition progress from resting pill (`0.0`) to clear optical lens (`1.0`).
  final double lensProgress;

  /// Continuous pill silhouette shape.
  final LiquidShape shape;

  /// Fill color of the resting pill.
  final Color restingColor;

  /// Drop shadow stack painted under the resting pill.
  final List<BoxShadow> restingShadows;

  /// Remaining opacity factor of [restingColor] when [lensProgress] is `1.0`.
  final double restingMinOpacity;

  /// Horizontal scale applied around the thumb center.
  final double scaleX;

  /// Vertical scale applied around the thumb center.
  final double scaleY;

  /// Wraps the active glass lens layer in [LiquidGlassCapture] to limit
  /// Impeller backdrop readback to the thumb region.
  final bool wrapInCapture;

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

    final effectiveShape = highContrast ? shape.copyWith(side: borderSide) : shape;

    Widget thumb = DecoratedBox(
      decoration: ShapeDecoration(
        shape: effectiveShape,
        color: restingColor.withValues(alpha: restingColor.a * alphaFactor),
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

    if (showGlassLens) {
      final lensSpec = GlassPresets.resolve(
        brightness: brightness,
        profile: theme.profile,
        role: GlassSurfaceRole.clearLens,
        tintAmount: theme.tintAmount,
        reduceTransparency: false,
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
      thumb = Stack(
        fit: StackFit.expand,
        children: [
          thumb,
          lensLayer,
        ],
      );
    }

    if (scaleX != 1.0 || scaleY != 1.0) {
      thumb = Transform.scale(
        scaleX: scaleX,
        scaleY: scaleY,
        child: thumb,
      );
    }

    return thumb;
  }
}
