import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../source/comic_page_source.dart';

/// Approved Tabletop / Book-Pose companion deck for Manga Reader built on
/// `liquid_glass_suite` (`GlassSegmentedControl`, `GlassIconButton`) +
/// `adaptive_fold_kit` (`GlassPinchColumnZoom`).
class TabletopReaderDeck extends StatefulWidget {
  const TabletopReaderDeck({
    super.key,
    required this.chapters,
    required this.bookmarks,
    required this.pageCount,
    required this.currentPage,
    required this.pageThumbBuilder,
    required this.onJumpToPage,
    this.onToggleBookmarkCurrentPage,
    this.isCurrentPageBookmarked = false,
    this.pageGridColumns = 6,
    this.onPageGridColumnsChanged,
    this.initialTab = 0,
    this.tabIndex,
    this.onTabChanged,
  });

  final List<ComicChapter> chapters;
  final List<ComicPageBookmark> bookmarks;
  final int pageCount;
  final int currentPage;
  final Widget Function(BuildContext context, int pageIndex) pageThumbBuilder;
  final ValueChanged<int> onJumpToPage;
  final VoidCallback? onToggleBookmarkCurrentPage;
  final bool isCurrentPageBookmarked;
  final int pageGridColumns;
  final ValueChanged<int>? onPageGridColumnsChanged;
  final int initialTab;
  final int? tabIndex;
  final ValueChanged<int>? onTabChanged;

  @override
  State<TabletopReaderDeck> createState() => _TabletopReaderDeckState();
}

class _TabletopReaderDeckState extends State<TabletopReaderDeck> {
  late int _internalTab = widget.initialTab.clamp(0, 2);

  int get _activeTab => (widget.tabIndex ?? _internalTab).clamp(0, 2);

  void _selectTab(int next) {
    final clamped = next.clamp(0, 2);
    if (widget.tabIndex == null) {
      setState(() => _internalTab = clamped);
    }
    widget.onTabChanged?.call(clamped);
  }

  static const _segments = [
    GlassSegment(label: 'Chapters'),
    GlassSegment(label: 'Bookmarks'),
    GlassSegment(label: 'Pages'),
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
              if (widget.onToggleBookmarkCurrentPage != null) ...[
                const SizedBox(width: 8),
                GlassIconButton(
                  size: 38,
                  semanticLabel: widget.isCurrentPageBookmarked
                      ? 'Remove Bookmark'
                      : 'Bookmark Page',
                  surfaceStyle: GlassSurfaceStyle.solid,
                  icon: GlassIcon.bookmark(
                    size: 16,
                    filled: widget.isCurrentPageBookmarked,
                    color: widget.isCurrentPageBookmarked
                        ? GlassTheme.colorsOf(context).accent
                        : labelPrimary,
                  ),
                  onPressed: widget.onToggleBookmarkCurrentPage,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: switch (activeTab) {
              0 => _ChaptersTab(
                chapters: widget.chapters,
                pageCount: widget.pageCount,
                currentPage: widget.currentPage,
                onJumpToPage: widget.onJumpToPage,
              ),
              1 => _BookmarksTab(
                bookmarks: widget.bookmarks,
                currentPage: widget.currentPage,
                pageThumbBuilder: widget.pageThumbBuilder,
                onJumpToPage: widget.onJumpToPage,
              ),
              _ => _PagesGridTab(
                pageCount: widget.pageCount,
                currentPage: widget.currentPage,
                pageGridColumns: widget.pageGridColumns,
                onPageGridColumnsChanged: widget.onPageGridColumnsChanged,
                pageThumbBuilder: widget.pageThumbBuilder,
                onJumpToPage: widget.onJumpToPage,
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _ChaptersTab extends StatelessWidget {
  const _ChaptersTab({
    required this.chapters,
    required this.pageCount,
    required this.currentPage,
    required this.onJumpToPage,
  });

  final List<ComicChapter> chapters;
  final int pageCount;
  final int currentPage;
  final ValueChanged<int> onJumpToPage;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final labelPrimary = colors.labelPrimary;
    final labelSecondary = colors.labelSecondary;
    final accent = colors.accent;

    if (chapters.isEmpty) {
      return Center(
        child: Text(
          'Single volume · $pageCount pages',
          style: TextStyle(fontSize: 14, color: labelSecondary),
        ),
      );
    }
    return GlassLayer(
      child: ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: chapters.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (_, index) {
          final ch = chapters[index];
          final isCurrent =
              currentPage >= ch.startPageIndex &&
              currentPage < ch.startPageIndex + ch.pageCount;
          return Semantics(
            button: true,
            selected: isCurrent,
            label: '${ch.title}, ${ch.pageCount} pages',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onJumpToPage(ch.startPageIndex),
              child: GlassContainer(
                shape: const LiquidRoundedSuperellipse(borderRadius: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                tintColor: isCurrent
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
                              ch.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: isCurrent
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: ch.isRead && !isCurrent
                                    ? labelSecondary
                                    : labelPrimary,
                              ),
                            ),
                            if (ch.subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                ch.subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: labelSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? (isDark
                                    ? const Color(0x38FFFFFF)
                                    : accent.withValues(alpha: 0.16))
                              : colors.trackFill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${ch.pageCount}p',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isCurrent
                                ? (isDark ? labelPrimary : accent)
                                : labelSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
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

class _BookmarksTab extends StatelessWidget {
  const _BookmarksTab({
    required this.bookmarks,
    required this.currentPage,
    required this.pageThumbBuilder,
    required this.onJumpToPage,
  });

  final List<ComicPageBookmark> bookmarks;
  final int currentPage;
  final Widget Function(BuildContext context, int pageIndex) pageThumbBuilder;
  final ValueChanged<int> onJumpToPage;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final labelPrimary = colors.labelPrimary;
    final labelSecondary = colors.labelSecondary;
    final accent = colors.accent;

    if (bookmarks.isEmpty) {
      return Center(
        child: Text(
          'No bookmarked pages yet',
          style: TextStyle(fontSize: 14, color: labelSecondary),
        ),
      );
    }
    return GlassLayer(
      child: ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: bookmarks.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, index) {
          final bm = bookmarks[index];
          final isCurrent = bm.pageIndex == currentPage;
          return Semantics(
            button: true,
            selected: isCurrent,
            label: '${bm.title}, page ${bm.pageIndex + 1}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onJumpToPage(bm.pageIndex),
              child: GlassContainer(
                shape: const LiquidRoundedSuperellipse(borderRadius: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                tintColor: isCurrent
                    ? accent.withValues(alpha: isDark ? 0.36 : 0.24)
                    : null,
                child: InheritedGlassSurfaceStyle(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 34,
                          height: 48,
                          child: pageThumbBuilder(context, bm.pageIndex),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bm.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: labelPrimary,
                              ),
                            ),
                            if (bm.note != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                bm.note!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: labelSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? (isDark
                                    ? const Color(0x38FFFFFF)
                                    : accent.withValues(alpha: 0.16))
                              : colors.trackFill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Page ${bm.pageIndex + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isCurrent
                                ? (isDark ? labelPrimary : accent)
                                : labelSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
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

class _PagesGridTab extends StatelessWidget {
  const _PagesGridTab({
    required this.pageCount,
    required this.currentPage,
    required this.pageGridColumns,
    required this.onPageGridColumnsChanged,
    required this.pageThumbBuilder,
    required this.onJumpToPage,
  });

  final int pageCount;
  final int currentPage;
  final int pageGridColumns;
  final ValueChanged<int>? onPageGridColumnsChanged;
  final Widget Function(BuildContext context, int pageIndex) pageThumbBuilder;
  final ValueChanged<int> onJumpToPage;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final cardBorder = colors.cardBorder;
    final accent = colors.accent;
    final cols = pageGridColumns.clamp(4, 8);

    return GlassPinchColumnZoom(
      columns: cols,
      minColumns: 4,
      maxColumns: 8,
      step: 2,
      onColumnsChanged: onPageGridColumnsChanged,
      child: GridView.builder(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
          childAspectRatio: 0.68,
        ),
        itemCount: pageCount,
        itemBuilder: (ctx, index) {
          final isCurrent = index == currentPage;
          return Semantics(
            button: true,
            selected: isCurrent,
            label: 'Page ${index + 1}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onJumpToPage(index),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isCurrent ? accent : cardBorder,
                    width: isCurrent ? 2.0 : 0.6,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    pageThumbBuilder(ctx, index),
                    Positioned(
                      right: 3,
                      bottom: 3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4.5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? accent
                              : Colors.black.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
