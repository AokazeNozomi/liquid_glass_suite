import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:flutter/services.dart';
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

class _StepSlotIntent extends Intent {
  const _StepSlotIntent(this.delta);
  final int delta;
}

class _JumpSlotIntent extends Intent {
  const _JumpSlotIntent({required this.toEnd});
  final bool toEnd;
}

class _ToggleBookmarkIntent extends Intent {
  const _ToggleBookmarkIntent();
}

class _ToggleDoublePageIntent extends Intent {
  const _ToggleDoublePageIntent();
}

enum _ZoomActionMode { zoomIn, zoomOut, reset }

class _ZoomIntent extends Intent {
  const _ZoomIntent(this.mode);
  final _ZoomActionMode mode;
}

class _EscapeIntent extends Intent {
  const _EscapeIntent();
}

/// Drop-in adaptive Manga/Comic Reader shell shared across vault, comic, and
/// archive-preview apps.
class AdaptiveMangaReader extends StatefulWidget {
  const AdaptiveMangaReader({
    super.key,
    required this.source,
    this.settingsController,
    this.zoomController,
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
    this.onPageInteractionActiveChanged,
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
  final ZoomableMediaViewportController? zoomController;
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
  final ValueChanged<bool>? onPageInteractionActiveChanged;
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
  ZoomableMediaViewportController? _internalZoomController;
  ScrollController? _verticalScrollController;
  PageController? _pageController;
  bool _hudVisible = true;
  bool _isZoomed = false;
  bool _isPageDragging = false;
  bool _isViewportInteracting = false;
  bool _lastReportedInteractionActive = false;
  int _lastStepDirection = 1;
  bool _postFrameSyncScheduled = false;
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

  ZoomableMediaViewportController get _effectiveZoomController =>
      widget.zoomController ??
      (_internalZoomController ??= ZoomableMediaViewportController());

  PageController _ensurePageController(int initialPage) =>
      _pageController ??= PageController(initialPage: initialPage);

  @override
  void initState() {
    super.initState();
    _isZoomed = _effectiveZoomController.isZoomed;
    _lastReportedInteractionActive = _isZoomed;
  }

  @override
  void didUpdateWidget(covariant AdaptiveMangaReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settingsController == null &&
        widget.settingsController != null) {
      _internalSettings?.dispose();
      _internalSettings = null;
    }
    if (oldWidget.zoomController != widget.zoomController) {
      if (oldWidget.zoomController == null && widget.zoomController != null) {
        _internalZoomController?.dispose();
        _internalZoomController = null;
      }
      _isZoomed = _effectiveZoomController.isZoomed;
      _syncInteractionActive();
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
    _pageController?.dispose();
    _internalZoomController?.dispose();
    _internalSettings?.dispose();
    super.dispose();
  }

  void _syncInteractionActive() {
    final active = _isPageDragging || _isViewportInteracting || _isZoomed;
    if (active != _lastReportedInteractionActive) {
      _lastReportedInteractionActive = active;
      widget.onPageInteractionActiveChanged?.call(active);
    }
  }

  void _handleZoomChanged(bool zoomed) {
    if (_isZoomed != zoomed) {
      if (mounted) {
        setState(() => _isZoomed = zoomed);
      } else {
        _isZoomed = zoomed;
      }
    }
    _syncInteractionActive();
  }

  void _handleViewportInteractionChanged(bool interacting) {
    _isViewportInteracting = interacting;
    _syncInteractionActive();
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      _isPageDragging = true;
      _syncInteractionActive();
    } else if (notification is ScrollEndNotification) {
      _isPageDragging = false;
      _syncInteractionActive();
    }
    return false;
  }

  bool _isBookmarked(int pageIndex) =>
      widget.bookmarks.any((b) => b.pageIndex == pageIndex);

  void _syncPageControllerToSlot(int targetSlotIndex, int currentSlotIndex) {
    final pageCtrl = _pageController;
    if (pageCtrl == null || !pageCtrl.hasClients) return;
    final pagePos = pageCtrl.page?.round() ?? currentSlotIndex;
    if (pagePos == targetSlotIndex) return;
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    if ((targetSlotIndex - pagePos).abs() == 1 && !reduceMotion) {
      pageCtrl.animateToPage(
        targetSlotIndex,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    } else {
      pageCtrl.jumpToPage(targetSlotIndex);
    }
  }

  void _schedulePageControllerSync(int activeSlotIndex) {
    if (_postFrameSyncScheduled || _isPageDragging) return;
    final pageCtrl = _pageController;
    if (pageCtrl == null) return;
    _postFrameSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _postFrameSyncScheduled = false;
      if (!mounted || _isPageDragging) return;
      final ctrl = _pageController;
      if (ctrl == null || !ctrl.hasClients) return;
      final current = ctrl.page?.round();
      if (current != null && current != activeSlotIndex) {
        ctrl.jumpToPage(activeSlotIndex);
      }
    });
  }

  void _jumpToPage(
    int index, {
    List<PageSpreadSlot>? slots,
    int? activeSlotIndex,
    ReaderPageTurn? pageTurn,
  }) {
    final clamped = index.clamp(
      0,
      (widget.source.pageCount - 1).clamp(0, 1 << 20),
    );
    if (clamped == _currentPage && _currentSplitHalf == null) return;
    final pageChanged = clamped != _currentPage;
    if (_effectiveZoomController.isZoomed) {
      _effectiveZoomController.resetZoom(animate: false);
    }
    _lastStepDirection = clamped >= _currentPage ? 1 : -1;
    setState(() {
      _currentPage = clamped;
      _currentSplitHalf = null;
    });
    if (pageTurn == ReaderPageTurn.slide &&
        slots != null &&
        activeSlotIndex != null) {
      final targetSlot = SpreadLayoutEngine.slotIndexForPage(slots, clamped);
      _syncPageControllerToSlot(targetSlot, activeSlotIndex);
    }
    if (pageChanged) {
      widget.onPageChanged?.call(clamped);
    }
  }

  void _jumpToSlot(
    PageSpreadSlot slot, {
    int? slotIndex,
    int? activeSlotIndex,
    bool syncPageController = true,
  }) {
    final clamped = slot.primaryIndex.clamp(
      0,
      (widget.source.pageCount - 1).clamp(0, 1 << 20),
    );
    if (clamped == _currentPage && slot.splitHalf == _currentSplitHalf) return;
    final pageChanged = clamped != _currentPage;
    if (_effectiveZoomController.isZoomed) {
      _effectiveZoomController.resetZoom(animate: false);
    }
    if (slotIndex != null && activeSlotIndex != null) {
      _lastStepDirection = slotIndex >= activeSlotIndex ? 1 : -1;
    } else {
      _lastStepDirection = clamped >= _currentPage ? 1 : -1;
    }
    setState(() {
      _currentPage = clamped;
      _currentSplitHalf = slot.splitHalf;
    });
    if (syncPageController && slotIndex != null && activeSlotIndex != null) {
      _syncPageControllerToSlot(slotIndex, activeSlotIndex);
    }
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

  void _stepSlot(
    List<PageSpreadSlot> slots,
    int activeSlotIndex,
    int delta, {
    required bool syncPageController,
  }) {
    if (slots.isEmpty) return;
    final nextSlot = (activeSlotIndex + delta).clamp(0, slots.length - 1);
    if (nextSlot == activeSlotIndex) return;
    _jumpToSlot(
      slots[nextSlot],
      slotIndex: nextSlot,
      activeSlotIndex: activeSlotIndex,
      syncPageController: syncPageController,
    );
  }

  int _resolveTapZoneDelta(
    Offset localPosition,
    Size stageSize,
    ReaderSettings settings,
  ) {
    if (settings.tapZonePreset == ReaderTapZonePreset.off ||
        settings.direction == ReadingDirection.vertical) {
      return 0;
    }

    final nx = stageSize.width > 0
        ? (localPosition.dx / stageSize.width).clamp(0.0, 1.0)
        : 0.5;
    final ny = stageSize.height > 0
        ? (localPosition.dy / stageSize.height).clamp(0.0, 1.0)
        : 0.5;

    final mirrored =
        (settings.direction == ReadingDirection.ltr) ^ settings.invertTapZones;
    final effX = mirrored ? (1.0 - nx) : nx;

    switch (settings.tapZonePreset) {
      case ReaderTapZonePreset.standard:
        if (effX < 0.34) return 1;
        if (effX > 0.66) return -1;
      case ReaderTapZonePreset.lShaped:
        if (effX < 0.30 || ny > 0.66) return 1;
        if (effX > 0.66 && ny <= 0.66) return -1;
      case ReaderTapZonePreset.edge:
        if (effX < 0.20) return 1;
        if (effX > 0.80) return -1;
      case ReaderTapZonePreset.off:
        break;
    }
    return 0;
  }

  void _handleStageTapUp(
    TapUpDetails details,
    Size stageSize,
    ReaderSettings settings,
    List<PageSpreadSlot> slots,
    int activeSlotIndex,
  ) {
    final delta = _isZoomed
        ? 0
        : _resolveTapZoneDelta(details.localPosition, stageSize, settings);

    if (delta == 0) {
      setState(() => _hudVisible = !_hudVisible);
    } else {
      _stepSlot(
        slots,
        activeSlotIndex,
        delta,
        syncPageController: settings.pageTurn == ReaderPageTurn.slide,
      );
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

  String _slotStageKey(PageSpreadSlot? slot) =>
      'slot_${slot?.primaryIndex ?? -1}_${slot?.secondaryIndex ?? 's'}_${slot?.splitHalf?.name ?? 'full'}';

  Widget _buildReader(
    BuildContext context,
    ReaderSettingsController controller,
    ReaderSettings settings,
    Map<int, Size>? dynamicDimensions,
  ) {
    final screenSize = MediaQuery.sizeOf(context);
    final viewPadding = MediaQuery.paddingOf(context);
    final fold = widget.postureOverride ?? FoldPostureGeometry.of(context);
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    final pagesMeta = [
      for (final p in widget.source.pages)
        () {
          final sniffed = dynamicDimensions?[p.index];
          final hasSniffed =
              sniffed != null && sniffed.width > 0 && sniffed.height > 0;
          return ComicPageMeta(
            index: p.index,
            label: p.label,
            width: hasSniffed ? sniffed.width : p.width,
            height: hasSniffed ? sniffed.height : p.height,
            forceWideSpread:
                p.forceWideSpread || _effectiveWideSpreads.contains(p.index),
          );
        }(),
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
    final isSlide = !isVertical && settings.pageTurn == ReaderPageTurn.slide;
    final pillarInset = _pillarboxInset(settings.pillarbox, screenSize.width);
    final zoomCtrl = _effectiveZoomController;

    final Widget stageContent;
    if (isVertical) {
      stageContent = ZoomableMediaViewport(
        controller: zoomCtrl,
        shouldHandleDoubleTap: (localPos, viewportSize) =>
            _isZoomed ||
            _resolveTapZoneDelta(localPos, viewportSize, settings) == 0,
        onZoomChanged: _handleZoomChanged,
        onInteractionActiveChanged: _handleViewportInteractionChanged,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            _handleScrollNotification(n);
            if (n is ScrollUpdateNotification &&
                widget.source.pageCount > 1 &&
                n.metrics.maxScrollExtent > 0) {
              final frac = (n.metrics.pixels / n.metrics.maxScrollExtent).clamp(
                0.0,
                1.0,
              );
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
            physics: _isZoomed ? const NeverScrollableScrollPhysics() : null,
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
        ),
      );
    } else if (isSlide && slots.isNotEmpty) {
      final pageController = _ensurePageController(activeSlotIndex);
      _schedulePageControllerSync(activeSlotIndex);
      stageContent = NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        child: PageView.builder(
          controller: pageController,
          reverse: reversed,
          physics: _isZoomed
              ? const NeverScrollableScrollPhysics()
              : const BouncingScrollPhysics(),
          itemCount: slots.length,
          onPageChanged: (slotIdx) {
            if (slotIdx >= 0 && slotIdx < slots.length) {
              _jumpToSlot(
                slots[slotIdx],
                slotIndex: slotIdx,
                activeSlotIndex: activeSlotIndex,
                syncPageController: false,
              );
            }
          },
          itemBuilder: (ctx, slotIdx) {
            final slot = slots[slotIdx];
            final isActive = slotIdx == activeSlotIndex;
            return ZoomableMediaViewport(
              controller: isActive ? zoomCtrl : null,
              shouldHandleDoubleTap: (localPos, viewportSize) =>
                  _isZoomed ||
                  _resolveTapZoneDelta(localPos, viewportSize, settings) == 0,
              onZoomChanged: isActive ? _handleZoomChanged : null,
              onInteractionActiveChanged: isActive
                  ? _handleViewportInteractionChanged
                  : null,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: pillarInset),
                child: MangaPageStage(
                  key: ValueKey<String>(_slotStageKey(slot)),
                  source: widget.source,
                  activeSlot: slot,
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
              ),
            );
          },
        ),
      );
    } else {
      final pageStage = Padding(
        padding: EdgeInsets.symmetric(horizontal: pillarInset),
        child: MangaPageStage(
          key: ValueKey<String>(_slotStageKey(activeSlot)),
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
      final switched = settings.pageTurn == ReaderPageTurn.instant
          ? pageStage
          : AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) {
                final incomingKey = ValueKey<String>(_slotStageKey(activeSlot));
                final isIncoming = child.key == incomingKey;
                final directionSign =
                    (reversed ? -1.0 : 1.0) * _lastStepDirection;
                final beginOffset = isIncoming
                    ? Offset(directionSign * 0.04, 0)
                    : Offset(-directionSign * 0.04, 0);
                final offset = Tween<Offset>(
                  begin: beginOffset,
                  end: Offset.zero,
                ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(anim);
                return FadeTransition(
                  opacity: anim,
                  child: SlideTransition(position: offset, child: child),
                );
              },
              child: pageStage,
            );
      stageContent = ZoomableMediaViewport(
        controller: zoomCtrl,
        shouldHandleDoubleTap: (localPos, viewportSize) =>
            _isZoomed ||
            _resolveTapZoneDelta(localPos, viewportSize, settings) == 0,
        onZoomChanged: _handleZoomChanged,
        onInteractionActiveChanged: _handleViewportInteractionChanged,
        child: switched,
      );
    }

    final shortcuts = <ShortcutActivator, Intent>{
      if (!isVertical) ...{
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _StepSlotIntent(
          reversed ? 1 : -1,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowRight): _StepSlotIntent(
          reversed ? -1 : 1,
        ),
      },
      const SingleActivator(LogicalKeyboardKey.space): const _StepSlotIntent(1),
      const SingleActivator(LogicalKeyboardKey.pageDown): const _StepSlotIntent(
        1,
      ),
      const SingleActivator(LogicalKeyboardKey.pageUp): const _StepSlotIntent(
        -1,
      ),
      const SingleActivator(LogicalKeyboardKey.home): const _JumpSlotIntent(
        toEnd: false,
      ),
      const SingleActivator(LogicalKeyboardKey.end): const _JumpSlotIntent(
        toEnd: true,
      ),
      const SingleActivator(LogicalKeyboardKey.keyB):
          const _ToggleBookmarkIntent(),
      const SingleActivator(LogicalKeyboardKey.keyD):
          const _ToggleDoublePageIntent(),
      const SingleActivator(LogicalKeyboardKey.equal): const _ZoomIntent(
        _ZoomActionMode.zoomIn,
      ),
      const SingleActivator(LogicalKeyboardKey.equal, shift: true):
          const _ZoomIntent(_ZoomActionMode.zoomIn),
      const SingleActivator(LogicalKeyboardKey.add): const _ZoomIntent(
        _ZoomActionMode.zoomIn,
      ),
      const SingleActivator(LogicalKeyboardKey.numpadAdd): const _ZoomIntent(
        _ZoomActionMode.zoomIn,
      ),
      const SingleActivator(LogicalKeyboardKey.equal, meta: true):
          const _ZoomIntent(_ZoomActionMode.zoomIn),
      const SingleActivator(LogicalKeyboardKey.equal, control: true):
          const _ZoomIntent(_ZoomActionMode.zoomIn),
      const SingleActivator(LogicalKeyboardKey.numpadAdd, meta: true):
          const _ZoomIntent(_ZoomActionMode.zoomIn),
      const SingleActivator(LogicalKeyboardKey.numpadAdd, control: true):
          const _ZoomIntent(_ZoomActionMode.zoomIn),
      const SingleActivator(LogicalKeyboardKey.minus): const _ZoomIntent(
        _ZoomActionMode.zoomOut,
      ),
      const SingleActivator(LogicalKeyboardKey.numpadSubtract):
          const _ZoomIntent(_ZoomActionMode.zoomOut),
      const SingleActivator(LogicalKeyboardKey.minus, meta: true):
          const _ZoomIntent(_ZoomActionMode.zoomOut),
      const SingleActivator(LogicalKeyboardKey.minus, control: true):
          const _ZoomIntent(_ZoomActionMode.zoomOut),
      const SingleActivator(LogicalKeyboardKey.numpadSubtract, meta: true):
          const _ZoomIntent(_ZoomActionMode.zoomOut),
      const SingleActivator(LogicalKeyboardKey.numpadSubtract, control: true):
          const _ZoomIntent(_ZoomActionMode.zoomOut),
      const SingleActivator(LogicalKeyboardKey.digit0): const _ZoomIntent(
        _ZoomActionMode.reset,
      ),
      const SingleActivator(LogicalKeyboardKey.numpad0): const _ZoomIntent(
        _ZoomActionMode.reset,
      ),
      const SingleActivator(LogicalKeyboardKey.digit0, meta: true):
          const _ZoomIntent(_ZoomActionMode.reset),
      const SingleActivator(LogicalKeyboardKey.digit0, control: true):
          const _ZoomIntent(_ZoomActionMode.reset),
      const SingleActivator(LogicalKeyboardKey.numpad0, meta: true):
          const _ZoomIntent(_ZoomActionMode.reset),
      const SingleActivator(LogicalKeyboardKey.numpad0, control: true):
          const _ZoomIntent(_ZoomActionMode.reset),
      const SingleActivator(LogicalKeyboardKey.escape): const _EscapeIntent(),
    };

    final actions = <Type, Action<Intent>>{
      _StepSlotIntent: CallbackAction<_StepSlotIntent>(
        onInvoke: (intent) {
          if (isVertical &&
              _verticalController.hasClients &&
              widget.source.pageCount > 1) {
            final stepPx = screenSize.height * 0.85 * intent.delta;
            final target = (_verticalController.offset + stepPx).clamp(
              0.0,
              _verticalController.position.maxScrollExtent,
            );
            _verticalController.jumpTo(target);
            return null;
          }
          _stepSlot(
            slots,
            activeSlotIndex,
            intent.delta,
            syncPageController: isSlide,
          );
          return null;
        },
      ),
      _JumpSlotIntent: CallbackAction<_JumpSlotIntent>(
        onInvoke: (intent) {
          if (isVertical && _verticalController.hasClients) {
            final target = intent.toEnd
                ? _verticalController.position.maxScrollExtent
                : 0.0;
            _verticalController.jumpTo(target);
            _jumpToPage(intent.toEnd ? widget.source.pageCount - 1 : 0);
            return null;
          }
          if (slots.isEmpty) return null;
          final targetSlotIdx = intent.toEnd ? slots.length - 1 : 0;
          _jumpToSlot(
            slots[targetSlotIdx],
            slotIndex: targetSlotIdx,
            activeSlotIndex: activeSlotIndex,
            syncPageController: isSlide,
          );
          return null;
        },
      ),
      _ToggleBookmarkIntent: CallbackAction<_ToggleBookmarkIntent>(
        onInvoke: (_) {
          widget.onToggleBookmark?.call(_currentPage);
          return null;
        },
      ),
      _ToggleDoublePageIntent: CallbackAction<_ToggleDoublePageIntent>(
        onInvoke: (_) {
          controller.setLayoutMode(
            doublePage ? PageLayoutMode.singlePage : PageLayoutMode.doublePage,
          );
          return null;
        },
      ),
      _ZoomIntent: CallbackAction<_ZoomIntent>(
        onInvoke: (intent) {
          switch (intent.mode) {
            case _ZoomActionMode.zoomIn:
              zoomCtrl.zoomIn();
            case _ZoomActionMode.zoomOut:
              zoomCtrl.zoomOut();
            case _ZoomActionMode.reset:
              zoomCtrl.resetZoom();
          }
          return null;
        },
      ),
      _EscapeIntent: CallbackAction<_EscapeIntent>(
        onInvoke: (_) {
          if (zoomCtrl.isZoomed) {
            zoomCtrl.resetZoom();
          } else {
            (widget.onClose ?? () => Navigator.of(context).maybePop())();
          }
          return null;
        },
      ),
    };

    final readerPane = Shortcuts(
      shortcuts: shortcuts,
      child: Actions(
        actions: actions,
        child: Focus(
          autofocus: true,
          child: LayoutBuilder(
            builder: (ctx, stageBox) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) => _handleStageTapUp(
                details,
                stageBox.biggest,
                settings,
                slots,
                activeSlotIndex,
              ),
              onHorizontalDragEnd: (isVertical || isSlide || _isZoomed)
                  ? null
                  : (details) {
                      final vx = details.primaryVelocity ?? 0;
                      if (vx.abs() < 180) return;
                      final swipeForward = reversed ? vx > 0 : vx < 0;
                      _stepSlot(
                        slots,
                        activeSlotIndex,
                        swipeForward ? 1 : -1,
                        syncPageController: false,
                      );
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
                      onJumpToPage: (page) => _jumpToPage(
                        page,
                        slots: slots,
                        activeSlotIndex: activeSlotIndex,
                        pageTurn: settings.pageTurn,
                      ),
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
                        onJumpToSlot: (slot) {
                          final idx = slots.indexOf(slot);
                          _jumpToSlot(
                            slot,
                            slotIndex: idx >= 0 ? idx : null,
                            activeSlotIndex: activeSlotIndex,
                            syncPageController: isSlide,
                          );
                        },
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
                                  (idx / (widget.source.pageCount - 1)) *
                                  maxExt;
                              _verticalController.jumpTo(
                                target.clamp(0.0, maxExt),
                              );
                            }
                          },
                          pagePreviewBuilder: (c, pageIndex) =>
                              ComicPageThumbnail(
                                source: widget.source,
                                pageIndex: pageIndex,
                                placeholder: ColoredBox(
                                  color: const Color(0xFF1A1C24),
                                  child: Center(
                                    child: Text(
                                      '${pageIndex + 1}',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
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
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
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
          ),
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
          onJumpToPage: (page) => _jumpToPage(
            page,
            slots: slots,
            activeSlotIndex: activeSlotIndex,
            pageTurn: settings.pageTurn,
          ),
          pageThumbBuilder: (ctx, pageIndex) => ComicPageThumbnail(
            source: widget.source,
            pageIndex: pageIndex,
            placeholder: ColoredBox(
              color: const Color(0xFF1A1C24),
              child: Center(
                child: Text(
                  '${pageIndex + 1}',
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _settingsController;
    final dimensionsListenable = widget.source.pageDimensionsListenable;
    return ValueListenableBuilder<ReaderSettings>(
      valueListenable: controller,
      builder: (context, settings, _) {
        if (dimensionsListenable == null) {
          return _buildReader(context, controller, settings, null);
        }
        return ValueListenableBuilder<Map<int, Size>>(
          valueListenable: dimensionsListenable,
          builder: (context, dynamicDims, _) =>
              _buildReader(context, controller, settings, dynamicDims),
        );
      },
    );
  }
}
