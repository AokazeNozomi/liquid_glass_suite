import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../motion/liquid_morph_physics.dart';
import '../surfaces/glass_container.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Spring curve backed by [LiquidMorphPhysics.openSpring] normalized so
/// `transformInternal(1.0) == 1.0` with no final-frame snap.
class _OpenMorphSpringCurve extends Curve {
  const _OpenMorphSpringCurve();

  static const double _sampleSeconds = 0.45;
  static final SpringSimulation _sim = SpringSimulation(
    LiquidMorphPhysics.openSpring,
    0.0,
    1.0,
    0.0,
  );
  static final double _endValue = _sim.x(_sampleSeconds);

  @override
  double transformInternal(double t) {
    if (_endValue == 0.0) return t;
    return (_sim.x(t * _sampleSeconds) / _endValue).clamp(0.0, 1.08);
  }
}

/// Flutter counterpart to SwiftUI's `GlassEffectContainer` + `.glassEffectID`.
///
/// Smoothly animates size, corner radius, and content crossfade in-place inside
/// a single [GlassContainer] surface using [AnimatedSize] with a spring curve
/// derived from [LiquidMorphPhysics.openSpring], without wrapping glass in
/// `Opacity`.
class GlassMorphContainer extends StatelessWidget {
  const GlassMorphContainer({
    super.key,
    required this.child,
    this.borderRadius = 24.0,
    this.padding,
    this.alignment = Alignment.center,
    this.duration = const Duration(milliseconds: 360),
    this.curve = const _OpenMorphSpringCurve(),
    this.role = GlassSurfaceRole.chrome,
    this.surfaceStyle,
    this.tintColor,
    this.useOwnLayer = false,
    this.grouped = false,
    this.clipBehavior = Clip.antiAlias,
  });

  /// Active content inside the morphing glass container. Assign distinct keys
  /// to crossfade between states.
  final Widget child;

  /// Continuous superellipse corner radius, smoothly animated on change.
  final double borderRadius;

  /// Optional inner padding applied inside the glass surface.
  final EdgeInsetsGeometry? padding;

  /// Alignment used when resizing between states.
  final AlignmentGeometry alignment;

  /// Duration for size, radius, and content crossfade animations.
  final Duration duration;

  /// Spring or easing curve for size and radius transitions.
  final Curve curve;

  /// Semantic surface role for optical preset resolution.
  final GlassSurfaceRole role;

  /// Overrides [InheritedGlassSurfaceStyle.of].
  final GlassSurfaceStyle? surfaceStyle;

  /// Optional glass tint color override.
  final Color? tintColor;

  /// Forces the container onto its own [LiquidGlassLayer].
  final bool useOwnLayer;

  /// Joins an ancestor [LiquidGlassBlendGroup].
  final bool grouped;

  /// Clip behavior applied to the glass surface.
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    final effectiveDuration = reduceMotion ? Duration.zero : duration;

    final innerContent = InheritedGlassSurfaceStyle(
      surfaceStyle: GlassSurfaceStyle.solid,
      child: DefaultTextStyle(
        style: GlassTheme.defaultTextStyleOf(context),
        child: AnimatedSize(
          duration: effectiveDuration,
          curve: curve,
          alignment: alignment,
          clipBehavior: clipBehavior,
          child: AnimatedSwitcher(
            duration: effectiveDuration,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: child,
          ),
        ),
      ),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: math.max(0.0, borderRadius)),
      duration: effectiveDuration,
      curve: curve,
      builder: (context, animatedRadius, content) {
        return GlassContainer(
          shape: LiquidRoundedSuperellipse(
            borderRadius: math.max(0.0, animatedRadius),
          ),
          role: role,
          surfaceStyle: surfaceStyle,
          tintColor: tintColor,
          padding: padding,
          useOwnLayer: useOwnLayer,
          grouped: grouped,
          clipBehavior: clipBehavior,
          child: content!,
        );
      },
      child: innerContent,
    );
  }
}
