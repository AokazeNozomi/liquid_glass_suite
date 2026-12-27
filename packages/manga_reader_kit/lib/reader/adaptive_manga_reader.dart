import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../controls/page_context_menu.dart';
import '../controls/reader_settings_controller.dart';
import '../controls/tabletop_reader_deck.dart';
import '../controls/vertical_leaf_rail.dart';
import '../layout/spread_layout_engine.dart';
import '../source/comic_page_source.dart';
import 'manga_page_stage.dart';
import 'page_overlay_slot.dart';
import 'reader_hud.dart';

/// Drop-in adaptive Manga/Comic Reader shell shared across Tamalock, Manga App,
/// and Backup Converter previews.
class AdaptiveMangaReader extends StatefulWidget {
  const AdaptiveMangaReader({
    super.key,
    required this.source,
    this.settingsController,
    this.initialPage = 0,
    this.initialDirection = ReadingDirection.rtl,
    this.initialLayoutMode = PageLayoutMode.auto,
    this.initialBackdrop = ReaderBackdrop.pureBlack,
    this.bookmarks = const [],
    this.wideSpreadPages,
    this.pageGridColumns = 6,
    this.deckTabIndex,
    this.onDeckTabChanged,
    this.onPageChanged,
    this.onToggleBookmark,
    this.onToggleWideSpread,
    this.onExportPage,
    this.onPageGridColumnsChanged,
    this.onClose,
    this.pageContextMenuBuilder,
    this.pageOverlayBuilder,
    this.bottomRightOverlayBuilder,
    this.bottomRightOverlayVisible = true,
    this.keepHudVisible = false,
    this.trailingActions = const [],
    this.postureOverride,
  });

  final ComicPageSource source;
  final ReaderSettingsController? settingsController;
  final int initialPage;
  final ReadingDirection initialDirection;
  final PageLayoutMode initialLayoutMode;
  final ReaderBackdrop initialBackdrop;
  final List<ComicPageBookmark> bookmarks;
  final Set<int>? wideSpreadPages;
  final int pageGridColumns;
  final int? deckTabIndex;
  final ValueChanged<int>? onDeckTabChanged;
  final ValueChanged<int>? onPageChanged;
  final ValueChanged<int>? onToggleBookmark;
  final ValueChanged<int>? onToggleWideSpread;
  final ValueChanged<int>? onExportPage;
  final ValueChanged<int>? onPageGridColumnsChanged;
  final VoidCallback? onClose;
  final PageContextMenuBuilder? pageContextMenuBuilder;
  final MangaPageOverlayBuilder? pageOverlayBuilder;
  final Widget Function(BuildContext context, double visibility)?
  bottomRightOverlayBuilder;
  final bool bottomRightOverlayVisible;
  final bool keepHudVisible;
  final List<Widget> trailingActions;
  final FoldPostureGeometry? postureOverride;

  @override
  State<AdaptiveMangaReader> createState() => _AdaptiveMangaReaderState();
}

class _AdaptiveMangaReaderState extends State<AdaptiveMangaReader> {
  late int _currentPage = widget.initialPage.clamp(
    0,
    (widget.source.pageCount - 1).clamp(0, 1 << 20),
  );
  PageSplitHalf? _currentSplitHalf;
  ReaderSettingsController? _internalSettings;
  ScrollController? _verticalScrollController;
  bool _hudVisible = true;
  final Set<int> _wideSpreadOverrides = {};

  ScrollController get _verticalController =>
      _verticalScrollController ??= ScrollController();

  ReaderSettingsController get _settingsController =>
      widget.settingsController ??
      (_internalSettings ??= ReaderSettingsController(
        ReaderSettings(
          direction: widget.initialDirection,
          layoutMode: widget.initialLayoutMode,
          backdrop: widget.initialBackdrop,
        ),
      ));

  @override
  void didUpdateWidget(covariant AdaptiveMangaReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settingsController == null &&
        widget.settingsController != null) {
      _internalSettings?.dispose();
      _internalSettings = null;
    }
    final maxIdx = (widget.source.pageCount - 1).clamp(0, 1 << 20);
    if (oldWidget.initialPage != widget.initialPage) {
      _currentPage = widget.initialPage.clamp(0, maxIdx);
      _currentSplitHalf = null;
    } else if (_currentPage > maxIdx) {
      _currentPage = maxIdx;
      _currentSplitHalf = null;
    }
  }

  @override
  void dispose() {
    _verticalScrollController?.dispose();
    _internalSettings?.dispose();
    super.dispose();
  }

  bool _isBookmarked(int pageIndex) =>
      widget.bookmarks.any((b) => b.pageIndex == pageIndex);

  void _jumpToPage(int index) {
    final clamped = index.clamp(
      0,
      (widget.source.pageCount - 1).clamp(0, 1 << 20),
    );
    if (clamped == _currentPage && _currentSplitHalf == null) return;
    final pageChanged = clamped != _currentPage;
    setState(() {
      _currentPage = clamped;
      _currentSplitHalf = null;
    });
    if (pageChanged) {
      widget.onPageChanged?.call(clamped);
    }
  }

  void _jumpToSlot(PageSpreadSlot slot) {
    final clamped = slot.primaryIndex.clamp(
      0,
      (widget.source.pageCount - 1).clamp(0, 1 << 20),
    );
    if (clamped == _currentPage && slot.splitHalf == _currentSplitHalf) return;
    final pageChanged = clamped != _currentPage;
    setState(() {
      _currentPage = clamped;
      _currentSplitHalf = slot.splitHalf;
    });
    if (pageChanged) {
      widget.onPageChanged?.call(clamped);
    }
  }

  int _resolveActiveSlotIndex(List<PageSpreadSlot> slots) {
    if (slots.isEmpty) return 0;
    if (_currentSplitHalf != null) {
      for (var i = 0; i < slots.length; i++) {
        final s = slots[i];
        if (s.primaryIndex == _currentPage &&
            s.splitHalf == _currentSplitHalf) {
          return i;
        }
      }
    }
    return SpreadLayoutEngine.slotIndexForPage(slots, _currentPage);
  }

  void _stepSlot(List<PageSpreadSlot> slots, int activeSlotIndex, int delta) {
    if (slots.isEmpty) return;
    final nextSlot = (activeSlotIndex + delta).clamp(0, slots.length - 1);
    if (nextSlot == activeSlotIndex) return;
    _jumpToSlot(slots[nextSlot]);
  }

  void _handleStageTapUp(
    TapUpDetails details,
    Size stageSize,
    ReaderSettings settings,
    List<PageSpreadSlot> slots,
    int activeSlotIndex,
  ) {
    if (settings.tapZonePreset == ReaderTapZonePreset.off ||
        settings.direction == ReadingDirection.vertical) {
      setState(() => _hudVisible = !_hudVisible);
      return;
    }

    final nx = stageSize.width > 0
        ? (details.localPosition.dx / stageSize.width).clamp(0.0, 1.0)
        : 0.5;
    final ny = stageSize.height > 0
        ? (details.localPosition.dy / stageSize.height).clamp(0.0, 1.0)
        : 0.5;

    final mirrored =
        (settings.direction == ReadingDirection.ltr) ^ settings.invertTapZones;
    final effX = mirrored ? (1.0 - nx) : nx;

    var delta = 0;
    switch (settings.tapZonePreset) {
      case ReaderTapZonePreset.standard:
        if (effX < 0.34) {
          delta = 1;
        } else if (effX > 0.66) {
          delta = -1;
        }
      case ReaderTapZonePreset.lShaped:
        if (effX < 0.30 || ny > 0.66) {
          delta = 1;
        } else if (effX > 0.66 && ny <= 0.66) {
          delta = -1;
        }
      case ReaderTapZonePreset.edge:
        if (effX < 0.20) {
          delta = 1;
        } else if (effX > 0.80) {
          delta = -1;
        }
      case ReaderTapZonePreset.off:
        break;
    }

    if (delta == 0) {
      setState(() => _hudVisible = !_hudVisible);
    } else {
      _stepSlot(slots, activeSlotIndex, delta);
    }
  }

  double _pillarboxInset(ReaderPillarbox pillarbox, double viewportWidth) {
    if (viewportWidth < 520) return 0.0;
    return viewportWidth * pillarbox.insetFraction * 0.5;
  }

  Set<int> get _effectiveWideSpreads =>
      widget.wideSpreadPages ?? _wideSpreadOverrides;

  void _toggleWideSpread(int pageIndex) {
    if (widget.onToggleWideSpread != null) {
      widget.onToggleWideSpread!(pageIndex);
      return;
    }
    setState(() {
      if (_wideSpreadOverrides.contains(pageIndex)) {
        _wideSpreadOverrides.remove(pageIndex);
      } else {
        _wideSpreadOverrides.add(pageIndex);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = _settingsController;
    return ValueListenableBuilder<ReaderSettings>(
      valueListenable: controller,
      builder: (context, settings, _) {
        final screenSize = MediaQuery.sizeOf(context);
        final viewPadding = MediaQuery.paddingOf(context);
        final fold = widget.postureOverride ?? FoldPostureGeometry.of(context);
        final pagesMeta = [
          for (final p in widget.source.pages)
            ComicPageMeta(
              index: p.index,
              label: p.label,
              width: p.width,
              height: p.height,
              forceWideSpread:
                  p.forceWideSpread || _effectiveWideSpreads.contains(p.index),
            ),
        ];

        final doublePage = SpreadLayoutEngine.shouldUseDoublePage(
          layoutMode: settings.layoutMode,
          direction: settings.direction,
          viewportWidth: screenSize.width,
          viewportHeight: screenSize.height,
          fold: fold,
        );
        final slots = SpreadLayoutEngine.buildSlots(
          pages: pagesMeta,
          doublePage: doublePage,
          offsetFirstPage: settings.separateCover,
          splitWidePages: settings.splitWidePages,
          direction: settings.direction,
        );
        final activeSlotIndex = _resolveActiveSlotIndex(slots);
        final activeSlot = slots.isNotEmpty ? slots[activeSlotIndex] : null;
        final reversed = settings.direction == ReadingDirection.rtl;
        final isVertical = settings.direction == ReadingDirection.vertical;
        final isLightBackdrop = settings.backdrop == ReaderBackdrop.light;
        final pillarInset = _pillarboxInset(
          settings.pillarbox,
          screenSize.width,
        );

        final Widget stageContent;
        if (isVertical) {
          stageContent = NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n is ScrollUpdateNotification &&
                  widget.source.pageCount > 1 &&
                  n.metrics.maxScrollExtent > 0) {
                final frac = (n.metrics.pixels / n.metrics.maxScrollExtent)
                    .clamp(0.0, 1.0);
                final idx = (frac * (widget.source.pageCount - 1)).round();
                if (idx != _currentPage) {
                  setState(() => _currentPage = idx);
                  widget.onPageChanged?.call(idx);
                }
              }
              return false;
            },
            child: ListView.builder(
              controller: _verticalController,
              padding: EdgeInsets.symmetric(horizontal: pillarInset),
              itemCount: widget.source.pageCount,
              itemBuilder: (ctx, pageIndex) => MangaSinglePageView(
                source: widget.source,
                pageIndex: pageIndex,
                isDoublePageMode: false,
                isBookmarked: _isBookmarked(pageIndex),
                isWideSpread: _effectiveWideSpreads.contains(pageIndex),
                pageFilter: settings.pageFilter,
                cropBorders: settings.cropBorders,
                splitHalf: null,
                pageOverlayBuilder: widget.pageOverlayBuilder,
                pageContextMenuBuilder: widget.pageContextMenuBuilder,
                onToggleBookmark: widget.onToggleBookmark,
                onToggleWideSpread: _toggleWideSpread,
                onExportPage: widget.onExportPage,
              ),
            ),
          );
        } else {
          final pageStage = Padding(
            padding: EdgeInsets.symmetric(horizontal: pillarInset),
            child: MangaPageStage(
              key: ValueKey<String>(
                'slot_${activeSlotIndex}_${activeSlot?.splitHalf?.name ?? 'full'}',
              ),
              source: widget.source,
              activeSlot: activeSlot,
              doublePage: doublePage,
              reversed: reversed,
              gutter: SpreadLayoutEngine.bookSpineGutterWidth(fold),
              pageFilter: settings.pageFilter,
              cropBorders: settings.cropBorders,
              bookmarks: widget.bookmarks,
              wideSpreadOverrides: _effectiveWideSpreads,
              pageOverlayBuilder: widget.pageOverlayBuilder,
              pageContextMenuBuilder: widget.pageContextMenuBuilder,
              onToggleBookmark: widget.onToggleBookmark,
              onToggleWideSpread: _toggleWideSpread,
              onExportPage: widget.onExportPage,
            ),
          );
          stageContent = settings.pageTurn == ReaderPageTurn.instant
              ? pageStage
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, anim) {
                    if (settings.pageTurn == ReaderPageTurn.fade) {
                      return FadeTransition(opacity: anim, child: child);
                    }
                    final offset =
                        Tween<Offset>(
                              begin: Offset(reversed ? -0.04 : 0.04, 0),
                              end: Offset.zero,
                            )
                            .chain(CurveTween(curve: Curves.easeOutCubic))
                            .animate(anim);
                    return FadeTransition(
                      opacity: anim,
                      child: SlideTransition(position: offset, child: child),
                    );
                  },
                  child: pageStage,
                );
        }

        final readerPane = LayoutBuilder(
          builder: (ctx, stageBox) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _handleStageTapUp(
              details,
              stageBox.biggest,
              settings,
              slots,
              activeSlotIndex,
            ),
            onHorizontalDragEnd: isVertical
                ? null
                : (details) {
                    final vx = details.primaryVelocity ?? 0;
                    if (vx.abs() < 180) return;
                    final swipeForward = reversed ? vx > 0 : vx < 0;
                    _stepSlot(slots, activeSlotIndex, swipeForward ? 1 : -1);
                  },
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: Color(settings.backdrop.colorValue)),
                Positioned.fill(child: stageContent),
                Positioned(
                  top: viewPadding.top + 8,
                  left: 14,
                  right: 14,
                  child: ReaderTopHudBar(
                    hudVisible: _hudVisible,
                    isLightBackdrop: isLightBackdrop,
                    title: widget.source.title,
                    currentPage: _currentPage,
                    totalPages: widget.source.pageCount,
                    isCurrentPageBookmarked: _isBookmarked(_currentPage),
                    bookmarks: widget.bookmarks,
                    chapters: widget.source.chapters,
                    trailingActions: widget.trailingActions,
                    settingsController: controller,
                    onClose: widget.onClose,
                    onToggleBookmarkCurrentPage: () =>
                        widget.onToggleBookmark?.call(_currentPage),
                    onJumpToPage: _jumpToPage,
                  ),
                ),
                if (!fold.isTabletop && !isVertical && slots.isNotEmpty)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: viewPadding.bottom + 14,
                    child: ReaderBottomScrubberOverlay(
                      hudVisible: _hudVisible,
                      source: widget.source,
                      slots: slots,
                      activeSlotIndex: activeSlotIndex,
                      reversed: reversed,
                      onJumpToSlot: _jumpToSlot,
                    ),
                  ),
                if (!fold.isTabletop &&
                    isVertical &&
                    widget.source.pageCount > 0)
                  Positioned(
                    top: viewPadding.top + 72,
                    bottom: viewPadding.bottom + 24,
                    right: 8,
                    child: GlassMaterialize(
                      visible: _hudVisible,
                      scaleFrom: 1.04,
                      maintainState: false,
                      child: LiquidGlassVerticalBookLeafRail(
                        totalPages: widget.source.pageCount,
                        currentIndex: _currentPage,
                        onPageChanged: (idx) {
                          _jumpToPage(idx);
                          if (_verticalController.hasClients &&
                              widget.source.pageCount > 1) {
                            final maxExt =
                                _verticalController.position.maxScrollExtent;
                            final target =
                                (idx / (widget.source.pageCount - 1)) * maxExt;
                            _verticalController.jumpTo(
                              target.clamp(0.0, maxExt),
                            );
                          }
                        },
                        pagePreviewBuilder: (c, pageIndex) => ComicPageImage(
                          source: widget.source,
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
                    ),
                  ),
                if (settings.alwaysShowPageNumber &&
                    !_hudVisible &&
                    widget.source.pageCount > 0)
                  Positioned(
                    bottom: viewPadding.bottom + 10,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: Center(
                        child: Text(
                          '${_currentPage + 1} / ${widget.source.pageCount}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isLightBackdrop
                                ? const Color(0xB81C1C1E)
                                : const Color(0xC8FFFFFF),
                            fontFeatures: const [FontFeature.tabularFigures()],
                            shadows: isLightBackdrop
                                ? null
                                : const [
                                    Shadow(
                                      color: Color(0x99000000),
                                      blurRadius: 6,
                                    ),
                                  ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (widget.bottomRightOverlayBuilder != null)
                  Positioned(
                    right: 14,
                    bottom: fold.isTabletop
                        ? 12
                        : viewPadding.bottom + (slots.isNotEmpty ? 72 : 16),
                    child: GlassMaterialize(
                      visible:
                          (_hudVisible || widget.keepHudVisible) &&
                          widget.bottomRightOverlayVisible,
                      scaleFrom: 1.04,
                      maintainState: false,
                      child: widget.bottomRightOverlayBuilder!(context, 1.0),
                    ),
                  ),
              ],
            ),
          ),
        );

        final backdropColor = Color(settings.backdrop.colorValue);
        if (!fold.isTabletop) {
          return Scaffold(backgroundColor: backdropColor, body: readerPane);
        }

        return Scaffold(
          backgroundColor: backdropColor,
          body: HingeSplitDeckLayout(
            postureOverride: fold,
            primaryPane: readerPane,
            secondaryDeck: TabletopReaderDeck(
              chapters: widget.source.chapters,
              bookmarks: widget.bookmarks,
              pageCount: widget.source.pageCount,
              currentPage: _currentPage,
              pageGridColumns: widget.pageGridColumns,
              tabIndex: widget.deckTabIndex,
              onTabChanged: widget.onDeckTabChanged,
              onPageGridColumnsChanged: widget.onPageGridColumnsChanged,
              isCurrentPageBookmarked: _isBookmarked(_currentPage),
              onToggleBookmarkCurrentPage: widget.onToggleBookmark != null
                  ? () => widget.onToggleBookmark!(_currentPage)
                  : null,
              onJumpToPage: _jumpToPage,
              pageThumbBuilder: (ctx, pageIndex) => ComicPageImage(
                source: widget.source,
                pageIndex: pageIndex,
                placeholder: ColoredBox(
                  color: const Color(0xFF1A1C24),
                  child: Center(
                    child: Text(
                      '${pageIndex + 1}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
