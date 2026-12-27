import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../controls/book_leaf_scrubber.dart';
import '../controls/reader_settings_controller.dart';
import '../controls/reader_settings_popover.dart';
import '../controls/reader_title_pill.dart';
import '../layout/spread_layout_engine.dart';
import '../source/comic_page_source.dart';
import 'manga_page_stage.dart';

/// Top floating Liquid Glass navigation bar for [AdaptiveMangaReader].
class ReaderTopHudBar extends StatelessWidget {
  const ReaderTopHudBar({
    super.key,
    required this.hudVisible,
    required this.isLightBackdrop,
    required this.title,
    required this.currentPage,
    required this.totalPages,
    required this.isCurrentPageBookmarked,
    required this.bookmarks,
    required this.chapters,
    required this.trailingActions,
    required this.settingsController,
    required this.onToggleBookmarkCurrentPage,
    required this.onJumpToPage,
    this.onClose,
  });

  final bool hudVisible;
  final bool isLightBackdrop;
  final String title;
  final int currentPage;
  final int totalPages;
  final bool isCurrentPageBookmarked;
  final List<ComicPageBookmark> bookmarks;
  final List<ComicChapter> chapters;
  final List<Widget> trailingActions;
  final ReaderSettingsController settingsController;
  final VoidCallback? onClose;
  final VoidCallback onToggleBookmarkCurrentPage;
  final ValueChanged<int> onJumpToPage;

  @override
  Widget build(BuildContext context) {
    final chromeFg = isLightBackdrop
        ? GlassColors.light.labelPrimary
        : Colors.white;
    return GlassMaterialize(
      visible: hudVisible,
      scaleFrom: 1.04,
      maintainState: false,
      child: GlassLayer(
        blendAmount: 24.0,
        child: Row(
          children: [
            GlassIconButton(
              semanticLabel: 'Back',
              icon: GlassIcon.chevronLeft(size: 18, color: chromeFg),
              onPressed: onClose ?? () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: ReaderTitlePill(
                  title: title,
                  clear: !isLightBackdrop,
                  currentPage: currentPage,
                  totalPages: totalPages,
                  isCurrentPageBookmarked: isCurrentPageBookmarked,
                  bookmarks: bookmarks,
                  chapters: chapters,
                  onToggleBookmarkCurrentPage: onToggleBookmarkCurrentPage,
                  onJumpToPage: onJumpToPage,
                ),
              ),
            ),
            const SizedBox(width: 6),
            ...trailingActions,
            GlassPopover(
              popoverWidth: 316,
              popoverBorderRadius: 30,
              inPlaceMorph: true,
              alignment: GlassMenuAlignment.bottomRight,
              semanticLabel: 'Reader Settings',
              triggerBuilder: (_, toggle) => GlassIconButton(
                semanticLabel: 'Reader Settings',
                icon: GlassIcon.sliders(size: 18, color: chromeFg),
                onPressed: toggle,
              ),
              contentBuilder: (_, _) => InheritedGlassSurfaceStyle(
                surfaceStyle: GlassSurfaceStyle.solid,
                child: ReaderSettingsPopoverContent.controlled(
                  controller: settingsController,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom floating horizontal book-leaf scrubber overlay for [AdaptiveMangaReader].
class ReaderBottomScrubberOverlay extends StatelessWidget {
  const ReaderBottomScrubberOverlay({
    super.key,
    required this.hudVisible,
    required this.source,
    required this.slots,
    required this.activeSlotIndex,
    required this.reversed,
    required this.onJumpToSlot,
  });

  final bool hudVisible;
  final ComicPageSource source;
  final List<PageSpreadSlot> slots;
  final int activeSlotIndex;
  final bool reversed;
  final ValueChanged<PageSpreadSlot> onJumpToSlot;

  @override
  Widget build(BuildContext context) {
    return GlassMaterialize(
      visible: hudVisible,
      scaleFrom: 1.04,
      maintainState: false,
      child: LiquidGlassBookLeafScrubber(
        slots: [
          for (final s in slots)
            LiquidGlassBookLeafSlot(
              primaryIndex: s.primaryIndex,
              secondaryIndex: s.secondaryIndex,
              isWideSpread: s.isWideSpread,
            ),
        ],
        activeSlotIndex: activeSlotIndex,
        totalPages: source.pageCount,
        reversed: reversed,
        onSlotChanged: (idx) {
          if (idx >= 0 && idx < slots.length) {
            onJumpToSlot(slots[idx]);
          }
        },
        pagePreviewBuilder: (ctx, pageIndex) => ComicPageThumbnail(
          source: source,
          pageIndex: pageIndex,
          placeholder: ColoredBox(
            color: const Color(0xFF1A1C24),
            child: Center(
              child: Text(
                '${pageIndex + 1}',
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
