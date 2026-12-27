import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../controls/media_transport_row.dart';
import '../models/media_time_format.dart';

/// Compact Tabletop / Book-Pose floating Liquid Glass video transport dock
/// built on `liquid_glass_suite` (`GlassContainer`, `GlassSlider`,
/// `GlassIconButton`).
class CompactVideoTransportDock extends StatelessWidget {
  const CompactVideoTransportDock({
    super.key,
    required this.progress,
    required this.positionSeconds,
    required this.durationSeconds,
    required this.isPlaying,
    required this.onSeek,
    required this.onTogglePlay,
    this.onSkipBackward,
    this.onSkipForward,
    this.activeLoopLabel,
    this.leadingWing,
    this.trailingWing,
  });

  final double progress;
  final int positionSeconds;
  final int durationSeconds;
  final bool isPlaying;
  final ValueChanged<double> onSeek;
  final VoidCallback onTogglePlay;
  final VoidCallback? onSkipBackward;
  final VoidCallback? onSkipForward;
  final String? activeLoopLabel;
  final Widget? leadingWing;
  final Widget? trailingWing;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final labelSecondary = colors.labelSecondary;
    final accent = colors.accent;

    return GlassContainer(
      shape: const LiquidRoundedSuperellipse(borderRadius: 26),
      useOwnLayer: true,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassSlider(
              value: progress.clamp(0.0, 1.0),
              min: 0.0,
              max: 1.0,
              onChanged: onSeek,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  MediaTimeFormat.format(positionSeconds),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: labelSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (activeLoopLabel != null)
                  Text(
                    activeLoopLabel!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                Text(
                  MediaTimeFormat.format(durationSeconds),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: labelSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            MediaTransportRow(
              isPlaying: isPlaying,
              onTogglePlay: onTogglePlay,
              onSkipBackward: onSkipBackward,
              onSkipForward: onSkipForward,
              leadingWing: leadingWing,
              trailingWing: trailingWing,
              height: 44,
              playButtonSize: 44,
              skipButtonSize: 36,
            ),
          ],
        ),
      ),
    );
  }
}
