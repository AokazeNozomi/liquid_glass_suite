import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

/// Shared centered `[Back 10s | Play/Pause | Forward 10s]` transport row with
/// optional leading and trailing wing widgets used by [AudioStudioCrystalDock]
/// and [CompactVideoTransportDock].
class MediaTransportRow extends StatelessWidget {
  const MediaTransportRow({
    super.key,
    required this.isPlaying,
    required this.onTogglePlay,
    this.onSkipBackward,
    this.onSkipForward,
    this.leadingWing,
    this.trailingWing,
    this.height = 46,
    this.playButtonSize = 46,
    this.skipButtonSize = 38,
    this.skipSeconds = 10,
  });

  final bool isPlaying;
  final VoidCallback onTogglePlay;
  final VoidCallback? onSkipBackward;
  final VoidCallback? onSkipForward;
  final Widget? leadingWing;
  final Widget? trailingWing;
  final double height;
  final double playButtonSize;
  final double skipButtonSize;
  final int skipSeconds;

  IconData get _skipBackwardIcon => switch (skipSeconds) {
    10 => CupertinoIcons.gobackward_10,
    15 => CupertinoIcons.gobackward_15,
    30 => CupertinoIcons.gobackward_30,
    45 => CupertinoIcons.gobackward_45,
    60 => CupertinoIcons.gobackward_60,
    75 => CupertinoIcons.gobackward_75,
    90 => CupertinoIcons.gobackward_90,
    _ => CupertinoIcons.gobackward,
  };

  IconData get _skipForwardIcon => switch (skipSeconds) {
    10 => CupertinoIcons.goforward_10,
    15 => CupertinoIcons.goforward_15,
    30 => CupertinoIcons.goforward_30,
    45 => CupertinoIcons.goforward_45,
    60 => CupertinoIcons.goforward_60,
    75 => CupertinoIcons.goforward_75,
    90 => CupertinoIcons.goforward_90,
    _ => CupertinoIcons.goforward,
  };

  @override
  Widget build(BuildContext context) {
    final labelPrimary = GlassTheme.colorsOf(context).labelPrimary;
    final skipIconSize = skipButtonSize <= 36 ? 19.0 : 20.0;
    final playIconSize = playButtonSize <= 44 ? 24.0 : 26.0;

    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (leadingWing != null)
            Align(alignment: Alignment.centerLeft, child: leadingWing!),
          Align(
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassIconButton(
                  size: skipButtonSize,
                  semanticLabel: 'Back ${skipSeconds}s',
                  surfaceStyle: GlassSurfaceStyle.solid,
                  icon: Icon(
                    _skipBackwardIcon,
                    size: skipIconSize,
                    color: labelPrimary,
                  ),
                  onPressed: onSkipBackward,
                ),
                const SizedBox(width: 14),
                GlassIconButton(
                  size: playButtonSize,
                  semanticLabel: isPlaying ? 'Pause' : 'Play',
                  surfaceStyle: GlassSurfaceStyle.solid,
                  icon: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: playIconSize,
                    color: labelPrimary,
                  ),
                  onPressed: onTogglePlay,
                ),
                const SizedBox(width: 14),
                GlassIconButton(
                  size: skipButtonSize,
                  semanticLabel: 'Forward ${skipSeconds}s',
                  surfaceStyle: GlassSurfaceStyle.solid,
                  icon: Icon(
                    _skipForwardIcon,
                    size: skipIconSize,
                    color: labelPrimary,
                  ),
                  onPressed: onSkipForward,
                ),
              ],
            ),
          ),
          if (trailingWing != null)
            Align(alignment: Alignment.centerRight, child: trailingWing!),
        ],
      ),
    );
  }
}

/// Compact solid-well wing pill (e.g. `1×`, `Clip`, `End A–B`) placed inside
/// a Liquid Glass media dock (zero glass-on-glass stacking).
class MediaDockWingPill extends StatelessWidget {
  const MediaDockWingPill({
    super.key,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            color: active
                ? colors.accent.withValues(alpha: 0.22)
                : colors.trackFill,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: active ? colors.accentLink : colors.labelPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
