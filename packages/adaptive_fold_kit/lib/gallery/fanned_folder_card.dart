import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/glass_icons.dart';

/// Multi-preview masonry folder tile combining a borderless 1–4 image collage
/// clipped to a continuous superellipse radius with a smooth Impeller-safe
/// bottom scrim gradient behind the folder glyph, title, and tabular count.
class FannedFolderCard extends StatelessWidget {
  const FannedFolderCard({
    super.key,
    required this.title,
    required this.itemCount,
    this.frontPreview,
    this.previews = const [],
    this.emptyEmblem,
    this.onTap,
    this.aspectRatio = defaultAspectRatio,
    this.cornerRadius = defaultCornerRadius,
  });

  static const double defaultAspectRatio = 0.90;
  static const double defaultCornerRadius = 10.0;

  final String title;
  final int itemCount;
  final Widget? frontPreview;
  final List<Widget> previews;
  final Widget? emptyEmblem;
  final VoidCallback? onTap;
  final double aspectRatio;
  final double cornerRadius;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final shown = previews.isNotEmpty
        ? previews.take(4).toList(growable: false)
        : (frontPreview != null ? <Widget>[frontPreview!] : const <Widget>[]);
    final hasMedia = shown.isNotEmpty;
    final useLightText = hasMedia || isDark;

    final fg = useLightText ? Colors.white : colors.labelPrimary;
    final subFg = useLightText
        ? Colors.white.withValues(alpha: 0.82)
        : colors.labelSecondary;
    final labelShadows = useLightText
        ? const [
            Shadow(color: Color(0x99000000), blurRadius: 6),
            Shadow(
              color: Color(0x66000000),
              blurRadius: 2,
              offset: Offset(0, 0.5),
            ),
          ]
        : null;

    final card = AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(cornerRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildCollage(shown, colors),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 68,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: useLightText
                          ? const [
                              Color(0x00101218),
                              Color(0x52101218),
                              Color(0xA8101218),
                            ]
                          : const [
                              Color(0x00F2F2F7),
                              Color(0x94F2F2F7),
                              Color(0xDCF2F2F7),
                            ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 9,
              child: Row(
                children: [
                  GlassIcon.folder(size: 13.5, color: fg),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.15,
                        color: fg,
                        shadows: labelShadows,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$itemCount',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: subFg,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      shadows: labelShadows,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: onTap != null,
      label: '$title, $itemCount items',
      excludeSemantics: true,
      child: onTap == null ? card : GestureDetector(onTap: onTap, child: card),
    );
  }

  Widget _buildCollage(List<Widget> shown, GlassColors colors) {
    if (shown.isEmpty) {
      return DecoratedBox(
        decoration: BoxDecoration(color: colors.cardFill),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Center(
            child:
                emptyEmblem ??
                GlassIcon.folder(size: 28, color: colors.labelSecondary),
          ),
        ),
      );
    }

    if (shown.length == 1) {
      return SizedBox.expand(child: shown.first);
    }

    const gap = 2.0;

    if (shown.length == 2) {
      return ColoredBox(
        color: colors.cardFill,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: SizedBox.expand(child: shown[0])),
            const SizedBox(width: gap),
            Expanded(child: SizedBox.expand(child: shown[1])),
          ],
        ),
      );
    }

    if (shown.length == 3) {
      return ColoredBox(
        color: colors.cardFill,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: SizedBox.expand(child: shown[0])),
            const SizedBox(width: gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: SizedBox.expand(child: shown[1])),
                  const SizedBox(height: gap),
                  Expanded(child: SizedBox.expand(child: shown[2])),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return ColoredBox(
      color: colors.cardFill,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: SizedBox.expand(child: shown[0])),
                const SizedBox(width: gap),
                Expanded(child: SizedBox.expand(child: shown[1])),
              ],
            ),
          ),
          const SizedBox(height: gap),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: SizedBox.expand(child: shown[2])),
                const SizedBox(width: gap),
                Expanded(child: SizedBox.expand(child: shown[3])),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
