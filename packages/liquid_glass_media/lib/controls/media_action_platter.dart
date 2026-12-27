import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../captions/dual_captions_menu.dart';
import '../clips/clip_bookmarks_popover.dart';
import '../models/media_models.dart';

/// Shared top-right `[Bookmark]` + merged `[Captions | Mute]` Liquid Glass
/// media action cluster used by both Audio and Video players, with bidirectional
/// morphing into [ClipBookmarksPopoverContent] and [DualCaptionsMenu].
class MediaActionPlatter extends StatelessWidget {
  const MediaActionPlatter({
    super.key,
    required this.currentSeconds,
    required this.pendingMarkStartSeconds,
    required this.clips,
    required this.selectedClipId,
    required this.tracks,
    required this.primaryTrackId,
    required this.secondaryTrackId,
    required this.muted,
    required this.onMarkPoint,
    required this.onMarkRangeToggle,
    required this.onSelectClip,
    required this.onToggleLoopClip,
    required this.onDeleteClip,
    required this.onSelectPrimaryTrack,
    required this.onToggleSecondaryTrack,
    required this.onMoreLanguages,
    required this.onImportSubtitles,
    required this.onToggleMute,
    this.clear = false,
  });

  final double currentSeconds;
  final double? pendingMarkStartSeconds;
  final List<MediaClipBookmark> clips;
  final String? selectedClipId;
  final List<CaptionTrackOption> tracks;
  final String? primaryTrackId;
  final String? secondaryTrackId;
  final bool muted;
  final VoidCallback onMarkPoint;
  final VoidCallback onMarkRangeToggle;
  final ValueChanged<MediaClipBookmark> onSelectClip;
  final ValueChanged<MediaClipBookmark> onToggleLoopClip;
  final ValueChanged<MediaClipBookmark> onDeleteClip;
  final ValueChanged<String?> onSelectPrimaryTrack;
  final ValueChanged<String?> onToggleSecondaryTrack;
  final VoidCallback onMoreLanguages;
  final VoidCallback onImportSubtitles;
  final VoidCallback onToggleMute;
  final bool clear;

  Widget _buildPillIcons({
    required Color captionsColor,
    required Color muteColor,
  }) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 38,
        height: 36,
        child: Center(
          child: GlassIcon.captions(size: 17, color: captionsColor),
        ),
      ),
      SizedBox(
        width: 38,
        height: 36,
        child: Center(
          child: Icon(
            muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            size: 18,
            color: muteColor,
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final fg = clear ? Colors.white : colors.labelPrimary;
    final accent = colors.accent;
    final captionsColor = primaryTrackId != null ? accent : fg;
    final hasSelectedClip =
        selectedClipId != null && clips.any((c) => c.id == selectedClipId);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassPopover(
          popoverWidth: 268,
          popoverBorderRadius: 30,
          inPlaceMorph: true,
          alignment: GlassMenuAlignment.bottomRight,
          semanticLabel: 'Bookmarks',
          triggerBuilder: (_, toggle) => GlassIconButton(
            semanticLabel: 'Bookmarks',
            icon: GlassIcon.bookmark(
              size: 17,
              filled: hasSelectedClip,
              color: hasSelectedClip ? accent : fg,
            ),
            onPressed: toggle,
          ),
          contentBuilder: (_, close) => InheritedGlassSurfaceStyle(
            surfaceStyle: GlassSurfaceStyle.solid,
            child: ClipBookmarksPopoverContent(
              currentSeconds: currentSeconds,
              pendingMarkStartSeconds: pendingMarkStartSeconds,
              clips: clips,
              selectedClipId: selectedClipId,
              onMarkPoint: () {
                close();
                onMarkPoint();
              },
              onMarkRangeToggle: () {
                close();
                onMarkRangeToggle();
              },
              onSelectClip: (c) {
                close();
                onSelectClip(c);
              },
              onToggleLoop: onToggleLoopClip,
              onDeleteClip: onDeleteClip,
            ),
          ),
        ),
        const SizedBox(width: 6),
        GlassMorphPillHost(
          placeholderBuilder: (_) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _buildPillIcons(captionsColor: captionsColor, muteColor: fg),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassPopover(
                inPlaceMorph: true,
                popoverWidth: 256,
                popoverBorderRadius: 30,
                alignment: GlassMenuAlignment.bottomRight,
                semanticLabel: 'Captions',
                triggerBuilder: (_, toggle) => Semantics(
                  button: true,
                  label: 'Captions',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: toggle,
                    child: SizedBox(
                      width: 38,
                      height: 36,
                      child: Center(
                        child: GlassIcon.captions(
                          size: 17,
                          color: captionsColor,
                        ),
                      ),
                    ),
                  ),
                ),
                contentBuilder: (_, close) => InheritedGlassSurfaceStyle(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  child: DualCaptionsMenu(
                    tracks: tracks,
                    primaryTrackId: primaryTrackId,
                    secondaryTrackId: secondaryTrackId,
                    onSelectPrimary: (id) {
                      onSelectPrimaryTrack(id);
                      if (id == null) close();
                    },
                    onToggleSecondary: onToggleSecondaryTrack,
                    onMoreLanguages: () {
                      close();
                      onMoreLanguages();
                    },
                    onImportSubtitles: () {
                      close();
                      onImportSubtitles();
                    },
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: muted ? 'Unmute' : 'Mute',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onToggleMute,
                  child: SizedBox(
                    width: 38,
                    height: 36,
                    child: Center(
                      child: Icon(
                        muted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        size: 18,
                        color: fg,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
