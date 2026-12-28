import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/glass_theme.dart';

/// Opaque iOS `.insetGrouped` content section card with indented hairline
/// separators between children.
///
/// Liquid Glass belongs strictly to the floating chrome layer — content cards
/// always default to [GlassSurfaceStyle.solid] with zero glass shaders.
class GlassGroupedSection extends StatelessWidget {
  const GlassGroupedSection({
    super.key,
    this.header,
    this.footer,
    required this.children,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.borderRadius = 26,
  });

  final Widget? header;
  final Widget? footer;
  final List<Widget> children;
  final EdgeInsetsGeometry margin;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final highContrast = GlassTheme.highContrastOf(context);
    final colors = GlassTheme.colorsOf(context);
    final cardColor = isDark ? colors.cardFill : CupertinoColors.white;
    final borderColor = colors.cardBorder;
    final separatorColor = colors.separator;
    final captionColor = colors.labelSecondary;

    final separated = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        separated.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16),
            child: Container(
              height: highContrast ? 0.8 : 0.5,
              color: separatorColor,
            ),
          ),
        );
      }
      separated.add(children[i]);
    }

    return Padding(
      padding: margin,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 7),
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.35,
                  color: captionColor,
                  decoration: TextDecoration.none,
                ),
                child: header!,
              ),
            ),
          ClipRSuperellipse(
            borderRadius: BorderRadius.circular(borderRadius),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: cardColor,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  side: BorderSide(
                    color: borderColor,
                    width: highContrast ? 1.0 : 0.5,
                  ),
                ),
              ),
              child: InheritedGlassSurfaceStyle(
                surfaceStyle: GlassSurfaceStyle.solid,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: separated,
                ),
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 7, 16, 0),
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  color: captionColor,
                  decoration: TextDecoration.none,
                ),
                child: footer!,
              ),
            ),
        ],
      ),
    );
  }
}

/// Clean iOS list row with subtle press highlight for use inside
/// [GlassGroupedSection].
class GlassListTile extends StatefulWidget {
  const GlassListTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.enabled = true,
  });

  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final bool enabled;

  @override
  State<GlassListTile> createState() => _GlassListTileState();
}

class _GlassListTileState extends State<GlassListTile> {
  static const Color _transparent = Color(0x00000000);
  bool _pressed = false;

  bool get _interactive =>
      widget.enabled && (widget.onTap != null || widget.onLongPress != null);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    final colors = GlassTheme.colorsOf(context);
    final fg = colors.labelPrimary;
    final secondary = colors.labelSecondary;
    final pressBg = colors.trackFill;

    Widget row = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 90),
      color: _pressed && _interactive ? pressBg : _transparent,
      padding: widget.padding,
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          if (widget.leading != null) ...[
            IconTheme.merge(
              data: IconThemeData(size: 20, color: fg),
              child: widget.leading!,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle.merge(
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.15,
                    color: widget.enabled ? fg : fg.withValues(alpha: 0.42),
                    decoration: TextDecoration.none,
                  ),
                  child: widget.title,
                ),
                if (widget.subtitle != null) ...[
                  const SizedBox(height: 2),
                  DefaultTextStyle.merge(
                    style: TextStyle(
                      fontSize: 13,
                      color: widget.enabled
                          ? secondary
                          : secondary.withValues(alpha: 0.42),
                      decoration: TextDecoration.none,
                    ),
                    child: widget.subtitle!,
                  ),
                ],
              ],
            ),
          ),
          if (widget.trailing != null) ...[
            const SizedBox(width: 12),
            widget.trailing!,
          ],
        ],
      ),
    );

    if (!_interactive) return row;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: row,
    );
  }
}
