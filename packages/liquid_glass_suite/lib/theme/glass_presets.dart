import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

/// Selectable Apple iOS 27 optical glass material family.
enum GlassOpticalProfile {
  /// Apple iOS 27 `Glass.clear` translucent material profile.
  clear,

  /// Apple iOS 27 `Glass.regular` fitted translucent material profile.
  regular,
}

/// Semantic surface role tuning outer shadows, opaque fallbacks, and lens optics.
enum GlassSurfaceRole {
  /// Floating toolbars, pills, icon buttons, segmented controls, and docks.
  chrome,

  /// Persistent split-view navigation sidebars.
  sidebar,

  /// Compact morphing menus and anchored popovers.
  popover,

  /// Modal sheets and form decks.
  sheet,

  /// Alert and confirmation dialogs.
  dialog,

  /// Crystal-clear optical scrubbers, thumbs, and magnifying lenses.
  clearLens,
}

/// Fully resolved optical settings, appearance, shadows, opaque fallback color,
/// and border styling for a glass surface.
@immutable
class GlassStyleSpec {
  const GlassStyleSpec({
    required this.settings,
    required this.appearance,
    required this.shadows,
    required this.opaqueFillColor,
    required this.borderColor,
    required this.borderWidth,
  });

  /// Material geometry, frost sigma, dispersion, and rim lighting parameters.
  final LiquidGlassSettings settings;

  /// Color model, tint color, and visibility multiplier.
  final LiquidGlassAppearance appearance;

  /// Outer elevation shadow stack cut cleanly around the glass silhouette.
  final List<BoxShadow> shadows;

  /// Opaque surface fill used when Reduce Transparency is enabled.
  final Color opaqueFillColor;

  /// Surface outline color for opaque and solid wells.
  final Color borderColor;

  /// Surface outline width in logical pixels for opaque and solid wells.
  final double borderWidth;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassStyleSpec &&
          settings == other.settings &&
          appearance == other.appearance &&
          _listEquals(shadows, other.shadows) &&
          opaqueFillColor == other.opaqueFillColor &&
          borderColor == other.borderColor &&
          borderWidth == other.borderWidth;

  @override
  int get hashCode => Object.hash(
    settings,
    appearance,
    Object.hashAll(shadows),
    opaqueFillColor,
    borderColor,
    borderWidth,
  );

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Canonical optical presets backed directly by `liquid_glass_renderer`'s
/// fitted iOS 27 `regular` and `clear` material curves.
abstract final class GlassPresets {
  // Exact iPadOS 27.2 `UIKit.UISDFBackdropView` sidebar glass parameters
  // extracted from `CAFilter(type=glassBackground)` via live LLDB inspection.
  static final LiquidGlassColorModel _ios27SidebarDarkModel =
      // ignore: experimental_member_use
      LiquidGlassColorModel.fromJson(const <String, Object?>{
        'preset': 'ios27Dark',
        'emissionColor': <double>[1.0, 1.0, 1.0],
        'emissionAlpha': <double>[0.10, 0.10],
        'transmittance': <double>[0.40, 0.20],
        'luminanceLift': <double>[0.0, 0.0],
        'chromaGain': <double>[0.24, 0.12],
      });

  static final LiquidGlassColorModel _ios27SidebarLightModel =
      // ignore: experimental_member_use
      LiquidGlassColorModel.fromJson(const <String, Object?>{
        'preset': 'ios27Light',
        'emissionColor': <double>[1.0, 1.0, 1.0],
        'emissionAlpha': <double>[0.52, 0.78],
        'transmittance': <double>[0.43, 0.22],
        'luminanceLift': <double>[0.216, 0.270],
        'chromaGain': <double>[0.60, 0.38],
      });

  /// Resolves the complete [GlassStyleSpec] for the given [brightness],
  /// optical [profile], surface [role], Clear-to-Tinted [tintAmount], optional
  /// [tintOverride], and [highContrast] preference.
  static GlassStyleSpec resolve({
    required Brightness brightness,
    required GlassOpticalProfile profile,
    GlassSurfaceRole role = GlassSurfaceRole.chrome,
    double tintAmount = 0.0,
    Color? tintOverride,
    bool highContrast = false,
  }) {
    final isDark = brightness == Brightness.dark;
    final t = tintAmount.clamp(0.0, 1.0);
    final shadows = _shadowsFor(role: role, isDark: isDark);
    final borderWidth = highContrast ? 1.0 : 0.5;
    final borderColor = highContrast
        ? (isDark ? const Color(0x66FFFFFF) : const Color(0x52000000))
        : (isDark ? const Color(0x26FFFFFF) : const Color(0x1A000000));
    final opaqueFillColor = _resolveOpaqueFill(
      role: role,
      isDark: isDark,
      tintOverride: tintOverride,
    );

    if (role == GlassSurfaceRole.clearLens) {
      final baseLensSettings =
          LiquidGlassSettings.ios27Clear(tintAmount: 0.0, frost: 0.0).copyWith(
            refractionHeight: 12.0,
            refractionAmount: 28.0,
            refractionFitsShape: false,
            highlight: 0.65,
            dispersion: -0.06,
            contourStrength: 0.32,
          );
      final settings = highContrast
          ? baseLensSettings.copyWith(
              contourStrength: math.min(
                1.0,
                baseLensSettings.contourStrength + 0.14,
              ),
            )
          : baseLensSettings;
      final appearance = LiquidGlassAppearance.ios27Clear(
        tint: tintOverride != null
            ? _blendOverride(tintOverride, isDark: isDark)
            : const Color(0x00007AFF),
      );
      return GlassStyleSpec(
        settings: settings,
        appearance: appearance,
        shadows: shadows,
        opaqueFillColor: opaqueFillColor,
        borderColor: borderColor,
        borderWidth: borderWidth,
      );
    }

    // Leave frost unspecified so liquid_glass_renderer keeps
    // _frostIsFloorEligible = true for Impeller downsampling, short-side blur
    // scaling, and the iOS 27 tintAmount slider curve.
    final LiquidGlassSettings baseSettings;
    final LiquidGlassAppearance baseAppearance;
    if (profile == GlassOpticalProfile.clear) {
      baseSettings = LiquidGlassSettings.ios27Clear(tintAmount: t);
      baseAppearance = LiquidGlassAppearance.ios27Clear(
        tint: tintOverride != null
            ? _blendOverride(tintOverride, isDark: isDark)
            : const Color(0x00007AFF),
      );
    } else if (role == GlassSurfaceRole.sidebar) {
      baseSettings =
          LiquidGlassSettings.ios27Regular(
            brightness: brightness,
            tintAmount: t,
          ).copyWith(
            refractionHeight: 0.0,
            refractionAmount: 0.0,
            bevelShadowStrength: 0.0,
          );
      final sidebarAppearance = LiquidGlassAppearance(
        colorModel: isDark ? _ios27SidebarDarkModel : _ios27SidebarLightModel,
        tint: const Color(0x00007AFF),
      );
      baseAppearance = tintOverride != null
          ? sidebarAppearance.copyWith(
              tint: _blendOverride(tintOverride, isDark: isDark),
            )
          : sidebarAppearance;
    } else {
      baseSettings = LiquidGlassSettings.ios27Regular(
        brightness: brightness,
        tintAmount: t,
      );
      final regularAppearance = LiquidGlassAppearance.ios27Regular(
        brightness: brightness,
      );
      baseAppearance = tintOverride != null
          ? regularAppearance.copyWith(
              tint: _blendOverride(tintOverride, isDark: isDark),
            )
          : regularAppearance;
    }

    final settings = highContrast
        ? baseSettings.copyWith(
            contourStrength: math.min(1.0, baseSettings.contourStrength + 0.14),
          )
        : baseSettings;

    return GlassStyleSpec(
      settings: settings,
      appearance: baseAppearance,
      shadows: shadows,
      opaqueFillColor: opaqueFillColor,
      borderColor: borderColor,
      borderWidth: borderWidth,
    );
  }

  static Color _resolveOpaqueFill({
    required GlassSurfaceRole role,
    required bool isDark,
    required Color? tintOverride,
  }) {
    final base = switch (role) {
      GlassSurfaceRole.chrome =>
        isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
      GlassSurfaceRole.sidebar =>
        isDark ? const Color(0xFF18181B) : const Color(0xFFF5F5F9),
      GlassSurfaceRole.popover ||
      GlassSurfaceRole.sheet ||
      GlassSurfaceRole.dialog =>
        isDark ? const Color(0xFF2C2C2E) : const Color(0xFFFFFFFF),
      GlassSurfaceRole.clearLens =>
        isDark ? const Color(0xFFE5E5EA) : const Color(0xFFFFFFFF),
    };
    if (tintOverride == null) return base;
    if (tintOverride.a >= 0.999) {
      return Color.alphaBlend(
        tintOverride.withValues(alpha: isDark ? 0.88 : 0.92),
        base,
      );
    }
    return Color.alphaBlend(tintOverride, base);
  }

  static Color _blendOverride(Color override, {required bool isDark}) {
    if (override.a >= 0.999) {
      return override.withValues(alpha: isDark ? 0.84 : 0.90);
    }
    return override;
  }

  static List<BoxShadow> _shadowsFor({
    required GlassSurfaceRole role,
    required bool isDark,
  }) {
    return switch (role) {
      GlassSurfaceRole.chrome => [
        BoxShadow(
          color: isDark ? const Color(0x28000000) : const Color(0x12000000),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
      GlassSurfaceRole.sidebar => [
        BoxShadow(
          color: isDark ? const Color(0x4A000000) : const Color(0x1F000000),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
      GlassSurfaceRole.popover => [
        BoxShadow(
          color: isDark ? const Color(0x52000000) : const Color(0x22000000),
          blurRadius: 28,
          offset: const Offset(0, 10),
        ),
      ],
      GlassSurfaceRole.sheet || GlassSurfaceRole.dialog => [
        BoxShadow(
          color: isDark ? const Color(0x5C000000) : const Color(0x26000000),
          blurRadius: 34,
          offset: const Offset(0, 12),
        ),
      ],
      GlassSurfaceRole.clearLens => [
        BoxShadow(
          color: isDark ? const Color(0x36000000) : const Color(0x1C000000),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    };
  }
}
