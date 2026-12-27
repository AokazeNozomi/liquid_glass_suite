import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

/// Clean Apple Photos-style selection halo (`2.5pt` crisp accent ring +
/// corner checkmark circle) wrapping any tile during multi-select mode.
class GlassSelectionHalo extends StatelessWidget {
  const GlassSelectionHalo({
    super.key,
    required this.selected,
    required this.selectionMode,
    required this.child,
    this.borderRadius = 16,
  });

  final bool selected;
  final bool selectionMode;
  final Widget child;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final accent = GlassTheme.colorsOf(context).accent;
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    final radius = BorderRadius.circular(borderRadius);
    final checkInset = (borderRadius - 12).clamp(6.0, 10.0);

    return AnimatedScale(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      scale: selected ? 0.96 : 1.0,
      child: Stack(
        children: [
          ClipRSuperellipse(borderRadius: radius, child: child),
          if (selected)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: RoundedSuperellipseBorder(
                      borderRadius: radius,
                      side: BorderSide(color: accent, width: 2.5),
                    ),
                  ),
                ),
              ),
            ),
          if (selectionMode)
            Positioned(
              right: checkInset,
              bottom: checkInset,
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? accent
                        : const Color(0xFF000000).withValues(alpha: 0.42),
                    border: Border.all(
                      color: CupertinoColors.white.withValues(
                        alpha: selected ? 0.9 : 0.7,
                      ),
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: selected
                      ? const Icon(
                          CupertinoIcons.checkmark_alt,
                          size: 14,
                          color: CupertinoColors.white,
                        )
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
