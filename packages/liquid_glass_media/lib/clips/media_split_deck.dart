import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../models/media_models.dart';

/// Approved Tabletop / Book-Pose companion deck for Video & Audio players:
/// switches cleanly between **Clips** (saved A–B ranges & timestamps with
/// loop toggle — zero filmstrip waste) and **Transcript** (searchable synced
/// cues).
class MediaSplitDeck extends StatefulWidget {
  const MediaSplitDeck({
    super.key,
    required this.clips,
    required this.cues,
    required this.currentSeconds,
    this.selectedClipId,
    this.onSelectClip,
    this.onToggleLoopClip,
    this.onAddClip,
    this.onTapCue,
    this.initialTab = 0,
    this.tabIndex,
    this.onTabChanged,
  });

  final List<MediaClipBookmark> clips;
  final List<MediaTranscriptCue> cues;
  final double currentSeconds;
  final String? selectedClipId;
  final ValueChanged<MediaClipBookmark>? onSelectClip;
  final ValueChanged<MediaClipBookmark>? onToggleLoopClip;
  final VoidCallback? onAddClip;
  final ValueChanged<MediaTranscriptCue>? onTapCue;
  final int initialTab;
  final int? tabIndex;
  final ValueChanged<int>? onTabChanged;

  @override
  State<MediaSplitDeck> createState() => _MediaSplitDeckState();
}

class _MediaSplitDeckState extends State<MediaSplitDeck> {
  late int _internalTab = widget.initialTab.clamp(0, 1);

  int get _activeTab => (widget.tabIndex ?? _internalTab).clamp(0, 1);

  void _selectTab(int next) {
    final clamped = next.clamp(0, 1);
    if (widget.tabIndex == null) {
      setState(() => _internalTab = clamped);
    }
    widget.onTabChanged?.call(clamped);
  }

  static const _segments = [
    GlassSegment(label: 'Clips'),
    GlassSegment(label: 'Transcript'),
  ];

  @override
  Widget build(BuildContext context) {
    final labelPrimary = GlassTheme.colorsOf(context).labelPrimary;
    final activeTab = _activeTab;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: GlassSegmentedControl(
                  segments: _segments,
                  selectedIndex: activeTab,
                  onSegmentSelected: _selectTab,
                  height: 38,
                ),
              ),
              if (activeTab == 0 && widget.onAddClip != null) ...[
                const SizedBox(width: 8),
                GlassIconButton(
                  size: 38,
                  semanticLabel: 'Save Clip',
                  surfaceStyle: GlassSurfaceStyle.solid,
                  icon: GlassIcon.bookmark(size: 16, color: labelPrimary),
                  onPressed: widget.onAddClip,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: activeTab == 0
                ? _ClipsTab(
                    clips: widget.clips,
                    selectedClipId: widget.selectedClipId,
                    onSelectClip: widget.onSelectClip,
                    onToggleLoopClip: widget.onToggleLoopClip,
                  )
                : _TranscriptTab(
                    cues: widget.cues,
                    currentSeconds: widget.currentSeconds,
                    onTapCue: widget.onTapCue,
                  ),
          ),
        ],
      ),
    );
  }
}

class _ClipsTab extends StatelessWidget {
  const _ClipsTab({
    required this.clips,
    required this.selectedClipId,
    required this.onSelectClip,
    required this.onToggleLoopClip,
  });

  final List<MediaClipBookmark> clips;
  final String? selectedClipId;
  final ValueChanged<MediaClipBookmark>? onSelectClip;
  final ValueChanged<MediaClipBookmark>? onToggleLoopClip;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final labelPrimary = colors.labelPrimary;
    final labelSecondary = colors.labelSecondary;
    final trackFill = colors.trackFill;
    final accent = colors.accent;

    if (clips.isEmpty) {
      return Center(
        child: Text(
          'No saved clips yet',
          style: TextStyle(fontSize: 14, color: labelSecondary),
        ),
      );
    }
    return GlassLayer(
      child: ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: clips.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, index) {
          final clip = clips[index];
          final selected = clip.id == selectedClipId;
          return Semantics(
            button: onSelectClip != null,
            selected: selected,
            label: '${clip.title}, ${clip.formattedRange()}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onSelectClip != null ? () => onSelectClip!(clip) : null,
              child: GlassContainer(
                shape: const LiquidRoundedSuperellipse(borderRadius: 18),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                tintColor: selected
                    ? accent.withValues(alpha: isDark ? 0.36 : 0.24)
                    : null,
                child: InheritedGlassSurfaceStyle(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              clip.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.15,
                                color: labelPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              clip.formattedRange(),
                              style: TextStyle(
                                fontSize: 12,
                                color: selected
                                    ? (isDark ? labelPrimary : accent)
                                    : labelSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (clip.isRange && onToggleLoopClip != null)
                        Semantics(
                          button: true,
                          selected: clip.isLooping,
                          label: clip.isLooping ? 'Disable loop' : 'Loop clip',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onToggleLoopClip!(clip),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: clip.isLooping
                                    ? accent.withValues(
                                        alpha: isDark ? 0.36 : 0.22,
                                      )
                                    : trackFill,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.repeat_rounded,
                                size: 16,
                                color: clip.isLooping
                                    ? (isDark ? labelPrimary : accent)
                                    : labelSecondary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TranscriptTab extends StatelessWidget {
  const _TranscriptTab({
    required this.cues,
    required this.currentSeconds,
    required this.onTapCue,
  });

  final List<MediaTranscriptCue> cues;
  final double currentSeconds;
  final ValueChanged<MediaTranscriptCue>? onTapCue;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final labelPrimary = colors.labelPrimary;
    final labelSecondary = colors.labelSecondary;
    final accent = colors.accent;

    if (cues.isEmpty) {
      return Center(
        child: Text(
          'No transcript available',
          style: TextStyle(fontSize: 14, color: labelSecondary),
        ),
      );
    }
    return GlassLayer(
      child: ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: cues.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (_, index) {
          final cue = cues[index];
          final active = cue.containsTime(currentSeconds);
          return Semantics(
            button: onTapCue != null,
            selected: active,
            label: cue.primaryText,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTapCue != null ? () => onTapCue!(cue) : null,
              child: GlassContainer(
                shape: const LiquidRoundedSuperellipse(borderRadius: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                tintColor: active
                    ? accent.withValues(alpha: isDark ? 0.36 : 0.24)
                    : null,
                child: InheritedGlassSurfaceStyle(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cue.primaryText,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: labelPrimary,
                        ),
                      ),
                      if (cue.secondaryText != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          cue.secondaryText!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: labelSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
