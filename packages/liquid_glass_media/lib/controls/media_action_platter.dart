import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../captions/dual_captions_menu.dart';
import '../clips/clip_bookmarks_popover.dart';
import '../models/media_models.dart';

/// Shared top-right `[Bookmark]` + merged `[Captions | Mute]` (and optional
/// `[More]`) Liquid Glass media action cluster used by both Audio and Video
/// players, with bidirectional morphing into [ClipBookmarksPopoverContent],
/// [DualCaptionsMenu], and playback options.
class MediaActionPlatter extends StatelessWidget {
  const MediaActionPlatter({
    super.key,
    required this.currentSeconds,
    this.currentSecondsListenable,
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
    this.playbackRate,
    this.playbackRatePresets = const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0],
    this.onPlaybackRateChanged,
    this.audioTracks = const [],
    this.selectedAudioTrackId,
    this.onSelectAudioTrack,
    this.videoFitMode,
    this.onVideoFitModeChanged,
    this.overflowActions = const [],
    this.clear = false,
  });

  final double currentSeconds;

  /// Optional live playback position forwarded to
  /// [ClipBookmarksPopoverContent] so opening Clip Bookmarks tracks live
  /// timestamps without rebuilding the surrounding platter chrome.
  final ValueListenable<double>? currentSecondsListenable;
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
  final double? playbackRate;
  final List<double> playbackRatePresets;
  final ValueChanged<double>? onPlaybackRateChanged;
  final List<AudioTrackOption> audioTracks;
  final String? selectedAudioTrackId;
  final ValueChanged<String>? onSelectAudioTrack;
  final MediaVideoFitMode? videoFitMode;
  final ValueChanged<MediaVideoFitMode>? onVideoFitModeChanged;
  final List<MediaOverflowAction> overflowActions;
  final bool clear;

  bool get _hasSpeedSection =>
      onPlaybackRateChanged != null && playbackRatePresets.isNotEmpty;

  bool get _hasFitSection =>
      videoFitMode != null && onVideoFitModeChanged != null;

  bool get _hasAudioTracksSection =>
      audioTracks.isNotEmpty && onSelectAudioTrack != null;

  bool get _hasMoreOptions =>
      _hasSpeedSection ||
      _hasFitSection ||
      _hasAudioTracksSection ||
      overflowActions.isNotEmpty;

  Widget _buildPillIcons({
    required Color captionsColor,
    required Color muteColor,
    required bool showMore,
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
      if (showMore)
        SizedBox(
          width: 38,
          height: 36,
          child: Center(child: GlassIcon.ellipsis(size: 17, color: muteColor)),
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
    final showMore = _hasMoreOptions;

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
              currentSecondsListenable: currentSecondsListenable,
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
            child: _buildPillIcons(
              captionsColor: captionsColor,
              muteColor: fg,
              showMore: showMore,
            ),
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
              if (showMore)
                GlassPopover(
                  inPlaceMorph: true,
                  popoverWidth: 268,
                  popoverBorderRadius: 30,
                  alignment: GlassMenuAlignment.bottomRight,
                  semanticLabel: 'More Options',
                  triggerBuilder: (_, toggle) => Semantics(
                    button: true,
                    label: 'More Options',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: toggle,
                      child: SizedBox(
                        width: 38,
                        height: 36,
                        child: Center(
                          child: GlassIcon.ellipsis(size: 17, color: fg),
                        ),
                      ),
                    ),
                  ),
                  contentBuilder: (_, close) => InheritedGlassSurfaceStyle(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    child: _MediaMoreOptionsPopover(
                      playbackRate: playbackRate ?? 1.0,
                      playbackRatePresets: _hasSpeedSection
                          ? playbackRatePresets
                          : const [],
                      onPlaybackRateChanged: _hasSpeedSection
                          ? (rate) {
                              close();
                              onPlaybackRateChanged!(rate);
                            }
                          : null,
                      videoFitMode: _hasFitSection ? videoFitMode : null,
                      onVideoFitModeChanged: _hasFitSection
                          ? onVideoFitModeChanged
                          : null,
                      audioTracks: _hasAudioTracksSection
                          ? audioTracks
                          : const [],
                      selectedAudioTrackId: selectedAudioTrackId,
                      onSelectAudioTrack: _hasAudioTracksSection
                          ? (id) {
                              close();
                              onSelectAudioTrack!(id);
                            }
                          : null,
                      overflowActions: overflowActions,
                      onClose: close,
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

class _MediaMoreOptionsPopover extends StatelessWidget {
  const _MediaMoreOptionsPopover({
    required this.playbackRate,
    required this.playbackRatePresets,
    required this.onPlaybackRateChanged,
    required this.videoFitMode,
    required this.onVideoFitModeChanged,
    required this.audioTracks,
    required this.selectedAudioTrackId,
    required this.onSelectAudioTrack,
    required this.overflowActions,
    required this.onClose,
  });

  final double playbackRate;
  final List<double> playbackRatePresets;
  final ValueChanged<double>? onPlaybackRateChanged;
  final MediaVideoFitMode? videoFitMode;
  final ValueChanged<MediaVideoFitMode>? onVideoFitModeChanged;
  final List<AudioTrackOption> audioTracks;
  final String? selectedAudioTrackId;
  final ValueChanged<String>? onSelectAudioTrack;
  final List<MediaOverflowAction> overflowActions;
  final VoidCallback onClose;

  String _formatRate(double rate) {
    final rounded = rate.roundToDouble();
    if ((rate - rounded).abs() < 0.001) {
      return '${rounded.toInt()}×';
    }
    final oneDecimal = (rate * 10).roundToDouble() / 10;
    if ((rate - oneDecimal).abs() < 0.001) {
      return '${oneDecimal.toStringAsFixed(1)}×';
    }
    return '${rate.toStringAsFixed(2)}×';
  }

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final sections = <Widget>[];

    if (onPlaybackRateChanged != null && playbackRatePresets.isNotEmpty) {
      sections.add(
        const GlassMenuSectionHeader(
          title: 'Playback Speed',
          indentForSelectionColumn: false,
        ),
      );
      sections.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final rate in playbackRatePresets)
                _SpeedPresetChip(
                  label: _formatRate(rate),
                  selected: (playbackRate - rate).abs() < 0.001,
                  onTap: () => onPlaybackRateChanged!(rate),
                ),
            ],
          ),
        ),
      );
    }

    if (videoFitMode != null && onVideoFitModeChanged != null) {
      if (sections.isNotEmpty) sections.add(const GlassMenuDivider());
      sections.add(
        const GlassMenuSectionHeader(
          title: 'Aspect Ratio',
          indentForSelectionColumn: false,
        ),
      );
      sections.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: GlassSegmentedControl(
            height: 36,
            segments: [
              for (final mode in MediaVideoFitMode.values)
                GlassSegment(label: mode.label),
            ],
            selectedIndex: videoFitMode!.index,
            onSegmentSelected: (idx) =>
                onVideoFitModeChanged!(MediaVideoFitMode.values[idx]),
          ),
        ),
      );
    }

    if (audioTracks.isNotEmpty && onSelectAudioTrack != null) {
      if (sections.isNotEmpty) sections.add(const GlassMenuDivider());
      sections.add(
        const GlassMenuSectionHeader(
          title: 'Audio Track',
          indentForSelectionColumn: false,
        ),
      );
      for (final track in audioTracks) {
        sections.add(
          GlassMenuItem(
            title: track.label,
            isSelected: track.id == selectedAudioTrackId,
            trailing: track.codecBadge != null
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.trackFill,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      track.codecBadge!,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: colors.labelSecondary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  )
                : null,
            onTap: () => onSelectAudioTrack!(track.id),
          ),
        );
      }
    }

    if (overflowActions.isNotEmpty) {
      if (sections.isNotEmpty) sections.add(const GlassMenuDivider());
      for (final action in overflowActions) {
        sections.add(
          GlassMenuItem(
            title: action.label,
            icon: action.icon,
            isDestructive: action.isDestructive,
            enabled: action.enabled,
            onTap: action.enabled
                ? () {
                    onClose();
                    action.onSelected();
                  }
                : null,
          ),
        );
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: sections,
      ),
    );
  }
}

class _SpeedPresetChip extends StatelessWidget {
  const _SpeedPresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Speed $label',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: ShapeDecoration(
            shape: const RoundedSuperellipseBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            color: selected
                ? colors.accent.withValues(alpha: 0.22)
                : colors.trackFill,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? colors.accent : colors.labelPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
