import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/physics.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../feedback/glass_feedback.dart';
import '../inputs/glass_search_bar.dart';
import '../motion/glass_scroll_edge_effect.dart';
import '../surfaces/glass_container.dart';
import '../surfaces/glass_lens_thumb.dart';
import '../surfaces/glass_vibrant_tint.dart';
import '../theme/glass_layer.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Controls how [GlassTabBar] automatically minimizes when inside a
/// [GlassScrollChromeScope].
enum GlassTabBarMinimizeBehavior {
  /// Never minimizes on scroll.
  never,

  /// Minimizes into a compact active-tab pill when scrolling down.
  onScrollDown,

  /// Minimizes into a compact active-tab pill when scrolling up away from top.
  onScrollUp,
}

/// Configuration for the detached morphing search pill inside [GlassTabBar].
@immutable
class GlassTabBarSearch {
  const GlassTabBarSearch({
    this.placeholder = 'Search',
    this.controller,
    this.focusNode,
    this.autofocus = true,
    this.onChanged,
    this.onSubmitted,
    this.onActiveChanged,
    this.semanticLabel = 'Search',
  });

  /// Placeholder text displayed when the search bar expands.
  final String placeholder;

  /// Optional external text editing controller.
  final TextEditingController? controller;

  /// Optional external focus node.
  final FocusNode? focusNode;

  /// Whether the expanded search field requests keyboard focus automatically.
  ///
  /// Defaults to `true` so interactive tap-to-search flows focus the field
  /// immediately.
  final bool autofocus;

  /// Called as the user edits the search query.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits the search query.
  final ValueChanged<String>? onSubmitted;

  /// Called when the search capsule expands (`true`) or collapses (`false`).
  final ValueChanged<bool>? onActiveChanged;

  /// Accessibility label for the collapsed search pill trigger.
  final String semanticLabel;
}

/// Descriptor for one destination inside [GlassTabBar].
@immutable
class GlassTabItem {
  const GlassTabItem({
    required this.icon,
    this.activeIcon,
    required this.label,
    this.badgeCount,
    this.semanticLabel,
  });

  /// Resting icon glyph displayed when unselected (or active if [activeIcon]
  /// is omitted).
  final Widget icon;

  /// Optional filled or alternate icon displayed when selected.
  final Widget? activeIcon;

  /// Short destination label shown beneath the icon.
  final String label;

  /// Optional badge count rendered when greater than `0`.
  final int? badgeCount;

  /// Optional accessibility label override.
  final String? semanticLabel;
}

/// Floating iOS 27 Liquid Glass tab bar with a sliding refractive
/// [GlassLensThumb], drag-to-scrub selection, scroll minimization, detached
/// search-pill morphing, and optional floating accessory sharing one
/// [BackdropGroup].
class GlassTabBar extends StatefulWidget {
  const GlassTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.trailingAction,
    this.search,
    this.isSearchActive,
    this.minimizeBehavior = GlassTabBarMinimizeBehavior.never,
    this.minimized,
    this.bottomAccessory,
    this.accessorySpacing = 10.0,
    this.height = 62,
    this.padding = const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
    this.borderRadius,
    this.actionSpacing = 12,
    this.surfaceStyle,
    this.useOwnLayer = false,
    this.tintColor,
    this.selectedColor,
    this.enableHaptics = true,
  }) : assert(items.length >= 2, 'GlassTabBar requires at least 2 items'),
       assert(
         search == null || trailingAction == null,
         'Provide either trailingAction or search, not both',
       );

  /// Ordered tab destinations.
  final List<GlassTabItem> items;

  /// Currently selected tab index.
  final int selectedIndex;

  /// Called when the user taps or scrubs to a destination.
  final ValueChanged<int> onSelected;

  /// Optional detached circular glass action pill (e.g. compose) positioned
  /// beside the tab bar inside the shared [BackdropGroup].
  final Widget? trailingAction;

  /// Optional built-in detached search pill that morphs inline into a
  /// [GlassSearchBar] via [LiquidGlassBlendGroup].
  final GlassTabBarSearch? search;

  /// Optional controlled expansion state for [search].
  final bool? isSearchActive;

  /// Scroll-driven minimization policy when enclosed in a
  /// [GlassScrollChromeScope].
  final GlassTabBarMinimizeBehavior minimizeBehavior;

  /// Optional explicit minimization override; when `null`, derives from the
  /// nearest [GlassScrollChromeScope] and [minimizeBehavior].
  final bool? minimized;

  /// Optional floating accessory mounted above the tab bar inside the shared
  /// [BackdropGroup] (e.g. an audio mini-player bar).
  final Widget? bottomAccessory;

  /// Vertical gap between [bottomAccessory] and the tab row.
  final double accessorySpacing;

  /// Height of the floating tab capsule in logical pixels.
  final double height;

  /// Inset between the outer capsule and the gliding active pill.
  final EdgeInsets padding;

  /// Optional outer corner radius override; defaults to `height / 2`.
  final double? borderRadius;

  /// Gap between the tab capsule and [trailingAction] / [search].
  final double actionSpacing;

  /// Overrides [InheritedGlassSurfaceStyle.of] for the main capsule.
  final GlassSurfaceStyle? surfaceStyle;

  /// Forces the main capsule onto its own [LiquidGlassLayer].
  final bool useOwnLayer;

  /// Optional outer capsule tint override.
  final Color? tintColor;

  /// Optional fill override for the resting selection pill.
  final Color? selectedColor;

  /// Emits [GlassFeedbackKind.selection] when crossing or tapping tabs.
  final bool enableHaptics;

  @override
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<GlassTabBar>
    with TickerProviderStateMixin {
  static const SpringDescription _slideSpring = SpringDescription(
    mass: 1.0,
    stiffness: 380.0,
    damping: 29.0,
  );

  late final AnimationController _positionController;
  late final AnimationController _lensController;
  late final AnimationController _minimizeController;
  late final AnimationController _searchController;

  ValueListenable<GlassScrollChromeState>? _scrollListenable;
  bool _scrollMinimized = false;
  bool _temporarilyExpanded = false;
  bool _searchActiveInternal = false;

  bool _isDragging = false;
  bool _isPressed = false;
  int _lastHapticIndex = 0;
  double _velocityX = 0.0;
  double? _pendingFlingVelocity;
  final Set<int> _trackedPointers = <int>{};
  final GlobalKey _searchBarKey = GlobalKey(
    debugLabel: 'GlassTabBar.searchBar',
  );
  bool _dragCancelled = false;

  bool get _searchActive =>
      widget.search != null && (widget.isSearchActive ?? _searchActiveInternal);

  bool get _effectiveMinimized {
    if (_searchActive) return false;
    if (widget.minimized != null) return widget.minimized!;
    if (widget.minimizeBehavior == GlassTabBarMinimizeBehavior.never) {
      return false;
    }
    return _scrollMinimized && !_temporarilyExpanded;
  }

  @override
  void initState() {
    super.initState();
    final clamped = _clampedIndex(widget.selectedIndex);
    _lastHapticIndex = clamped;
    _positionController = AnimationController.unbounded(
      vsync: this,
      value: clamped.toDouble(),
    );
    _lensController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _searchActiveInternal = widget.isSearchActive ?? false;
    _searchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 220),
      value: _searchActive ? 1.0 : 0.0,
    );
    _minimizeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 220),
      value: (widget.minimized == true && !_searchActive) ? 1.0 : 0.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextListenable = GlassScrollChromeScope.maybeOf(context);
    if (nextListenable != _scrollListenable) {
      _scrollListenable?.removeListener(_onScrollChromeChanged);
      _scrollListenable = nextListenable;
      _scrollListenable?.addListener(_onScrollChromeChanged);
    }
    _scrollMinimized = _computeScrollMinimized(_scrollListenable?.value);
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    _syncMinimizeController(immediate: reduceMotion);
    _syncSearchController(immediate: reduceMotion);
  }

  @override
  void didUpdateWidget(GlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIndex = _clampedIndex(widget.selectedIndex);
    if (!_isDragging &&
        (oldWidget.selectedIndex != widget.selectedIndex ||
            oldWidget.items.length != widget.items.length)) {
      final velocity = _pendingFlingVelocity ?? 0.0;
      _pendingFlingVelocity = null;
      _lastHapticIndex = nextIndex;
      _animateToIndex(nextIndex.toDouble(), velocity: velocity);
    }
    final prevSearchActive =
        oldWidget.search != null &&
        (oldWidget.isSearchActive ?? _searchActiveInternal);
    final searchCleared = oldWidget.search != null && widget.search == null;
    if (searchCleared) {
      _searchActiveInternal = false;
    } else if (oldWidget.isSearchActive != widget.isSearchActive) {
      _searchActiveInternal = widget.isSearchActive ?? false;
    }
    final nextSearchActive = _searchActive;
    final searchActiveChanged = prevSearchActive != nextSearchActive;
    if (searchActiveChanged || searchCleared) {
      _syncSearchController();
    }
    if (!prevSearchActive && nextSearchActive) {
      _temporarilyExpanded = false;
      _cancelActiveDrag();
    }
    if (oldWidget.minimizeBehavior != widget.minimizeBehavior) {
      _temporarilyExpanded = false;
      _scrollMinimized = _computeScrollMinimized(_scrollListenable?.value);
    }
    if (oldWidget.minimized != widget.minimized) {
      _temporarilyExpanded = false;
      if (widget.minimized == true) {
        _cancelActiveDrag();
      }
    }
    if (searchActiveChanged ||
        searchCleared ||
        oldWidget.minimized != widget.minimized ||
        oldWidget.minimizeBehavior != widget.minimizeBehavior) {
      _syncMinimizeController();
    }
  }

  @override
  void dispose() {
    _scrollListenable?.removeListener(_onScrollChromeChanged);
    _positionController.dispose();
    _lensController.dispose();
    _minimizeController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  bool _computeScrollMinimized(GlassScrollChromeState? state) {
    if (state == null) return false;
    return switch (widget.minimizeBehavior) {
      GlassTabBarMinimizeBehavior.never => false,
      GlassTabBarMinimizeBehavior.onScrollDown => state.isMinimized,
      GlassTabBarMinimizeBehavior.onScrollUp =>
        !state.isScrollingDown && state.scrollOffset > 16.0,
    };
  }

  void _onScrollChromeChanged() {
    if (!mounted) return;
    final next = _computeScrollMinimized(_scrollListenable?.value);
    if (next == _scrollMinimized) return;
    _scrollMinimized = next;
    _temporarilyExpanded = false;
    _syncMinimizeController();
  }

  void _cancelActiveDrag() {
    final wasDragging = _isDragging;
    final hadActive =
        wasDragging ||
        _isPressed ||
        _pendingFlingVelocity != null ||
        _trackedPointers.isNotEmpty;
    _isDragging = false;
    _isPressed = false;
    _velocityX = 0.0;
    _pendingFlingVelocity = null;
    _dragCancelled = wasDragging;
    _trackedPointers.clear();
    if (!hadActive) return;
    _setLensActive(false);
    final current = _clampedIndex(widget.selectedIndex);
    _lastHapticIndex = current;
    _positionController.value = current.toDouble();
  }

  void _syncMinimizeController({bool? immediate}) {
    final target = _effectiveMinimized ? 1.0 : 0.0;
    if (target > 0.5) {
      _cancelActiveDrag();
    }
    final instant = immediate ?? GlassTheme.reduceMotionOf(context);
    if (instant) {
      _minimizeController.value = target;
      return;
    }
    if (target > 0.5) {
      _minimizeController.forward();
    } else {
      _minimizeController.reverse();
    }
  }

  void _syncSearchController({bool? immediate}) {
    final target = _searchActive ? 1.0 : 0.0;
    if (target > 0.5) {
      _cancelActiveDrag();
    }
    final instant = immediate ?? GlassTheme.reduceMotionOf(context);
    if (instant) {
      _searchController.value = target;
      return;
    }
    if (target > 0.5) {
      _searchController.forward();
    } else {
      _searchController.reverse();
    }
  }

  void _activateSearch() {
    final search = widget.search;
    if (search == null || _searchActive) return;
    _cancelActiveDrag();
    if (widget.isSearchActive == null) {
      setState(() {
        _searchActiveInternal = true;
        _temporarilyExpanded = false;
      });
      _syncSearchController();
      _syncMinimizeController();
    }
    search.onActiveChanged?.call(true);
  }

  void _deactivateSearch() {
    final search = widget.search;
    if (search == null || !_searchActive) return;
    if (widget.isSearchActive == null) {
      setState(() => _searchActiveInternal = false);
      _syncSearchController();
      _syncMinimizeController();
    }
    search.onActiveChanged?.call(false);
  }

  void _expandFromMinimizedPill() {
    if (!_effectiveMinimized) return;
    _emitSelectionFeedback();
    setState(() => _temporarilyExpanded = true);
    _syncMinimizeController();
  }

  int _clampedIndex(int index) => index.clamp(0, widget.items.length - 1);

  void _emitSelectionFeedback() {
    if (widget.enableHaptics) {
      GlassTheme.feedbackOf(context).trigger(GlassFeedbackKind.selection);
    }
  }

  void _animateToIndex(double target, {double velocity = 0.0}) {
    if (GlassTheme.reduceMotionOf(context)) {
      _positionController.value = target;
      return;
    }
    _positionController.animateWith(
      SpringSimulation(
        _slideSpring,
        _positionController.value,
        target,
        velocity,
      ),
    );
  }

  void _setLensActive(bool active) {
    if (GlassTheme.reduceMotionOf(context)) {
      _lensController.value = active ? 1.0 : 0.0;
      return;
    }
    if (active) {
      _lensController.forward();
    } else {
      _lensController.reverse();
    }
  }

  int _indexForLocalX(double localX, double trackWidth, {required bool isRtl}) {
    final innerWidth = (trackWidth - widget.padding.horizontal).clamp(
      1.0,
      double.infinity,
    );
    final tabWidth = innerWidth / widget.items.length;
    final raw = ((localX - widget.padding.left) / tabWidth).floor();
    final clamped = _clampedIndex(raw);
    return isRtl ? _clampedIndex(widget.items.length - 1 - clamped) : clamped;
  }

  void _handlePanStart() {
    if (_effectiveMinimized || _searchActive) return;
    _dragCancelled = false;
    _pendingFlingVelocity = null;
    setState(() {
      _isDragging = true;
      _isPressed = true;
      _velocityX = 0.0;
      _lastHapticIndex = _clampedIndex(_positionController.value.round());
    });
    _setLensActive(true);
    _positionController.stop();
  }

  void _handlePanUpdate(
    DragUpdateDetails details,
    double trackWidth, {
    required bool isRtl,
  }) {
    if (_dragCancelled || !_isDragging) return;
    final count = widget.items.length;
    final innerWidth = (trackWidth - widget.padding.horizontal).clamp(
      1.0,
      double.infinity,
    );
    final tabWidth = innerWidth / count;
    final logicalDelta = isRtl ? -details.delta.dx : details.delta.dx;
    final nextPos = (_positionController.value + logicalDelta / tabWidth).clamp(
      0.0,
      (count - 1).toDouble(),
    );
    _positionController.value = nextPos;
    _velocityX = logicalDelta;

    final nearest = _clampedIndex(nextPos.round());
    if (nearest != _lastHapticIndex) {
      _lastHapticIndex = nearest;
      _emitSelectionFeedback();
    }
  }

  void _handlePanEnd(DragEndDetails details, {required bool isRtl}) {
    if (_dragCancelled || !_isDragging) {
      _dragCancelled = false;
      _pendingFlingVelocity = null;
      final current = _clampedIndex(widget.selectedIndex);
      setState(() {
        _isDragging = false;
        _isPressed = false;
        _velocityX = 0.0;
        _lastHapticIndex = current;
      });
      _setLensActive(false);
      _animateToIndex(current.toDouble());
      return;
    }
    final logicalVelocity = isRtl
        ? -details.velocity.pixelsPerSecond.dx
        : details.velocity.pixelsPerSecond.dx;
    final velocityTabs = logicalVelocity / 240.0;
    final target = _clampedIndex(
      (_positionController.value + velocityTabs * 0.14).round(),
    );
    final clampedVelocity = velocityTabs.clamp(-6.0, 6.0);
    setState(() {
      _isDragging = false;
      _isPressed = false;
      _velocityX = 0.0;
    });
    _setLensActive(false);
    if (target != widget.selectedIndex) {
      if (target != _lastHapticIndex) {
        _lastHapticIndex = target;
        _emitSelectionFeedback();
      }
      _pendingFlingVelocity = clampedVelocity;
      widget.onSelected(target);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _isDragging || _pendingFlingVelocity == null) return;
        _pendingFlingVelocity = null;
        final current = _clampedIndex(widget.selectedIndex);
        _lastHapticIndex = current;
        _animateToIndex(current.toDouble());
      });
    } else {
      _pendingFlingVelocity = null;
      _lastHapticIndex = target;
      _animateToIndex(target.toDouble(), velocity: clampedVelocity);
    }
  }

  void _handleTap(int index) {
    if (_effectiveMinimized || _searchActive) return;
    _dragCancelled = false;
    _pendingFlingVelocity = null;
    if (index != widget.selectedIndex) {
      _emitSelectionFeedback();
      widget.onSelected(index);
    } else {
      _animateToIndex(index.toDouble());
    }
  }

  Widget _buildTabCapsule({
    required double? explicitWidth,
    required bool isRtl,
    required bool isDark,
    required bool isLiveGlass,
    required Color restingFill,
    required List<double>? restingBackdropMatrix,
    required double restingBackdropBlurSigma,
    required Color activeColor,
    required Color inactiveColor,
    required Color badgeColor,
    required double radius,
    required double innerRadius,
    required bool grouped,
  }) {
    final count = widget.items.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth =
            explicitWidth ??
            (constraints.hasBoundedWidth
                ? constraints.maxWidth
                : count * 92.0 + widget.padding.horizontal);
        final innerWidth = (totalWidth - widget.padding.horizontal).clamp(
          0.0,
          double.infinity,
        );
        final tabWidth = innerWidth / count;
        final pillHeight = (widget.height - widget.padding.vertical).clamp(
          0.0,
          widget.height,
        );

        final interactive = Listener(
          onPointerDown: (event) {
            if (event.buttons == kPrimaryButton) {
              _trackedPointers.add(event.pointer);
              _dragCancelled = false;
            }
          },
          onPointerUp: (event) {
            if (_trackedPointers.remove(event.pointer)) {
              _dragCancelled = false;
            }
          },
          onPointerCancel: (event) {
            if (_trackedPointers.remove(event.pointer)) {
              _dragCancelled = true;
            }
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => _handlePanStart(),
            onHorizontalDragUpdate: (d) =>
                _handlePanUpdate(d, totalWidth, isRtl: isRtl),
            onHorizontalDragEnd: (d) => _handlePanEnd(d, isRtl: isRtl),
            onHorizontalDragCancel: () {
              _dragCancelled = false;
              _pendingFlingVelocity = null;
              setState(() {
                _isDragging = false;
                _isPressed = false;
                _velocityX = 0.0;
              });
              _setLensActive(false);
              _animateToIndex(_clampedIndex(widget.selectedIndex).toDouble());
            },
            onTapDown: (_) {
              if (_effectiveMinimized || _searchActive) return;
              setState(() => _isPressed = true);
              _setLensActive(true);
            },
            onTapUp: (d) {
              final wasPressed = _isPressed;
              setState(() => _isPressed = false);
              _setLensActive(false);
              if (!wasPressed || _effectiveMinimized || _searchActive) return;
              _handleTap(
                _indexForLocalX(d.localPosition.dx, totalWidth, isRtl: isRtl),
              );
            },
            onTapCancel: () {
              setState(() => _isPressed = false);
              _setLensActive(false);
            },
            child: SizedBox(
              width: totalWidth,
              height: widget.height,
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _positionController,
                  _lensController,
                ]),
                builder: (context, _) {
                  final pos = _positionController.value.clamp(
                    -0.08,
                    (count - 1) + 0.08,
                  );
                  final lensT = Curves.easeOutCubic.transform(
                    _lensController.value,
                  );
                  final scale = ui.lerpDouble(1.0, 1.04, lensT)!;
                  final squash =
                      (_velocityX.abs() / 60.0).clamp(0.0, 0.06) * lensT;
                  final visualPos = isRtl ? (count - 1 - pos) : pos;
                  final pillLeft = widget.padding.left + visualPos * tabWidth;
                  final activeIdx = _clampedIndex(pos.round());
                  final activeTransform =
                      _isDragging || _isPressed || lensT > 0.01;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: pillLeft,
                        top: widget.padding.top,
                        width: tabWidth,
                        height: pillHeight,
                        child: IgnorePointer(
                          child: GlassLensThumb(
                            lensProgress: lensT,
                            shape: LiquidRoundedSuperellipse(
                              borderRadius: innerRadius,
                            ),
                            restingColor: restingFill,
                            restingBackdropMatrix: restingBackdropMatrix,
                            restingBackdropBlurSigma: restingBackdropBlurSigma,
                            restingMinOpacity: 0.14,
                            restingShadows: const [],
                            scaleX: activeTransform ? scale + squash : 1.0,
                            scaleY: activeTransform
                                ? scale - squash * 0.5
                                : 1.0,
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Padding(
                          padding: widget.padding,
                          child: Row(
                            children: [
                              for (var i = 0; i < count; i++)
                                Expanded(
                                  child: _TabButton(
                                    item: widget.items[i],
                                    isSelected: i == activeIdx,
                                    isDark: isDark,
                                    isLiveGlass: isLiveGlass,
                                    color: i == activeIdx
                                        ? activeColor
                                        : inactiveColor,
                                    badgeColor: badgeColor,
                                    onTap: () => _handleTap(i),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );

        return GlassContainer(
          shape: LiquidRoundedSuperellipse(borderRadius: radius),
          role: GlassSurfaceRole.chrome,
          tintColor: widget.tintColor,
          useOwnLayer: grouped ? false : widget.useOwnLayer,
          grouped: grouped,
          surfaceStyle: widget.surfaceStyle,
          clipBehavior: Clip.none,
          child: InheritedGlassSurfaceStyle(
            surfaceStyle: GlassSurfaceStyle.solid,
            child: interactive,
          ),
        );
      },
    );
  }

  Widget _buildCompactTabPill({
    double? width,
    required double height,
    required double radius,
    required Color iconColor,
    required bool useVibrantAccent,
    required bool isLiveGlass,
    required String semanticLabel,
    required VoidCallback onTap,
    required bool grouped,
  }) {
    final activeItem = widget.items[_clampedIndex(widget.selectedIndex)];
    final iconWidget = IconTheme.merge(
      data: IconThemeData(size: 22, color: iconColor),
      child: activeItem.activeIcon ?? activeItem.icon,
    );
    return GlassContainer(
      width: width,
      height: height,
      shape: LiquidRoundedSuperellipse(borderRadius: radius),
      role: GlassSurfaceRole.chrome,
      tintColor: widget.tintColor,
      useOwnLayer: grouped ? false : widget.useOwnLayer,
      grouped: grouped,
      surfaceStyle: widget.surfaceStyle,
      child: InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: Semantics(
          button: true,
          label: semanticLabel,
          onTap: onTap,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Center(
              child: useVibrantAccent
                  ? GlassVibrantTint(
                      color: iconColor,
                      enabled: isLiveGlass,
                      child: iconWidget,
                    )
                  : iconWidget,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchCapsule({
    required GlassTabBarSearch search,
    required double width,
    required double expandedWidth,
    required double compactSize,
    required double searchT,
    required Color fg,
    required bool grouped,
  }) {
    final showInput = searchT > 0.01 || _searchActive;
    if (showInput) {
      final searchBar = GlassSearchBar(
        key: _searchBarKey,
        controller: search.controller,
        focusNode: search.focusNode,
        placeholder: search.placeholder,
        autofocus: search.autofocus && _searchActive,
        cancelAsIcon: true,
        cancelButtonAlwaysVisible: true,
        height: compactSize,
        tintColor: widget.tintColor,
        surfaceStyle: widget.surfaceStyle,
        useOwnLayer: grouped ? false : widget.useOwnLayer,
        grouped: grouped,
        onChanged: search.onChanged,
        onSubmitted: search.onSubmitted,
        onCancel: _deactivateSearch,
      );
      if (searchT >= 0.99) {
        return SizedBox(width: width, height: compactSize, child: searchBar);
      }
      final barWidth = math.max(
        math.min(compactSize + 104.0, expandedWidth),
        width,
      );
      return SizedBox(
        width: width,
        height: compactSize,
        child: ClipRect(
          child: OverflowBox(
            alignment: AlignmentDirectional.centerEnd,
            minWidth: barWidth,
            maxWidth: math.max(barWidth, expandedWidth),
            child: SizedBox(width: barWidth, child: searchBar),
          ),
        ),
      );
    }

    return GlassContainer(
      width: width,
      height: compactSize,
      shape: LiquidRoundedSuperellipse(borderRadius: compactSize / 2),
      role: GlassSurfaceRole.chrome,
      tintColor: widget.tintColor,
      useOwnLayer: grouped ? false : widget.useOwnLayer,
      grouped: grouped,
      surfaceStyle: widget.surfaceStyle,
      child: InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: Semantics(
          button: true,
          label: search.semanticLabel,
          onTap: _activateSearch,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _activateSearch,
            child: Center(
              child: Icon(CupertinoIcons.search, size: 22, color: fg),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final brightness = GlassTheme.brightnessOf(context);
    final isDark = brightness == Brightness.dark;
    final colors = GlassTheme.colorsOf(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final radius = widget.borderRadius ?? widget.height / 2;
    final innerRadius = radius <= 0
        ? 0.0
        : (radius - widget.padding.top).clamp(0.0, radius);

    final effectiveStyle =
        widget.surfaceStyle ?? InheritedGlassSurfaceStyle.of(context);
    final isLiveGlass =
        effectiveStyle == GlassSurfaceStyle.glass && !reduceTransparency;
    final useBackdropPill = widget.selectedColor == null && isLiveGlass;
    final restingBackdropMatrix = useBackdropPill
        ? (isDark
              ? GlassLensThumb.ios27TabSelectionDarkMatrix
              : GlassLensThumb.ios27TabSelectionLightMatrix)
        : null;
    final restingBackdropBlurSigma = useBackdropPill ? 2.0 : 0.0;
    final restingFill =
        widget.selectedColor ??
        (reduceTransparency
            ? (isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA))
            : (isDark ? const Color(0x22FFFFFF) : const Color(0x14000000)));
    final activeColor = colors.accent;
    final inactiveColor = colors.labelPrimary;
    final trailingAction = widget.trailingAction;
    final search = widget.search;
    final hasDynamicMode =
        search != null ||
        widget.minimizeBehavior != GlassTabBarMinimizeBehavior.never ||
        widget.minimized != null;

    Widget bar;
    if (!hasDynamicMode) {
      final capsule = _buildTabCapsule(
        explicitWidth: null,
        isRtl: isRtl,
        isDark: isDark,
        isLiveGlass: isLiveGlass,
        restingFill: restingFill,
        restingBackdropMatrix: restingBackdropMatrix,
        restingBackdropBlurSigma: restingBackdropBlurSigma,
        activeColor: activeColor,
        inactiveColor: inactiveColor,
        badgeColor: colors.destructive,
        radius: radius,
        innerRadius: innerRadius,
        grouped: false,
      );
      bar = LayoutBuilder(
        builder: (context, constraints) {
          final bounded = constraints.hasBoundedWidth;
          return Row(
            mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (bounded) Expanded(child: capsule) else capsule,
              if (trailingAction != null) ...[
                SizedBox(width: widget.actionSpacing),
                trailingAction,
              ],
            ],
          );
        },
      );
    } else {
      final useBlendGroup = search != null && !reduceTransparency;
      final compactSize = math.min(56.0, widget.height);

      final dynamicRow = AnimatedBuilder(
        animation: Listenable.merge([_minimizeController, _searchController]),
        builder: (context, _) {
          final minT = Curves.easeOutCubic.transform(
            _minimizeController.value.clamp(0.0, 1.0),
          );
          final searchT = Curves.easeOutCubic.transform(
            _searchController.value.clamp(0.0, 1.0),
          );

          Widget buildRow(BuildContext ctx, BoxConstraints constraints) {
            final bounded = constraints.hasBoundedWidth;
            final trailingReserved = search != null
                ? compactSize + widget.actionSpacing
                : (trailingAction != null ? 56.0 + widget.actionSpacing : 0.0);
            final totalRowWidth = bounded
                ? constraints.maxWidth
                : widget.items.length * 92.0 +
                      widget.padding.horizontal +
                      trailingReserved;
            final gap = (search != null || trailingAction != null)
                ? widget.actionSpacing
                : 0.0;
            final available = math.max(0.0, totalRowWidth - gap);
            final collapseFactor = math.max(minT, searchT);

            if (search != null) {
              final searchClosedW = math.min(compactSize, available);
              final expandedTabW = math.max(
                searchClosedW,
                available - searchClosedW,
              );
              final expandedSearchW = math.max(0.0, available - searchClosedW);
              final tabW = ui.lerpDouble(
                expandedTabW,
                searchClosedW,
                collapseFactor,
              )!;
              final searchW = ui.lerpDouble(
                searchClosedW,
                expandedSearchW,
                searchT,
              )!;
              final showCompactLeading = collapseFactor > 0.5;
              final tabHeight = ui.lerpDouble(
                widget.height,
                compactSize,
                collapseFactor,
              )!;
              final activeItem =
                  widget.items[_clampedIndex(widget.selectedIndex)];
              final isSearchReturn = searchT > 0.5;
              final leadingWidget = showCompactLeading
                  ? _buildCompactTabPill(
                      width: tabW,
                      height: tabHeight,
                      radius: math.min(radius, tabHeight / 2),
                      iconColor: isSearchReturn ? inactiveColor : activeColor,
                      useVibrantAccent: !isSearchReturn,
                      isLiveGlass: isLiveGlass,
                      semanticLabel: isSearchReturn
                          ? 'Close search'
                          : 'Expand tabs (${activeItem.label})',
                      onTap: isSearchReturn
                          ? _deactivateSearch
                          : _expandFromMinimizedPill,
                      grouped: useBlendGroup,
                    )
                  : _buildTabCapsule(
                      explicitWidth: tabW,
                      isRtl: isRtl,
                      isDark: isDark,
                      isLiveGlass: isLiveGlass,
                      restingFill: restingFill,
                      restingBackdropMatrix: restingBackdropMatrix,
                      restingBackdropBlurSigma: restingBackdropBlurSigma,
                      activeColor: activeColor,
                      inactiveColor: inactiveColor,
                      badgeColor: colors.destructive,
                      radius: radius,
                      innerRadius: innerRadius,
                      grouped: useBlendGroup,
                    );

              final searchWidget = _buildSearchCapsule(
                search: search,
                width: searchW,
                expandedWidth: expandedSearchW,
                compactSize: compactSize,
                searchT: searchT,
                fg: inactiveColor,
                grouped: useBlendGroup,
              );

              final row = Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  leadingWidget,
                  if (gap > 0 && minT > 0.01 && searchT < 0.01)
                    const Spacer()
                  else if (gap > 0)
                    SizedBox(width: gap),
                  searchWidget,
                ],
              );
              return SizedBox(
                width: totalRowWidth,
                height: widget.height,
                child: row,
              );
            }

            final showCompactLeading = minT > 0.5;
            final tabHeight = ui.lerpDouble(widget.height, compactSize, minT)!;
            final activeItem =
                widget.items[_clampedIndex(widget.selectedIndex)];
            final leadingWidget = showCompactLeading
                ? _buildCompactTabPill(
                    width: null,
                    height: tabHeight,
                    radius: math.min(radius, tabHeight / 2),
                    iconColor: activeColor,
                    useVibrantAccent: true,
                    isLiveGlass: isLiveGlass,
                    semanticLabel: 'Expand tabs (${activeItem.label})',
                    onTap: _expandFromMinimizedPill,
                    grouped: false,
                  )
                : _buildTabCapsule(
                    explicitWidth: null,
                    isRtl: isRtl,
                    isDark: isDark,
                    isLiveGlass: isLiveGlass,
                    restingFill: restingFill,
                    restingBackdropMatrix: restingBackdropMatrix,
                    restingBackdropBlurSigma: restingBackdropBlurSigma,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    badgeColor: colors.destructive,
                    radius: radius,
                    innerRadius: innerRadius,
                    grouped: false,
                  );

            return SizedBox(
              width: totalRowWidth,
              height: widget.height,
              child: CustomMultiChildLayout(
                delegate: _TabBarMinimizeLayoutDelegate(
                  minT: minT,
                  compactSize: compactSize,
                  leadingHeight: showCompactLeading ? tabHeight : widget.height,
                  gap: gap,
                  isRtl: isRtl,
                  hasTrailing: trailingAction != null,
                ),
                children: [
                  LayoutId(id: _TabBarSlot.leading, child: leadingWidget),
                  if (trailingAction != null)
                    LayoutId(id: _TabBarSlot.trailing, child: trailingAction),
                ],
              ),
            );
          }

          final layout = LayoutBuilder(builder: buildRow);
          if (!useBlendGroup) return layout;
          return GlassLayer(
            role: GlassSurfaceRole.chrome,
            child: LiquidGlassBlendGroup(
              blend: 18.0 * math.sin(searchT * math.pi),
              child: layout,
            ),
          );
        },
      );

      bar = dynamicRow;
    }

    final accessory = widget.bottomAccessory;
    final content = accessory != null
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              accessory,
              SizedBox(height: widget.accessorySpacing),
              bar,
            ],
          )
        : bar;

    return BackdropGroup(child: content);
  }
}

enum _TabBarSlot { leading, trailing }

class _TabBarMinimizeLayoutDelegate extends MultiChildLayoutDelegate {
  _TabBarMinimizeLayoutDelegate({
    required this.minT,
    required this.compactSize,
    required this.leadingHeight,
    required this.gap,
    required this.isRtl,
    required this.hasTrailing,
  });

  final double minT;
  final double compactSize;
  final double leadingHeight;
  final double gap;
  final bool isRtl;
  final bool hasTrailing;

  @override
  void performLayout(Size size) {
    var trailingWidth = 0.0;
    if (hasTrailing && hasChild(_TabBarSlot.trailing)) {
      final trailingSize = layoutChild(
        _TabBarSlot.trailing,
        BoxConstraints(maxWidth: size.width, maxHeight: size.height),
      );
      trailingWidth = trailingSize.width;
      final trailingDx = isRtl ? 0.0 : (size.width - trailingWidth);
      final trailingDy = (size.height - trailingSize.height) / 2;
      positionChild(_TabBarSlot.trailing, Offset(trailingDx, trailingDy));
    }

    if (hasChild(_TabBarSlot.leading)) {
      final reserved = hasTrailing ? (trailingWidth + gap) : 0.0;
      final availableForLeading = math.max(0.0, size.width - reserved);
      final compactW = math.min(compactSize, availableForLeading);
      final leadingW = ui.lerpDouble(availableForLeading, compactW, minT)!;
      final clampedH = math.min(leadingHeight, size.height);
      final leadingSize = layoutChild(
        _TabBarSlot.leading,
        BoxConstraints.tightFor(width: leadingW, height: clampedH),
      );
      final leadingDx = isRtl ? (size.width - leadingSize.width) : 0.0;
      final leadingDy = (size.height - leadingSize.height) / 2;
      positionChild(_TabBarSlot.leading, Offset(leadingDx, leadingDy));
    }
  }

  @override
  bool shouldRelayout(_TabBarMinimizeLayoutDelegate oldDelegate) =>
      oldDelegate.minT != minT ||
      oldDelegate.compactSize != compactSize ||
      oldDelegate.leadingHeight != leadingHeight ||
      oldDelegate.gap != gap ||
      oldDelegate.isRtl != isRtl ||
      oldDelegate.hasTrailing != hasTrailing;
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.item,
    required this.isSelected,
    required this.isDark,
    required this.isLiveGlass,
    required this.color,
    required this.badgeColor,
    required this.onTap,
  });

  final GlassTabItem item;
  final bool isSelected;
  final bool isDark;
  final bool isLiveGlass;
  final Color color;
  final Color badgeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeCount = item.badgeCount ?? 0;
    final hasBadge = badgeCount > 0;
    final badgeText = badgeCount > 99 ? '99+' : '$badgeCount';
    final semanticBase = item.semanticLabel ?? item.label;
    final fullLabel = hasBadge
        ? '$semanticBase, $badgeText unread'
        : semanticBase;

    // Pass pure white/black for unselected live-glass tabs so GlassVibrantTint
    // selects Apple's exact monochrome branch (0.3125 / +0.9375 Dark,
    // 0.3125 / -0.2500 Light), matching UITabBar ContentView.
    final vibrantColor = isSelected
        ? color
        : (isLiveGlass
              ? (isDark ? CupertinoColors.white : CupertinoColors.black)
              : color);

    final iconGlyph = IconTheme.merge(
      data: IconThemeData(size: 22, color: color),
      child: isSelected ? (item.activeIcon ?? item.icon) : item.icon,
    );
    final labelText = Text(
      item.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.0,
        color: color,
        decoration: TextDecoration.none,
      ),
    );

    return Semantics(
      button: true,
      selected: isSelected,
      label: fullLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  GlassVibrantTint(
                    color: vibrantColor,
                    enabled: isLiveGlass,
                    child: iconGlyph,
                  ),
                  if (hasBadge)
                    PositionedDirectional(
                      top: -4,
                      end: -10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4.5,
                            vertical: 1,
                          ),
                          child: Text(
                            badgeText,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: CupertinoColors.white,
                              height: 1.1,
                              fontFeatures: [FontFeature.tabularFigures()],
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              GlassVibrantTint(
                color: vibrantColor,
                enabled: isLiveGlass,
                child: labelText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
