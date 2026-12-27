import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../controls/page_context_menu.dart';
import '../layout/spread_layout_engine.dart';
import '../source/comic_page_source.dart';
import 'page_overlay_slot.dart';

/// Renders either a single manga page (or split half) or a side-by-side double
/// page spread with optional foldable spine gutter.
class MangaPageStage extends StatelessWidget {
  const MangaPageStage({
    super.key,
    required this.source,
    required this.activeSlot,
    required this.doublePage,
    required this.reversed,
    required this.gutter,
    required this.pageFilter,
    required this.cropBorders,
    required this.bookmarks,
    required this.wideSpreadOverrides,
    required this.onToggleWideSpread,
    this.pageOverlayBuilder,
    this.pageContextMenuBuilder,
    this.onToggleBookmark,
    this.onExportPage,
  });

  final ComicPageSource source;
  final PageSpreadSlot? activeSlot;
  final bool doublePage;
  final bool reversed;
  final double gutter;
  final ReaderPageFilter pageFilter;
  final bool cropBorders;
  final List<ComicPageBookmark> bookmarks;
  final Set<int> wideSpreadOverrides;
  final MangaPageOverlayBuilder? pageOverlayBuilder;
  final PageContextMenuBuilder? pageContextMenuBuilder;
  final ValueChanged<int>? onToggleBookmark;
  final ValueChanged<int> onToggleWideSpread;
  final ValueChanged<int>? onExportPage;

  bool _isBookmarked(int pageIndex) =>
      bookmarks.any((b) => b.pageIndex == pageIndex);

  @override
  Widget build(BuildContext context) {
    final slot = activeSlot;
    if (slot == null) {
      return const Center(
        child: Text('No pages', style: TextStyle(color: Colors.white54)),
      );
    }

    if (!slot.isDouble) {
      return MangaSinglePageView(
        source: source,
        pageIndex: slot.primaryIndex,
        isDoublePageMode: doublePage,
        isBookmarked: _isBookmarked(slot.primaryIndex),
        isWideSpread: wideSpreadOverrides.contains(slot.primaryIndex),
        pageFilter: pageFilter,
        cropBorders: cropBorders,
        splitHalf: slot.splitHalf,
        pageOverlayBuilder: pageOverlayBuilder,
        pageContextMenuBuilder: pageContextMenuBuilder,
        onToggleBookmark: onToggleBookmark,
        onToggleWideSpread: onToggleWideSpread,
        onExportPage: onExportPage,
      );
    }

    final leftIdx = reversed ? slot.secondaryIndex! : slot.primaryIndex;
    final rightIdx = reversed ? slot.primaryIndex : slot.secondaryIndex!;
    return Row(
      children: [
        Expanded(
          child: MangaSinglePageView(
            source: source,
            pageIndex: leftIdx,
            isDoublePageMode: true,
            isBookmarked: _isBookmarked(leftIdx),
            isWideSpread: wideSpreadOverrides.contains(leftIdx),
            pageFilter: pageFilter,
            cropBorders: cropBorders,
            splitHalf: null,
            pageOverlayBuilder: pageOverlayBuilder,
            pageContextMenuBuilder: pageContextMenuBuilder,
            onToggleBookmark: onToggleBookmark,
            onToggleWideSpread: onToggleWideSpread,
            onExportPage: onExportPage,
          ),
        ),
        if (gutter > 0) SizedBox(width: gutter),
        Expanded(
          child: MangaSinglePageView(
            source: source,
            pageIndex: rightIdx,
            isDoublePageMode: true,
            isBookmarked: _isBookmarked(rightIdx),
            isWideSpread: wideSpreadOverrides.contains(rightIdx),
            pageFilter: pageFilter,
            cropBorders: cropBorders,
            splitHalf: null,
            pageOverlayBuilder: pageOverlayBuilder,
            pageContextMenuBuilder: pageContextMenuBuilder,
            onToggleBookmark: onToggleBookmark,
            onToggleWideSpread: onToggleWideSpread,
            onExportPage: onExportPage,
          ),
        ),
      ],
    );
  }
}

/// Renders one manga page with optional half-crop, border crop, color filter,
/// overlay slot, and per-page context menu host.
class MangaSinglePageView extends StatelessWidget {
  const MangaSinglePageView({
    super.key,
    required this.source,
    required this.pageIndex,
    required this.isDoublePageMode,
    required this.isBookmarked,
    required this.isWideSpread,
    required this.pageFilter,
    required this.cropBorders,
    required this.splitHalf,
    required this.onToggleWideSpread,
    this.pageOverlayBuilder,
    this.pageContextMenuBuilder,
    this.onToggleBookmark,
    this.onExportPage,
  });

  final ComicPageSource source;
  final int pageIndex;
  final bool isDoublePageMode;
  final bool isBookmarked;
  final bool isWideSpread;
  final ReaderPageFilter pageFilter;
  final bool cropBorders;
  final PageSplitHalf? splitHalf;
  final MangaPageOverlayBuilder? pageOverlayBuilder;
  final PageContextMenuBuilder? pageContextMenuBuilder;
  final ValueChanged<int>? onToggleBookmark;
  final ValueChanged<int> onToggleWideSpread;
  final ValueChanged<int>? onExportPage;

  @override
  Widget build(BuildContext context) {
    Widget art = ComicPageImage(
      source: source,
      pageIndex: pageIndex,
      placeholder: Center(
        child: Text(
          'Page ${pageIndex + 1}',
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
      ),
    );

    if (splitHalf != null) {
      art = ClipRect(
        child: Align(
          alignment: splitHalf == PageSplitHalf.left
              ? Alignment.centerLeft
              : Alignment.centerRight,
          widthFactor: 0.5,
          child: art,
        ),
      );
    }

    if (cropBorders) {
      art = ClipRect(child: Transform.scale(scale: 1.06, child: art));
    }

    final matrix = pageFilter.colorMatrix;
    final filtered = matrix != null
        ? ColorFiltered(colorFilter: ColorFilter.matrix(matrix), child: art)
        : art;

    final withOverlay = PageOverlaySlot(
      pageIndex: pageIndex,
      page: filtered,
      overlayBuilder: pageOverlayBuilder,
    );

    return MangaPageContextMenuHost(
      pageIndex: pageIndex,
      isDoublePageMode: isDoublePageMode,
      isBookmarked: isBookmarked,
      isWideSpread: isWideSpread,
      onToggleBookmark: onToggleBookmark != null
          ? () => onToggleBookmark!(pageIndex)
          : null,
      onToggleWideSpread: () => onToggleWideSpread(pageIndex),
      onExportPage: onExportPage != null
          ? () => onExportPage!(pageIndex)
          : null,
      nativeBuilder: pageContextMenuBuilder,
      child: withOverlay,
    );
  }
}

/// Renders a downsampled page thumbnail from
/// [ComicPageSource.buildThumbnailWidget] when provided, falling back to
/// [ComicPageImage].
class ComicPageThumbnail extends StatelessWidget {
  const ComicPageThumbnail({
    super.key,
    required this.source,
    required this.pageIndex,
    required this.placeholder,
  });

  final ComicPageSource source;
  final int pageIndex;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) {
    final thumbnail = source.buildThumbnailWidget(context, pageIndex);
    if (thumbnail != null) return thumbnail;
    return ComicPageImage(
      source: source,
      pageIndex: pageIndex,
      placeholder: placeholder,
    );
  }
}

/// Renders a page from [ComicPageSource.buildPageWidget] when provided, or
/// lazily loads and caches bytes from [ComicPageSource.loadPageBytes].
class ComicPageImage extends StatelessWidget {
  const ComicPageImage({
    super.key,
    required this.source,
    required this.pageIndex,
    required this.placeholder,
  });

  final ComicPageSource source;
  final int pageIndex;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) {
    final custom = source.buildPageWidget(context, pageIndex);
    if (custom != null) return custom;
    return _ComicPageBytesImage(
      source: source,
      pageIndex: pageIndex,
      placeholder: placeholder,
    );
  }
}

class _ComicPageBytesImage extends StatefulWidget {
  const _ComicPageBytesImage({
    required this.source,
    required this.pageIndex,
    required this.placeholder,
  });

  final ComicPageSource source;
  final int pageIndex;
  final Widget placeholder;

  @override
  State<_ComicPageBytesImage> createState() => _ComicPageBytesImageState();
}

class _ComicPageBytesImageState extends State<_ComicPageBytesImage> {
  Future<Uint8List?>? _bytesFuture;

  @override
  void initState() {
    super.initState();
    _bytesFuture = widget.source.loadPageBytes(widget.pageIndex);
  }

  @override
  void didUpdateWidget(covariant _ComicPageBytesImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source ||
        oldWidget.pageIndex != widget.pageIndex) {
      _bytesFuture = widget.source.loadPageBytes(widget.pageIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _bytesFuture,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (snapshot.hasError || bytes == null || bytes.isEmpty) {
          return widget.placeholder;
        }
        return Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true);
      },
    );
  }
}
