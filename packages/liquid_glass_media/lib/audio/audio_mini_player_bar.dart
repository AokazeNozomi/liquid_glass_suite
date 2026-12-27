import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

/// Compact floating Liquid Glass mini-player capsule for ongoing audio
/// playback with artwork, title/artist metadata, play/pause, optional next,
/// optional close, and optional hairline progress bar.
class AudioMiniPlayerBar extends StatelessWidget {
  const AudioMiniPlayerBar({
    super.key,
    required this.title,
    this.artist,
    this.artwork,
    required this.isPlaying,
    required this.onTogglePlay,
    this.onNext,
    this.onClose,
    this.onTap,
    this.progress,
  });

  final String title;
  final String? artist;
  final Widget? artwork;
  final bool isPlaying;
  final VoidCallback onTogglePlay;
  final VoidCallback? onNext;
  final VoidCallback? onClose;
  final VoidCallback? onTap;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final labelPrimary = colors.labelPrimary;
    final labelSecondary = colors.labelSecondary;
    final trackFill = colors.trackFill;
    final accent = colors.accent;

    final clampedProgress = progress?.clamp(0.0, 1.0);
    final artworkBox = ClipRSuperellipse(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 40,
        height: 40,
        child:
            artwork ??
            DecoratedBox(
              decoration: BoxDecoration(color: trackFill),
              child: Center(
                child: Icon(
                  CupertinoIcons.music_note,
                  size: 18,
                  color: labelSecondary,
                ),
              ),
            ),
      ),
    );

    final metadata = Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.15,
              color: labelPrimary,
              decoration: TextDecoration.none,
            ),
          ),
          if (artist != null && artist!.isNotEmpty) ...[
            const SizedBox(height: 1),
            Text(
              artist!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: labelSecondary,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ],
      ),
    );

    final infoContent = Row(
      children: [artworkBox, const SizedBox(width: 10), metadata],
    );

    return GlassContainer(
      shape: const LiquidRoundedSuperellipse(borderRadius: 28),
      useOwnLayer: true,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: onTap != null
                      ? Semantics(
                          button: true,
                          label: artist != null && artist!.isNotEmpty
                              ? '$title by $artist'
                              : title,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onTap,
                            child: infoContent,
                          ),
                        )
                      : infoContent,
                ),
                const SizedBox(width: 6),
                GlassIconButton(
                  size: 36,
                  semanticLabel: isPlaying ? 'Pause' : 'Play',
                  icon: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 21,
                    color: labelPrimary,
                  ),
                  onPressed: onTogglePlay,
                ),
                if (onNext != null) ...[
                  const SizedBox(width: 4),
                  GlassIconButton(
                    size: 34,
                    semanticLabel: 'Next',
                    icon: Icon(
                      CupertinoIcons.forward_fill,
                      size: 16,
                      color: labelPrimary,
                    ),
                    onPressed: onNext!,
                  ),
                ],
                if (onClose != null) ...[
                  const SizedBox(width: 4),
                  GlassIconButton(
                    size: 32,
                    semanticLabel: 'Close',
                    icon: GlassIcon.close(size: 14, color: labelSecondary),
                    onPressed: onClose!,
                  ),
                ],
              ],
            ),
            if (clampedProgress != null) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 2.5,
                    width: double.infinity,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: trackFill),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: clampedProgress,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: accent),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
