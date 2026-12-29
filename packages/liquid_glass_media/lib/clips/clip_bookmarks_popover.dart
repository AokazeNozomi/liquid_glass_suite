import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../models/media_models.dart';
import '../models/media_time_format.dart';

/// Shared smoked-crystal Clip Bookmarks popover morphed from the top-right
/// `[Bookmark | Captions | Mute]` cluster in both Video and Audio players.
class ClipBookmarksPopoverContent extends StatelessWidget {
  const ClipBookmarksPopoverContent({
    super.key,
    required this.currentSeconds,
    this.currentSecondsListenable,
    required this.pendingMarkStartSeconds,
    required this.clips,
    required this.selectedClipId,
    required this.onMarkPoint,
    required this.onMarkRangeToggle,
    required this.onSelectClip,
    required this.onToggleLoop,
    required this.onDeleteClip,
  });

  /// Fallback playback position in seconds used when
  /// [currentSecondsListenable] is `null`.
  final double currentSeconds;

  /// Optional live playback position listenable. When provided, only the mark
  /// timestamp labels rebuild—and only when the rounded whole second changes.
  final ValueListenable<double>? currentSecondsListenable;
  final double? pendingMarkStartSeconds;
  final List<MediaClipBookmark> clips;
  final String? selectedClipId;
  final VoidCallback onMarkPoint;
  final VoidCallback onMarkRangeToggle;
  final ValueChanged<MediaClipBookmark> onSelectClip;
  final ValueChanged<MediaClipBookmark> onToggleLoop;
  final ValueChanged<MediaClipBookmark> onDeleteClip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LiveClipMarkActions(
            currentSeconds: currentSeconds,
            currentSecondsListenable: currentSecondsListenable,
            pendingMarkStartSeconds: pendingMarkStartSeconds,
            onMarkPoint: onMarkPoint,
            onMarkRangeToggle: onMarkRangeToggle,
          ),
          if (clips.isNotEmpty) ...[
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: clips.length,
                separatorBuilder: (_, _) => const SizedBox(height: 2),
                itemBuilder: (_, idx) {
                  final clip = clips[idx];
                  final selected = clip.id == selectedClipId;
                  return _ClipBookmarkPopoverRow(
                    clip: clip,
                    selected: selected,
                    onTap: () => onSelectClip(clip),
                    onToggleLoop: () => onToggleLoop(clip),
                    onDelete: () => onDeleteClip(clip),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LiveClipMarkActions extends StatefulWidget {
  const _LiveClipMarkActions({
    required this.currentSeconds,
    required this.currentSecondsListenable,
    required this.pendingMarkStartSeconds,
    required this.onMarkPoint,
    required this.onMarkRangeToggle,
  });

  final double currentSeconds;
  final ValueListenable<double>? currentSecondsListenable;
  final double? pendingMarkStartSeconds;
  final VoidCallback onMarkPoint;
  final VoidCallback onMarkRangeToggle;

  @override
  State<_LiveClipMarkActions> createState() => _LiveClipMarkActionsState();
}

class _LiveClipMarkActionsState extends State<_LiveClipMarkActions> {
  late int _wholeSeconds;

  static int _safeWholeSeconds(double seconds) =>
      seconds.isFinite && seconds > 0 ? seconds.round() : 0;

  int _resolveWholeSeconds() => _safeWholeSeconds(
    widget.currentSecondsListenable?.value ?? widget.currentSeconds,
  );

  @override
  void initState() {
    super.initState();
    _wholeSeconds = _resolveWholeSeconds();
    widget.currentSecondsListenable?.addListener(_handleSecondsChanged);
  }

  @override
  void didUpdateWidget(_LiveClipMarkActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentSecondsListenable != widget.currentSecondsListenable) {
      oldWidget.currentSecondsListenable?.removeListener(_handleSecondsChanged);
      widget.currentSecondsListenable?.addListener(_handleSecondsChanged);
    }
    _wholeSeconds = _resolveWholeSeconds();
  }

  void _handleSecondsChanged() {
    final next = _resolveWholeSeconds();
    if (next != _wholeSeconds && mounted) {
      setState(() => _wholeSeconds = next);
    }
  }

  @override
  void dispose() {
    widget.currentSecondsListenable?.removeListener(_handleSecondsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final labelPrimary = colors.labelPrimary;
    final accent = colors.accent;
    final nowLabel = MediaTimeFormat.format(_wholeSeconds);
    final markingB = widget.pendingMarkStartSeconds != null;
    final rangeLabel = markingB
        ? 'End Clip (${MediaTimeFormat.format(widget.pendingMarkStartSeconds!)} – $nowLabel)'
        : 'Mark A–B Loop';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassMenuItem(
          title: 'Mark $nowLabel',
          icon: GlassIcon.bookmark(size: 16, color: accent),
          onTap: widget.onMarkPoint,
        ),
        GlassMenuItem(
          title: rangeLabel,
          icon: Icon(
            markingB
                ? Icons.check_circle_outline_rounded
                : Icons.repeat_rounded,
            size: 17,
            color: markingB ? accent : labelPrimary,
          ),
          isSelected: markingB,
          onTap: widget.onMarkRangeToggle,
        ),
      ],
    );
  }
}

class _ClipBookmarkPopoverRow extends StatelessWidget {
  const _ClipBookmarkPopoverRow({
    required this.clip,
    required this.selected,
    required this.onTap,
    required this.onToggleLoop,
    required this.onDelete,
  });

  final MediaClipBookmark clip;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onToggleLoop;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final labelPrimary = colors.labelPrimary;
    final labelSecondary = colors.labelSecondary;
    final labelTertiary = colors.labelTertiary;
    final trackFill = colors.trackFill;
    final accent = colors.accent;

    return Semantics(
      button: true,
      selected: selected,
      label: '${clip.title}, ${clip.formattedRange()}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.2)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      clip.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: labelPrimary,
                      ),
                    ),
                    Text(
                      clip.formattedRange(),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: labelSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              if (clip.isRange)
                Semantics(
                  button: true,
                  selected: clip.isLooping,
                  label: clip.isLooping ? 'Stop looping' : 'Loop clip',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onToggleLoop,
                    child: Container(
                      height: 24,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: clip.isLooping ? accent : trackFill,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        clip.isLooping ? 'Looping' : 'A–B',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: clip.isLooping ? Colors.white : labelPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              Semantics(
                button: true,
                label: 'Delete clip',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onDelete,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: GlassIcon.trash(size: 14, color: labelTertiary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
