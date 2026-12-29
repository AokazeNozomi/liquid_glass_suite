import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../theme/glass_theme.dart';

/// Immutable scroll-chrome metrics published by [GlassScrollChromeScope].
@immutable
class GlassScrollChromeState {
  const GlassScrollChromeState({
    this.scrollOffset = 0.0,
    this.bottomDistance = 0.0,
    this.isScrollingDown = false,
    this.isMinimized = false,
  }) : assert(scrollOffset >= 0.0),
       assert(bottomDistance >= 0.0);

  /// Distance scrolled past `minScrollExtent` in logical pixels (`>= 0`).
  final double scrollOffset;

  /// Remaining distance to `maxScrollExtent` in logical pixels (`>= 0`).
  final double bottomDistance;

  /// Whether the most recent in-range vertical scroll moved downward.
  final bool isScrollingDown;

  /// Whether floating chrome should minimize after passing the scroll threshold.
  final bool isMinimized;

  GlassScrollChromeState copyWith({
    double? scrollOffset,
    double? bottomDistance,
    bool? isScrollingDown,
    bool? isMinimized,
  }) {
    return GlassScrollChromeState(
      scrollOffset: scrollOffset ?? this.scrollOffset,
      bottomDistance: bottomDistance ?? this.bottomDistance,
      isScrollingDown: isScrollingDown ?? this.isScrollingDown,
      isMinimized: isMinimized ?? this.isMinimized,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassScrollChromeState &&
          scrollOffset == other.scrollOffset &&
          bottomDistance == other.bottomDistance &&
          isScrollingDown == other.isScrollingDown &&
          isMinimized == other.isMinimized;

  @override
  int get hashCode =>
      Object.hash(scrollOffset, bottomDistance, isScrollingDown, isMinimized);
}

/// Controller backing a [GlassScrollChromeScope] so floating chrome widgets
/// react to scroll changes without rebuilding the scrollable subtree.
class GlassScrollChromeController
    extends ValueNotifier<GlassScrollChromeState> {
  GlassScrollChromeController([super.value = const GlassScrollChromeState()]);

  int _writeEpoch = 0;

  @override
  set value(GlassScrollChromeState newValue) {
    _writeEpoch++;
    super.value = newValue;
  }

  /// Resets all scroll-chrome metrics to their resting top-of-page state.
  void reset() {
    value = const GlassScrollChromeState();
  }
}

class _GlassScrollChromeInherited extends InheritedWidget {
  const _GlassScrollChromeInherited({
    required this.listenable,
    required super.child,
  });

  final ValueListenable<GlassScrollChromeState> listenable;

  @override
  bool updateShouldNotify(_GlassScrollChromeInherited oldWidget) =>
      listenable != oldWidget.listenable;
}

/// Declarative scroll-chrome coordinator that tracks the primary vertical
/// (`depth == 0 && axis == Axis.vertical`) scrollable and publishes a
/// [ValueListenable] of [GlassScrollChromeState] with zero descendant rebuilds
/// on scroll.
class GlassScrollChromeScope extends StatefulWidget {
  const GlassScrollChromeScope({
    super.key,
    required this.child,
    this.controller,
    this.minimizeThreshold = 24.0,
    this.expandThreshold = 16.0,
  });

  /// Subtree containing the primary vertical scrollable and optional floating
  /// chrome consumers.
  final Widget child;

  /// Optional external controller; created and disposed internally when `null`.
  final GlassScrollChromeController? controller;

  /// Cumulative downward scroll distance (logical px) required to minimize
  /// floating chrome once scrolled past the top edge.
  final double minimizeThreshold;

  /// Cumulative upward scroll distance (logical px) required to expand
  /// minimized chrome.
  final double expandThreshold;

  /// Returns the nearest ancestor [GlassScrollChromeState] listenable, or
  /// `null` if no [GlassScrollChromeScope] is present.
  static ValueListenable<GlassScrollChromeState>? maybeOf(
    BuildContext context,
  ) {
    return context
        .dependOnInheritedWidgetOfExactType<_GlassScrollChromeInherited>()
        ?.listenable;
  }

  /// Returns the current [GlassScrollChromeState] value from the nearest
  /// ancestor [GlassScrollChromeScope], or default resting state if absent.
  static GlassScrollChromeState stateOf(BuildContext context) {
    return maybeOf(context)?.value ?? const GlassScrollChromeState();
  }

  @override
  State<GlassScrollChromeScope> createState() => _GlassScrollChromeScopeState();
}

class _GlassScrollChromeScopeState extends State<GlassScrollChromeScope> {
  GlassScrollChromeController? _internalController;
  double? _lastPixels;
  double _deltaAccum = 0.0;
  GlassScrollChromeState? _pendingState;
  int _pendingEpoch = 0;
  GlassScrollChromeController? _scheduledController;

  GlassScrollChromeController get _controller =>
      widget.controller ??
      (_internalController ??= GlassScrollChromeController());

  @override
  void didUpdateWidget(GlassScrollChromeScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller == null && widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      }
      _lastPixels = null;
      _deltaAccum = 0.0;
      _pendingState = null;
      _pendingEpoch = 0;
      _scheduledController = null;
    }
  }

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  void _publishState(GlassScrollChromeState next) {
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      final controller = _controller;
      _pendingState = next;
      _pendingEpoch = controller._writeEpoch;
      if (_scheduledController != controller) {
        _scheduledController = controller;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted ||
              _controller != controller ||
              _scheduledController != controller) {
            return;
          }
          final pending = _pendingState;
          final expectedEpoch = _pendingEpoch;
          _pendingState = null;
          _scheduledController = null;
          if (pending == null) return;
          if (controller._writeEpoch != expectedEpoch) return;
          controller.value = pending;
        });
      }
      return;
    }
    _pendingState = null;
    _controller.value = next;
  }

  void _updateFromMetrics(
    ScrollMetrics metrics, {
    required bool isMetricsOnly,
  }) {
    final scrollOffset = (metrics.pixels - metrics.minScrollExtent).clamp(
      0.0,
      double.infinity,
    );
    final bottomDistance = (metrics.maxScrollExtent - metrics.pixels).clamp(
      0.0,
      double.infinity,
    );
    final prev =
        (_pendingState != null && _controller._writeEpoch == _pendingEpoch)
        ? _pendingState!
        : _controller.value;
    var isScrollingDown = prev.isScrollingDown;
    var isMinimized = prev.isMinimized;

    if (metrics.maxScrollExtent <= metrics.minScrollExtent) {
      _deltaAccum = 0.0;
      _lastPixels = metrics.pixels;
      isScrollingDown = false;
      isMinimized = false;
    } else if (isMetricsOnly) {
      // Establish baseline without treating an initial offset as a drag delta.
      _lastPixels ??= metrics.pixels;
      if (scrollOffset <= 8.0) {
        isMinimized = false;
      }
    } else if (!metrics.outOfRange) {
      final last = _lastPixels ?? metrics.minScrollExtent;
      final delta = metrics.pixels - last;
      if (delta.abs() > 0.01) {
        final movingDown = delta > 0;
        if (movingDown != isScrollingDown) {
          _deltaAccum = 0.0;
          isScrollingDown = movingDown;
        }
        _deltaAccum += delta;
        if (isScrollingDown &&
            _deltaAccum >= widget.minimizeThreshold &&
            scrollOffset > 16.0) {
          isMinimized = true;
        } else if (!isScrollingDown && -_deltaAccum >= widget.expandThreshold) {
          isMinimized = false;
        }
      }
      if (scrollOffset <= 8.0) {
        isMinimized = false;
      }
      _lastPixels = metrics.pixels;
    }

    final changed =
        (scrollOffset - prev.scrollOffset).abs() > 0.05 ||
        (bottomDistance - prev.bottomDistance).abs() > 0.05 ||
        isScrollingDown != prev.isScrollingDown ||
        isMinimized != prev.isMinimized;
    if (!changed) return;

    _publishState(
      GlassScrollChromeState(
        scrollOffset: scrollOffset,
        bottomDistance: bottomDistance,
        isScrollingDown: isScrollingDown,
        isMinimized: isMinimized,
      ),
    );
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    _updateFromMetrics(notification.metrics, isMetricsOnly: false);
    return false;
  }

  bool _handleMetrics(ScrollMetricsNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    _updateFromMetrics(notification.metrics, isMetricsOnly: true);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: _handleMetrics,
      child: NotificationListener<ScrollNotification>(
        onNotification: _handleScroll,
        child: _GlassScrollChromeInherited(
          listenable: _controller,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Rendering style for scroll-edge feathering behind floating glass chrome.
enum GlassScrollEdgeStyle {
  /// Multi-band graduated backdrop blur paired with a subtle theme feather.
  blur,

  /// Lightweight theme-aware gradient feather with no backdrop blur pass.
  soft,
}

/// Applies scroll-edge feathering that is strictly invisible at scroll offset
/// `0` and ramps smoothly over the first ~28 pt of scroll.
///
/// Consumes an ancestor [GlassScrollChromeScope] when present, or hosts one
/// automatically so descendants can coordinate bar collapse and tab
/// minimization from a single vertical (`depth == 0`) scroll source with zero
/// subtree rebuilds.
class GlassScrollEdgeEffect extends StatelessWidget {
  const GlassScrollEdgeEffect({
    super.key,
    required this.child,
    this.style = GlassScrollEdgeStyle.blur,
    this.fadeTop = true,
    this.fadeBottom = true,
    this.topFadeHeight = 80,
    this.bottomFadeHeight = 80,
    this.maxSigma = 12,
    this.rampDistance = 28.0,
  });

  /// Scrollable content subtree.
  final Widget child;

  /// Blur + feather or soft feather only.
  final GlassScrollEdgeStyle style;

  /// Enables top scroll-edge effect when scrolled below top.
  final bool fadeTop;

  /// Enables bottom scroll-edge effect when content remains below viewport.
  final bool fadeBottom;

  /// Height of the top edge feather zone in logical pixels.
  final double topFadeHeight;

  /// Height of the bottom edge feather zone in logical pixels.
  final double bottomFadeHeight;

  /// Peak blur sigma at the outer edge when scrolled past [rampDistance].
  final double maxSigma;

  /// Scroll distance (logical px) over which edge intensity ramps `0 → 1`.
  final double rampDistance;

  double _ramp(double distance) {
    if (rampDistance <= 0) return distance > 0 ? 1.0 : 0.0;
    final t = (distance / rampDistance).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  Widget _buildEdgeStack(
    BuildContext context,
    ValueListenable<GlassScrollChromeState> listenable,
  ) {
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final tint = isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    final effectiveStyle = reduceTransparency
        ? GlassScrollEdgeStyle.soft
        : style;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: ValueListenableBuilder<GlassScrollChromeState>(
              valueListenable: listenable,
              builder: (context, state, _) {
                final topFactor = fadeTop ? _ramp(state.scrollOffset) : 0.0;
                final bottomFactor = fadeBottom
                    ? _ramp(state.bottomDistance)
                    : 0.0;
                final showTop = fadeTop && topFactor > 0.001;
                final showBottom = fadeBottom && bottomFactor > 0.001;
                if (!showTop && !showBottom) {
                  return const SizedBox.shrink();
                }
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (showTop)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: topFadeHeight,
                        child: _ScrollEdgeStrip(
                          isTop: true,
                          factor: topFactor,
                          style: effectiveStyle,
                          maxSigma: maxSigma,
                          tint: tint,
                          isDark: isDark,
                        ),
                      ),
                    if (showBottom)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        height: bottomFadeHeight,
                        child: _ScrollEdgeStrip(
                          isTop: false,
                          factor: bottomFactor,
                          style: effectiveStyle,
                          maxSigma: maxSigma,
                          tint: tint,
                          isDark: isDark,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ancestor = GlassScrollChromeScope.maybeOf(context);
    if (ancestor != null) {
      return _buildEdgeStack(context, ancestor);
    }
    return GlassScrollChromeScope(
      child: Builder(
        builder: (scopedContext) => _buildEdgeStack(
          scopedContext,
          GlassScrollChromeScope.maybeOf(scopedContext)!,
        ),
      ),
    );
  }
}

class _ScrollEdgeStrip extends StatelessWidget {
  const _ScrollEdgeStrip({
    required this.isTop,
    required this.factor,
    required this.style,
    required this.maxSigma,
    required this.tint,
    required this.isDark,
  });

  final bool isTop;
  final double factor;
  final GlassScrollEdgeStyle style;
  final double maxSigma;
  final Color tint;
  final bool isDark;

  static const int _bandCount = 5;

  @override
  Widget build(BuildContext context) {
    final peakAlpha = (isDark ? 0.34 : 0.42) * factor;
    final gradient = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: isTop ? Alignment.topCenter : Alignment.bottomCenter,
          end: isTop ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [
            tint.withValues(alpha: peakAlpha),
            tint.withValues(alpha: peakAlpha * 0.45),
            tint.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
    );

    if (style == GlassScrollEdgeStyle.soft || maxSigma <= 0) {
      return gradient;
    }

    // Stepped non-overlapping horizontal BackdropFilter.grouped bands avoid
    // ShaderMask backdrop incompatibilities on Impeller and share one copy.
    final bands = <Widget>[
      for (var i = 0; i < _bandCount; i++)
        Expanded(
          child: ClipRect(
            child: BackdropFilter.grouped(
              filter: ui.ImageFilter.blur(
                sigmaX: _sigmaForBand(i),
                sigmaY: _sigmaForBand(i),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
    ];

    return BackdropGroup(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(children: isTop ? bands : bands.reversed.toList()),
          gradient,
        ],
      ),
    );
  }

  double _sigmaForBand(int index) {
    final t = 1.0 - (index / _bandCount);
    return maxSigma * factor * t * t;
  }
}
