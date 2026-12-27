import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../motion/glass_materialize.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Standard optical glass surface container with automatic `solid` and
/// Reduce Transparency opaque fallbacks.
///
/// Honors [InheritedGlassSurfaceStyle] (unless [surfaceStyle] is explicitly
/// provided) so nested containers inside sheets, sidebars, popovers, and docks
/// render as crisp shader-free wells instead of stacking glass on glass.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.shape = const LiquidRoundedSuperellipse(borderRadius: 24),
    this.role = GlassSurfaceRole.chrome,
    this.profile,
    this.settings,
    this.appearance,
    this.tintColor,
    this.shadows,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.alignment,
    this.constraints,
    this.clipBehavior = Clip.antiAlias,
    this.useOwnLayer = false,
    this.grouped = false,
    this.useBackdropGroup,
    this.backdropKey,
    this.surfaceStyle,
    this.prominentSheen = false,
    this.visibility = 1.0,
  });

  /// Content painted above the glass or solid surface.
  final Widget child;

  /// Continuous capsule/squircle/oval shape.
  final LiquidShape shape;

  /// Semantic surface role for preset resolution.
  final GlassSurfaceRole role;

  /// Optional optical profile override.
  final GlassOpticalProfile? profile;

  /// Optional explicit renderer settings override.
  final LiquidGlassSettings? settings;

  /// Optional explicit appearance override.
  final LiquidGlassAppearance? appearance;

  /// Optional surface tint color.
  final Color? tintColor;

  /// Optional shadow stack override.
  final List<BoxShadow>? shadows;

  /// Optional fixed width.
  final double? width;

  /// Optional fixed height.
  final double? height;

  /// Inner content padding.
  final EdgeInsetsGeometry? padding;

  /// Outer margin around the container.
  final EdgeInsetsGeometry? margin;

  /// Optional alignment applied to [child].
  final AlignmentGeometry? alignment;

  /// Optional size constraints.
  final BoxConstraints? constraints;

  /// Clip behavior applied to [child].
  final Clip clipBehavior;

  /// Forces this shape onto its own [LiquidGlassLayer].
  final bool useOwnLayer;

  /// Joins the nearest ancestor [LiquidGlassBlendGroup].
  final bool grouped;

  /// Shares a [BackdropGroup] capture when creating an own layer. When `null`,
  /// automatically joins the nearest ancestor [BackdropGroup] if present.
  final bool? useBackdropGroup;

  /// Explicit backdrop capture key when creating an own layer.
  final BackdropKey? backdropKey;

  /// Overrides [InheritedGlassSurfaceStyle.of] for this container.
  final GlassSurfaceStyle? surfaceStyle;

  /// Paints a subtle top-to-bottom luminous specular sheen and crisp top rim
  /// highlight when rendering in solid or opaque mode.
  final bool prominentSheen;

  /// Material visibility multiplier (`0.0 – 1.0`). Applies
  /// [LiquidGlassVisibility] in glass mode (never wrapping live glass shaders
  /// in `Opacity`) and `Opacity` in solid or Reduce Transparency modes.
  final double visibility;

  @override
  Widget build(BuildContext context) {
    final effectiveStyle =
        surfaceStyle ?? InheritedGlassSurfaceStyle.of(context);
    final brightness = GlassTheme.brightnessOf(context);
    final isDark = brightness == Brightness.dark;
    final theme = GlassTheme.of(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final highContrast = GlassTheme.highContrastOf(context);
    final colors = GlassTheme.colorsOf(context);

    Widget content = IconTheme.merge(
      data: IconThemeData(color: colors.labelPrimary),
      child: child,
    );
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    if (alignment != null) {
      content = Align(alignment: alignment!, child: content);
    }

    final materializeScope = GlassMaterializeContentScope.maybeOf(context);
    if (materializeScope != null &&
        (materializeScope.contentOpacity < 1.0 ||
            materializeScope.contentSigma > 0.0)) {
      Widget filtered = content;
      if (materializeScope.contentSigma > 0.05) {
        filtered = ImageFiltered(
          imageFilter: ui.ImageFilter.blur(
            sigmaX: materializeScope.contentSigma,
            sigmaY: materializeScope.contentSigma,
          ),
          child: filtered,
        );
      }
      if (materializeScope.contentOpacity < 0.999) {
        filtered = Opacity(
          opacity: materializeScope.contentOpacity.clamp(0.0, 1.0),
          child: filtered,
        );
      }
      // Reset scope for nested containers so they never double-apply blur/fade.
      content = GlassMaterializeContentScope(
        contentOpacity: 1.0,
        contentSigma: 0.0,
        child: filtered,
      );
    }

    final spec = GlassPresets.resolve(
      brightness: brightness,
      profile: profile ?? theme.profile,
      role: role,
      tintAmount: theme.tintAmount,
      tintOverride: tintColor,
      highContrast: highContrast,
    );

    final clampedVisibility = visibility.clamp(0.0, 1.0);
    final effectiveUseBackdropGroup =
        useBackdropGroup ?? (BackdropGroup.of(context) != null);

    Widget surface;
    if (effectiveStyle == GlassSurfaceStyle.solid) {
      final fillColor =
          tintColor ??
          (isDark ? const Color(0x16FFFFFF) : const Color(0x12000000));
      final borderColor = highContrast
          ? (isDark ? const Color(0x52FFFFFF) : const Color(0x40000000))
          : (isDark ? const Color(0x1FFFFFFF) : const Color(0x14000000));
      final borderWidth = highContrast ? 1.0 : 0.5;
      surface = _buildDecoratedSurface(
        fillColor: fillColor,
        borderColor: borderColor,
        borderWidth: borderWidth,
        resolvedShadows: shadows,
        content: content,
      );
      if (clampedVisibility < 0.999) {
        surface = Opacity(opacity: clampedVisibility, child: surface);
      }
    } else if (reduceTransparency) {
      surface = _buildDecoratedSurface(
        fillColor: spec.opaqueFillColor,
        borderColor: spec.borderColor,
        borderWidth: spec.borderWidth,
        resolvedShadows: shadows ?? spec.shadows,
        content: content,
      );
      if (clampedVisibility < 0.999) {
        surface = Opacity(opacity: clampedVisibility, child: surface);
      }
    } else {
      final resolvedSettings = settings ?? spec.settings;
      final resolvedAppearance = appearance ?? spec.appearance;
      final resolvedShadows = shadows ?? spec.shadows;

      if (useOwnLayer) {
        surface = LiquidGlass.withOwnLayer(
          shape: shape,
          settings: resolvedSettings,
          appearance: resolvedAppearance,
          shadows: resolvedShadows,
          clipBehavior: clipBehavior,
          fake: false,
          useBackdropGroup: effectiveUseBackdropGroup,
          backdropKey: backdropKey,
          child: content,
        );
      } else if (grouped) {
        surface = LiquidGlass.grouped(
          shape: shape,
          appearance: resolvedAppearance,
          shadows: resolvedShadows,
          clipBehavior: clipBehavior,
          child: content,
        );
      } else {
        surface = LiquidGlass.auto(
          shape: shape,
          settings: resolvedSettings,
          appearance: resolvedAppearance,
          shadows: resolvedShadows,
          clipBehavior: clipBehavior,
          fake: false,
          useBackdropGroup: effectiveUseBackdropGroup,
          backdropKey: backdropKey,
          child: content,
        );
      }
      if (clampedVisibility < 0.999) {
        surface = LiquidGlassVisibility(
          visibility: clampedVisibility,
          child: surface,
        );
      }
    }

    if (width != null || height != null || constraints != null) {
      surface = ConstrainedBox(
        constraints: (constraints ?? const BoxConstraints()).tighten(
          width: width,
          height: height,
        ),
        child: surface,
      );
    }
    if (margin != null) {
      surface = Padding(padding: margin!, child: surface);
    }
    return surface;
  }

  Widget _buildDecoratedSurface({
    required Color fillColor,
    required Color borderColor,
    required double borderWidth,
    required List<BoxShadow>? resolvedShadows,
    required Widget content,
  }) {
    final clippedContent = clipBehavior == Clip.none
        ? content
        : ClipPath(
            clipBehavior: clipBehavior,
            clipper: ShapeBorderClipper(shape: shape),
            child: content,
          );

    if (prominentSheen) {
      final sheenShape = shape.copyWith(
        side: const BorderSide(color: Color(0x44FFFFFF), width: 0.65),
      );
      return DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          color: fillColor,
          shadows: resolvedShadows,
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: sheenShape,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x2EFFFFFF), Color(0x00FFFFFF), Color(0x14000000)],
              stops: [0.0, 0.52, 1.0],
            ),
          ),
          child: clippedContent,
        ),
      );
    }

    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape.copyWith(
          side: BorderSide(color: borderColor, width: borderWidth),
        ),
        color: fillColor,
        shadows: resolvedShadows,
      ),
      child: clippedContent,
    );
  }
}
