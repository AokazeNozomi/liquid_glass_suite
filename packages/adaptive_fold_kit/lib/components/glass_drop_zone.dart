import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

/// Translucent Liquid Glass drag-and-drop overlay shown when dragging files or
/// folders onto a drop target window.
class GlassDropZone extends StatelessWidget {
  const GlassDropZone({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.isDragHovering = false,
  });

  final Widget icon;
  final String title;
  final String? subtitle;
  final bool isDragHovering;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;

    return GlassContainer(
      shape: const LiquidRoundedSuperellipse(borderRadius: 32),
      useOwnLayer: true,
      child: InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? (isDragHovering
                            ? colors.accent.withValues(alpha: 0.34)
                            : const Color(0x24FFFFFF))
                      : colors.accent.withValues(
                          alpha: isDragHovering ? 0.24 : 0.14,
                        ),
                ),
                child: Center(
                  child: IconTheme.merge(
                    data: IconThemeData(color: colors.labelPrimary, size: 26),
                    child: icon,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.35,
                  color: colors.labelPrimary,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.35,
                    color: colors.labelSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
