import 'package:cupertino_ui/cupertino_ui.dart';

import '../feedback/glass_feedback.dart';
import 'glass_colors.dart';
import 'glass_presets.dart';

/// Rendering mode for glass surfaces to prevent glass-on-glass stacking.
///
/// Inside floating containers (sheets, sidebars, popovers, docks), enforce
/// [GlassSurfaceStyle.solid] via [InheritedGlassSurfaceStyle] so nested
/// grouped rows and controls render as clean shader-free wells.
enum GlassSurfaceStyle {
  /// Render using the optical Liquid Glass shader layer (or opaque surfaces
  /// when Reduce Transparency is active).
  glass,

  /// Render using a crisp, shader-free translucent/solid surface well.
  solid,
}

/// Propagates a [GlassSurfaceStyle] override to descendant glass containers
/// and controls.
class InheritedGlassSurfaceStyle extends InheritedWidget {
  const InheritedGlassSurfaceStyle({
    super.key,
    required this.surfaceStyle,
    required super.child,
  });

  /// Effective surface style for descendants unless locally overridden.
  final GlassSurfaceStyle surfaceStyle;

  /// Returns the nearest inherited [GlassSurfaceStyle], defaulting to
  /// [GlassSurfaceStyle.glass] when none is present.
  static GlassSurfaceStyle of(BuildContext context) {
    return maybeOf(context) ?? GlassSurfaceStyle.glass;
  }

  /// Returns the nearest inherited [GlassSurfaceStyle], or `null` if none is
  /// present in the ancestor chain.
  static GlassSurfaceStyle? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<InheritedGlassSurfaceStyle>()
        ?.surfaceStyle;
  }

  @override
  bool updateShouldNotify(InheritedGlassSurfaceStyle oldWidget) {
    return surfaceStyle != oldWidget.surfaceStyle;
  }
}

/// Theme configuration for [GlassTheme].
@immutable
class GlassThemeData {
  const GlassThemeData({
    this.profile = GlassOpticalProfile.regular,
    this.brightness,
    this.tintAmount = 0.0,
    this.respectSystemAccessibility = true,
    this.reduceTransparency,
    this.highContrast,
    this.reduceMotion,
    this.accentColor,
    this.feedback = const PlatformGlassFeedback(),
  });

  /// Optical glass material family applied across surfaces in this subtree.
  final GlassOpticalProfile profile;

  /// Optional explicit brightness override. When `null`, falls back to
  /// [CupertinoTheme.maybeBrightnessOf] and then [MediaQuery.maybePlatformBrightnessOf].
  final Brightness? brightness;

  /// Position of the iOS 27 Liquid Glass Clear-to-Tinted slider (`0.0 – 1.0`).
  final double tintAmount;

  /// Whether system high-contrast and reduced-motion preferences automatically
  /// adjust glass rendering and transitions when explicit overrides are `null`.
  final bool respectSystemAccessibility;

  /// Explicit override for Reduce Transparency. When `null`, defaults to
  /// `false` (Flutter's `MediaQueryData` does not expose a separate system
  /// Reduce Transparency flag, and high contrast is tracked independently).
  final bool? reduceTransparency;

  /// Explicit override for Increase Contrast. When `null`, reads
  /// [MediaQuery.maybeHighContrastOf] if [respectSystemAccessibility] is `true`.
  final bool? highContrast;

  /// Explicit override for Reduce Motion. When `null`, reads both
  /// [MediaQuery.maybeReduceMotionOf] and [MediaQuery.maybeDisableAnimationsOf]
  /// if [respectSystemAccessibility] is `true`.
  final bool? reduceMotion;

  /// Accent tint reserved selectively for primary CTAs and active states.
  /// When `null`, resolves to [GlassColors.light.accent] (`#0088FF`) in Light
  /// mode and [GlassColors.dark.accent] (`#0091FF`) in Dark mode.
  final Color? accentColor;

  /// Semantic tactile feedback adapter used by interactive controls and menus.
  final GlassFeedback feedback;

  GlassThemeData copyWith({
    GlassOpticalProfile? profile,
    Brightness? brightness,
    double? tintAmount,
    bool? respectSystemAccessibility,
    bool? reduceTransparency,
    bool? highContrast,
    bool? reduceMotion,
    Color? accentColor,
    GlassFeedback? feedback,
  }) {
    return GlassThemeData(
      profile: profile ?? this.profile,
      brightness: brightness ?? this.brightness,
      tintAmount: tintAmount ?? this.tintAmount,
      respectSystemAccessibility:
          respectSystemAccessibility ?? this.respectSystemAccessibility,
      reduceTransparency: reduceTransparency ?? this.reduceTransparency,
      highContrast: highContrast ?? this.highContrast,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      accentColor: accentColor ?? this.accentColor,
      feedback: feedback ?? this.feedback,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassThemeData &&
          profile == other.profile &&
          brightness == other.brightness &&
          tintAmount == other.tintAmount &&
          respectSystemAccessibility == other.respectSystemAccessibility &&
          reduceTransparency == other.reduceTransparency &&
          highContrast == other.highContrast &&
          reduceMotion == other.reduceMotion &&
          accentColor == other.accentColor &&
          feedback == other.feedback;

  @override
  int get hashCode => Object.hash(
    profile,
    brightness,
    tintAmount,
    respectSystemAccessibility,
    reduceTransparency,
    highContrast,
    reduceMotion,
    accentColor,
    feedback,
  );
}

/// Inherited theme scope providing [GlassThemeData], brightness resolution,
/// accessibility flags, and semantic feedback to all `liquid_glass_suite`
/// widgets.
class GlassTheme extends InheritedWidget {
  const GlassTheme({super.key, required this.data, required super.child});

  /// Theme configuration for this subtree.
  final GlassThemeData data;

  /// Returns the nearest [GlassThemeData], falling back to the default
  /// [GlassThemeData] (`profile: GlassOpticalProfile.regular`).
  static GlassThemeData of(BuildContext context) {
    return maybeOf(context) ?? const GlassThemeData();
  }

  /// Returns the nearest [GlassThemeData], or `null` if no [GlassTheme] exists.
  static GlassThemeData? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<GlassTheme>()?.data;
  }

  /// Resolves the effective [Brightness] without depending on Material `Theme`.
  static Brightness brightnessOf(BuildContext context) {
    return maybeOf(context)?.brightness ??
        CupertinoTheme.maybeBrightnessOf(context) ??
        MediaQuery.maybePlatformBrightnessOf(context) ??
        Brightness.light;
  }

  /// Whether surfaces should degrade to opaque shader-free fills with zero blur.
  ///
  /// Tracked independently from [highContrastOf].
  static bool reduceTransparencyOf(BuildContext context) {
    return of(context).reduceTransparency ?? false;
  }

  /// Whether borders, contours, and separation should increase for legibility.
  ///
  /// Tracked independently from [reduceTransparencyOf].
  static bool highContrastOf(BuildContext context) {
    final data = of(context);
    if (data.highContrast != null) return data.highContrast!;
    if (!data.respectSystemAccessibility) return false;
    return MediaQuery.maybeHighContrastOf(context) ?? false;
  }

  /// Whether motion choreography should collapse to minimal cross-dissolves.
  static bool reduceMotionOf(BuildContext context) {
    final data = of(context);
    if (data.reduceMotion != null) return data.reduceMotion!;
    if (!data.respectSystemAccessibility) return false;
    final reduced = MediaQuery.maybeReduceMotionOf(context) ?? false;
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return reduced || disabled;
  }

  /// Returns the active semantic feedback adapter for this subtree.
  static GlassFeedback feedbackOf(BuildContext context) {
    return of(context).feedback;
  }

  /// Resolves semantic Apple Light/Dark colors for this subtree, honoring
  /// [brightnessOf], [highContrastOf], and [GlassThemeData.accentColor].
  static GlassColors colorsOf(BuildContext context) {
    final data = of(context);
    return GlassColors.forBrightness(
      brightnessOf(context),
      accentColor: data.accentColor,
      highContrast: highContrastOf(context),
    );
  }

  /// Base text style for overlay subtrees so text never inherits debug
  /// underlines when mounted directly in an `OverlayEntry` or `PopupRoute`.
  static TextStyle defaultTextStyleOf(BuildContext context, {Color? color}) {
    final base = CupertinoTheme.of(context).textTheme.textStyle;
    return base.copyWith(
      color: color ?? colorsOf(context).labelPrimary,
      decoration: TextDecoration.none,
    );
  }

  /// Captures the fully resolved [GlassThemeData] and [CupertinoThemeData] from
  /// [context] so root overlays and routes keep scoped brightness and
  /// accessibility flags.
  static GlassCapturedTheme capture(BuildContext context) {
    final brightness = brightnessOf(context);
    final glassTheme = of(context).copyWith(
      brightness: brightness,
      reduceTransparency: reduceTransparencyOf(context),
      highContrast: highContrastOf(context),
      reduceMotion: reduceMotionOf(context),
    );
    final cupertinoTheme = CupertinoTheme.of(context)
        .copyWith(brightness: brightness);
    final textDirection = Directionality.maybeOf(context);
    return GlassCapturedTheme(
      glassTheme: glassTheme,
      cupertinoTheme: cupertinoTheme,
      textDirection: textDirection,
    );
  }

  @override
  bool updateShouldNotify(GlassTheme oldWidget) => data != oldWidget.data;
}

/// Snapshot of resolved [GlassThemeData] and [CupertinoThemeData] for wrapping
/// content inserted into a root [Overlay] or [Navigator].
@immutable
class GlassCapturedTheme {
  const GlassCapturedTheme({
    required this.glassTheme,
    required this.cupertinoTheme,
    this.textDirection,
  });

  /// Fully resolved glass theme with concrete brightness and accessibility flags.
  final GlassThemeData glassTheme;

  /// Fully resolved Cupertino theme matching [glassTheme]'s brightness.
  final CupertinoThemeData cupertinoTheme;

  /// Optional scoped text direction captured from the originating subtree.
  final TextDirection? textDirection;

  /// Convenience getter for the captured brightness.
  Brightness get brightness => glassTheme.brightness ?? Brightness.light;

  /// Wraps [child] in the captured [CupertinoTheme], [GlassTheme], and
  /// (when present) [Directionality].
  Widget wrap(Widget child) {
    Widget wrapped = CupertinoTheme(
      data: cupertinoTheme,
      child: GlassTheme(data: glassTheme, child: child),
    );
    if (textDirection != null) {
      wrapped = Directionality(textDirection: textDirection!, child: wrapped);
    }
    return wrapped;
  }
}

/// Lightweight listener-free curved animation view for route transitions and
/// switchers, avoiding per-frame [CurvedAnimation] status-listener leaks.
class GlassDirectedCurveAnimation extends Animation<double>
    with AnimationWithParentMixin<double> {
  const GlassDirectedCurveAnimation({
    required this.parent,
    this.curve = Curves.easeOutCubic,
    this.reverseCurve = Curves.easeInCubic,
  });

  @override
  final Animation<double> parent;

  /// Curve applied when animating forward or completed.
  final Curve curve;

  /// Curve applied when reversing.
  final Curve reverseCurve;

  @override
  double get value {
    final activeCurve = parent.status == AnimationStatus.reverse
        ? reverseCurve
        : curve;
    return activeCurve.transform(parent.value);
  }
}
