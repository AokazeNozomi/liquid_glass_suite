import 'package:cupertino_ui/cupertino_ui.dart';

/// Shared Apple Light + Dark semantic color tokens for Liquid Glass surfaces,
/// nested wells, grouped cards, and companion kits.
///
/// Resolved via `GlassTheme.colorsOf(context)` without depending on Material
/// `Theme`.
@immutable
class GlassColors {
  const GlassColors({
    required this.labelPrimary,
    required this.labelSecondary,
    required this.labelTertiary,
    required this.accent,
    required this.accentLink,
    required this.destructive,
    required this.cardFill,
    required this.cardBorder,
    required this.separator,
    required this.trackFill,
    required this.selectedFill,
    required this.pressedFill,
    required this.hoverFill,
    required this.subtleBorder,
    required this.scrimBarrier,
  });

  final Color labelPrimary;
  final Color labelSecondary;
  final Color labelTertiary;

  /// Primary brand accent used for filled prominent surfaces, tracks, and
  /// active controls paired with white foregrounds.
  final Color accent;

  /// Higher-luminance foreground accent retained for standalone text links and
  /// companion-kit non-glass tinted accents (`adaptive_fold_kit`,
  /// `liquid_glass_media`). Live glass foreground icons, labels, and selection
  /// pills use [accent] through `GlassVibrantTint`.
  final Color accentLink;
  final Color destructive;
  final Color cardFill;
  final Color cardBorder;
  final Color separator;
  final Color trackFill;
  final Color selectedFill;
  final Color pressedFill;
  final Color hoverFill;
  final Color subtleBorder;
  final Color scrimBarrier;

  /// Canonical Apple dark-mode palette.
  static const GlassColors dark = GlassColors(
    labelPrimary: Color(0xFFF5F5F7),
    labelSecondary: Color(0xCCFFFFFF),
    labelTertiary: Color(0x99FFFFFF),
    accent: Color(0xFF0091FF),
    accentLink: Color(0xFF3DA6FF),
    destructive: Color(0xFFFF453A),
    cardFill: Color(0xFF16181F),
    cardBorder: Color(0x1EFFFFFF),
    separator: Color(0x18FFFFFF),
    trackFill: Color(0x16FFFFFF),
    selectedFill: Color(0x28FFFFFF),
    pressedFill: Color(0x28FFFFFF),
    hoverFill: Color(0x18FFFFFF),
    subtleBorder: Color(0x14FFFFFF),
    scrimBarrier: Color(0x78000000),
  );

  /// Canonical Apple light-mode palette.
  static const GlassColors light = GlassColors(
    labelPrimary: Color(0xFF1C1C1E),
    labelSecondary: Color(0xB81C1C1E),
    labelTertiary: Color(0x8A1C1C1E),
    accent: Color(0xFF0088FF),
    accentLink: Color(0xFF0088FF),
    destructive: Color(0xFFFF3B30),
    cardFill: Color(0xFFEAECEF),
    cardBorder: Color(0x16000000),
    separator: Color(0x12000000),
    trackFill: Color(0x12000000),
    selectedFill: Color(0x1F000000),
    pressedFill: Color(0x18000000),
    hoverFill: Color(0x0E000000),
    subtleBorder: Color(0x12000000),
    scrimBarrier: Color(0x42000000),
  );

  /// Returns the palette matching [brightness], applying optional [accentColor]
  /// and [highContrast] outline adjustments.
  static GlassColors forBrightness(
    Brightness brightness, {
    Color? accentColor,
    bool highContrast = false,
  }) {
    final isDark = brightness == Brightness.dark;
    final base = isDark ? dark : light;
    if (accentColor == null && !highContrast) return base;
    return base.copyWith(
      labelSecondary: highContrast
          ? (isDark ? const Color(0xEBFFFFFF) : const Color(0xE01C1C1E))
          : null,
      labelTertiary: highContrast
          ? (isDark ? const Color(0xCCFFFFFF) : const Color(0xB81C1C1E))
          : null,
      accent:
          accentColor ??
          (highContrast
              ? (isDark ? const Color(0xFF409CFF) : const Color(0xFF0066CC))
              : null),
      accentLink:
          accentColor ??
          (highContrast
              ? (isDark ? const Color(0xFF64B8FF) : const Color(0xFF0066CC))
              : null),
      cardBorder: highContrast
          ? (isDark ? const Color(0x52FFFFFF) : const Color(0x40000000))
          : null,
      separator: highContrast
          ? (isDark ? const Color(0x40FFFFFF) : const Color(0x33000000))
          : null,
      subtleBorder: highContrast
          ? (isDark ? const Color(0x52FFFFFF) : const Color(0x40000000))
          : null,
    );
  }

  GlassColors copyWith({
    Color? labelPrimary,
    Color? labelSecondary,
    Color? labelTertiary,
    Color? accent,
    Color? accentLink,
    Color? destructive,
    Color? cardFill,
    Color? cardBorder,
    Color? separator,
    Color? trackFill,
    Color? selectedFill,
    Color? pressedFill,
    Color? hoverFill,
    Color? subtleBorder,
    Color? scrimBarrier,
  }) {
    return GlassColors(
      labelPrimary: labelPrimary ?? this.labelPrimary,
      labelSecondary: labelSecondary ?? this.labelSecondary,
      labelTertiary: labelTertiary ?? this.labelTertiary,
      accent: accent ?? this.accent,
      accentLink: accentLink ?? this.accentLink,
      destructive: destructive ?? this.destructive,
      cardFill: cardFill ?? this.cardFill,
      cardBorder: cardBorder ?? this.cardBorder,
      separator: separator ?? this.separator,
      trackFill: trackFill ?? this.trackFill,
      selectedFill: selectedFill ?? this.selectedFill,
      pressedFill: pressedFill ?? this.pressedFill,
      hoverFill: hoverFill ?? this.hoverFill,
      subtleBorder: subtleBorder ?? this.subtleBorder,
      scrimBarrier: scrimBarrier ?? this.scrimBarrier,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassColors &&
          labelPrimary == other.labelPrimary &&
          labelSecondary == other.labelSecondary &&
          labelTertiary == other.labelTertiary &&
          accent == other.accent &&
          accentLink == other.accentLink &&
          destructive == other.destructive &&
          cardFill == other.cardFill &&
          cardBorder == other.cardBorder &&
          separator == other.separator &&
          trackFill == other.trackFill &&
          selectedFill == other.selectedFill &&
          pressedFill == other.pressedFill &&
          hoverFill == other.hoverFill &&
          subtleBorder == other.subtleBorder &&
          scrimBarrier == other.scrimBarrier;

  @override
  int get hashCode => Object.hash(
    labelPrimary,
    labelSecondary,
    labelTertiary,
    accent,
    accentLink,
    destructive,
    cardFill,
    cardBorder,
    separator,
    trackFill,
    selectedFill,
    pressedFill,
    hoverFill,
    subtleBorder,
    scrimBarrier,
  );
}
