import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

/// Centered smoked-crystal emblem + title + subtitle + optional link CTA used
/// on welcome gates, empty states, and fold modal secondary panes.
class GlassEmptyState extends StatelessWidget {
  const GlassEmptyState({
    super.key,
    required this.emblem,
    required this.title,
    this.subtitle,
    this.emblemSize = 76,
    this.action,
    this.linkActionLabel,
    this.onLinkAction,
  });

  final Widget emblem;
  final String title;
  final String? subtitle;
  final double emblemSize;
  final Widget? action;
  final String? linkActionLabel;
  final VoidCallback? onLinkAction;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: emblemSize,
          height: emblemSize,
          child: GlassContainer(
            shape: const LiquidOval(),
            useOwnLayer: true,
            child: Center(
              child: IconTheme.merge(
                data: IconThemeData(color: colors.labelPrimary, size: 30),
                child: emblem,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.45,
            color: colors.labelPrimary,
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.35,
              color: colors.labelSecondary,
            ),
          ),
        ],
        if (action != null) ...[const SizedBox(height: 22), action!],
        if (linkActionLabel != null && onLinkAction != null) ...[
          const SizedBox(height: 14),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onLinkAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                linkActionLabel!,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.15,
                  color: colors.accentLink,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
