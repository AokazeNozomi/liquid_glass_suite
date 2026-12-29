import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/glass_theme.dart';

/// Column visibility policy for [GlassNavigationSplitView].
enum GlassSplitViewColumnVisibility {
  /// Adapts automatically: shows both columns on wide viewports and respects
  /// [GlassNavigationSplitView.initialShowDetailOnCompact] on compact viewports.
  automatic,

  /// Requests that the sidebar be visible (alongside detail on wide widths, or
  /// as the active column on compact widths).
  all,

  /// Hides the sidebar and displays only the detail column.
  detailOnly,
}

/// Inherited layout and control scope exposed to descendants of
/// [GlassNavigationSplitView].
class GlassSplitViewScope extends InheritedWidget {
  const GlassSplitViewScope({
    super.key,
    required this.isCompact,
    required this.isSidebarVisible,
    required this.sidebarClearance,
    required this.toggleSidebar,
    required this.showSidebar,
    required this.showDetail,
    required super.child,
  });

  /// Whether the viewport width is currently below
  /// [GlassNavigationSplitView.wideBreakpoint].
  final bool isCompact;

  /// Whether the sidebar column is currently visible.
  final bool isSidebarVisible;

  /// Logical horizontal inset reserved for the visible floating sidebar on wide
  /// viewports; `0.0` on compact viewports or when the sidebar is hidden.
  final double sidebarClearance;

  /// Toggles sidebar visibility between shown and hidden.
  final VoidCallback toggleSidebar;

  /// Requests that the sidebar column be shown.
  final VoidCallback showSidebar;

  /// Requests that the detail column be shown (hiding the sidebar).
  final VoidCallback showDetail;

  /// Returns the nearest [GlassSplitViewScope], or `null` if none exists.
  static GlassSplitViewScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<GlassSplitViewScope>();
  }

  /// Returns the nearest [GlassSplitViewScope], throwing a [FlutterError] if
  /// no [GlassNavigationSplitView] ancestor is present.
  static GlassSplitViewScope of(BuildContext context) {
    final scope = maybeOf(context);
    if (scope == null) {
      throw FlutterError(
        'GlassSplitViewScope.of() was called with a context that does not '
        'contain a GlassNavigationSplitView ancestor.',
      );
    }
    return scope;
  }

  @override
  bool updateShouldNotify(GlassSplitViewScope oldWidget) {
    return isCompact != oldWidget.isCompact ||
        isSidebarVisible != oldWidget.isSidebarVisible ||
        sidebarClearance != oldWidget.sidebarClearance;
  }
}

/// Responsive two-column navigation container pairing a floating sidebar with
/// a detail pane inside one shared [BackdropGroup].
///
/// On wide viewports (`maxWidth >= wideBreakpoint`), the sidebar floats over
/// (or beside, when [overlaySidebar] is `false`) the detail column and slides
/// off the logical start edge using directional positioning (never wrapping
/// live glass in `Opacity`). On compact viewports (`maxWidth < wideBreakpoint`),
/// the split view collapses to a single column while keeping both subtrees
/// mounted offstage to preserve state and avoid duplicate `GlobalKey` mounts.
class GlassNavigationSplitView extends StatefulWidget {
  const GlassNavigationSplitView({
    super.key,
    required this.sidebar,
    required this.detail,
    this.wideBreakpoint = 760.0,
    this.sidebarWidth = 280.0,
    this.sidebarInsets = const EdgeInsets.all(12),
    this.columnVisibility = GlassSplitViewColumnVisibility.automatic,
    this.onColumnVisibilityChanged,
    this.initialShowDetailOnCompact = true,
    this.overlaySidebar = true,
    this.transitionDuration = const Duration(milliseconds: 280),
  });

  /// Floating navigation sidebar widget (typically a `GlassSidebar`).
  final Widget sidebar;

  /// Primary detail pane content.
  final Widget detail;

  /// Minimum width in logical pixels for the side-by-side floating layout.
  final double wideBreakpoint;

  /// Logical width of the floating sidebar on wide viewports.
  final double sidebarWidth;

  /// Directional inset around the floating sidebar.
  final EdgeInsetsGeometry sidebarInsets;

  /// Controlled or initial column visibility mode.
  final GlassSplitViewColumnVisibility columnVisibility;

  /// Optional callback invoked when scope actions request a visibility change.
  /// When `null`, visibility toggles are managed internally and reset when
  /// [columnVisibility] changes.
  final ValueChanged<GlassSplitViewColumnVisibility>? onColumnVisibilityChanged;

  /// Whether compact viewports display [detail] initially when
  /// [columnVisibility] is [GlassSplitViewColumnVisibility.automatic].
  final bool initialShowDetailOnCompact;

  /// When `true`, [detail] renders full-bleed behind the floating sidebar
  /// while [GlassSplitViewScope.sidebarClearance] publishes the reserved inset.
  /// When `false`, [detail] is padded on its logical start edge by
  /// [GlassSplitViewScope.sidebarClearance].
  final bool overlaySidebar;

  /// Duration of sidebar slide and detail padding transitions. Collapses to
  /// [Duration.zero] when Reduce Motion is active.
  final Duration transitionDuration;

  @override
  State<GlassNavigationSplitView> createState() =>
      _GlassNavigationSplitViewState();
}

class _GlassNavigationSplitViewState extends State<GlassNavigationSplitView> {
  GlassSplitViewColumnVisibility? _localVisibilityOverride;
  bool _lastIsSidebarVisible = true;
  bool? _lastCompactSidebarVisible;
  bool _compactSlideSettling = false;

  @override
  void didUpdateWidget(GlassNavigationSplitView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.columnVisibility != widget.columnVisibility) {
      _localVisibilityOverride = null;
    }
  }

  bool _resolveSidebarVisible({required bool isCompact}) {
    final effectiveVisibility =
        _localVisibilityOverride ?? widget.columnVisibility;
    if (isCompact) {
      return switch (effectiveVisibility) {
        GlassSplitViewColumnVisibility.all => true,
        GlassSplitViewColumnVisibility.detailOnly => false,
        GlassSplitViewColumnVisibility.automatic =>
          !widget.initialShowDetailOnCompact,
      };
    }
    return effectiveVisibility != GlassSplitViewColumnVisibility.detailOnly;
  }

  void _setVisibility(GlassSplitViewColumnVisibility next) {
    final callback = widget.onColumnVisibilityChanged;
    if (callback != null) {
      callback(next);
      return;
    }
    if (_localVisibilityOverride != next) {
      setState(() {
        _localVisibilityOverride = next;
      });
    }
  }

  void _handleToggleSidebar() {
    _setVisibility(
      _lastIsSidebarVisible
          ? GlassSplitViewColumnVisibility.detailOnly
          : GlassSplitViewColumnVisibility.all,
    );
  }

  void _handleShowSidebar() {
    _setVisibility(GlassSplitViewColumnVisibility.all);
  }

  void _handleShowDetail() {
    _setVisibility(GlassSplitViewColumnVisibility.detailOnly);
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final resolvedInsets = widget.sidebarInsets.resolve(direction);
    final startInset = direction == TextDirection.rtl
        ? resolvedInsets.right
        : resolvedInsets.left;
    final endInset = direction == TextDirection.rtl
        ? resolvedInsets.left
        : resolvedInsets.right;
    final topInset = resolvedInsets.top;
    final bottomInset = resolvedInsets.bottom;
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    final duration = reduceMotion ? Duration.zero : widget.transitionDuration;

    return BackdropGroup(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < widget.wideBreakpoint;
          final isSidebarVisible = _resolveSidebarVisible(isCompact: isCompact);
          _lastIsSidebarVisible = isSidebarVisible;

          final sidebarClearance = (!isCompact && isSidebarVisible)
              ? (startInset + widget.sidebarWidth + endInset)
              : 0.0;
          final detailStartPadding = (!isCompact && !widget.overlaySidebar)
              ? sidebarClearance
              : 0.0;

          final effectiveSidebarWidth = isCompact
              ? (constraints.maxWidth - startInset - endInset).clamp(
                  0.0,
                  constraints.maxWidth,
                )
              : widget.sidebarWidth;
          final hiddenOffset =
              -(effectiveSidebarWidth + startInset + endInset + 16.0);
          final showDetail = isCompact ? !isSidebarVisible : true;
          if (isCompact) {
            if (_lastCompactSidebarVisible != null &&
                _lastCompactSidebarVisible != isSidebarVisible &&
                duration > Duration.zero) {
              _compactSlideSettling = true;
            } else if (duration == Duration.zero) {
              _compactSlideSettling = false;
            }
            _lastCompactSidebarVisible = isSidebarVisible;
          } else {
            _lastCompactSidebarVisible = null;
            _compactSlideSettling = false;
          }
          final detailOffstage =
              isCompact && !showDetail && !_compactSlideSettling;
          final sidebarOffstage =
              isCompact && !isSidebarVisible && !_compactSlideSettling;

          return GlassSplitViewScope(
            isCompact: isCompact,
            isSidebarVisible: isSidebarVisible,
            sidebarClearance: sidebarClearance,
            toggleSidebar: _handleToggleSidebar,
            showSidebar: _handleShowSidebar,
            showDetail: _handleShowDetail,
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedPadding(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    padding: EdgeInsetsDirectional.only(
                      start: detailStartPadding,
                    ),
                    child: ExcludeFocus(
                      excluding: !showDetail,
                      child: IgnorePointer(
                        ignoring: !showDetail,
                        child: ExcludeSemantics(
                          excluding: !showDetail,
                          child: Offstage(
                            offstage: detailOffstage,
                            child: widget.detail,
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedPositionedDirectional(
                    start: isSidebarVisible ? startInset : hiddenOffset,
                    top: topInset,
                    bottom: bottomInset,
                    width: effectiveSidebarWidth,
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    onEnd: () {
                      if (_compactSlideSettling && mounted) {
                        setState(() => _compactSlideSettling = false);
                      }
                    },
                    child: ExcludeFocus(
                      excluding: !isSidebarVisible,
                      child: IgnorePointer(
                        ignoring: !isSidebarVisible,
                        child: ExcludeSemantics(
                          excluding: !isSidebarVisible,
                          child: Offstage(
                            offstage: sidebarOffstage,
                            child: widget.sidebar,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
