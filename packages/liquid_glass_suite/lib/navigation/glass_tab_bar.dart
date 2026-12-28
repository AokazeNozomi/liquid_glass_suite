import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/physics.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../feedback/glass_feedback.dart';
import '../surfaces/glass_container.dart';
import '../surfaces/glass_lens_thumb.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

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
/// [GlassLensThumb], drag-to-scrub selection, and optional detached trailing
/// action pill sharing one [BackdropGroup].
class GlassTabBar extends StatefulWidget {
  const GlassTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.trailingAction,
    this.height = 62,
    this.padding = const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
    this.borderRadius,
    this.actionSpacing = 12,
    this.surfaceStyle,
    this.useOwnLayer = false,
    this.tintColor,
    this.selectedColor,
    this.enableHaptics = true,
  }) : assert(items.length >= 2, 'GlassTabBar requires at least 2 items');

  /// Ordered tab destinations.
  final List<GlassTabItem> items;

  /// Currently selected tab index.
  final int selectedIndex;

  /// Called when the user taps or scrubs to a destination.
  final ValueChanged<int> onSelected;

  /// Optional detached circular glass action pill (e.g. search or compose)
  /// positioned beside the tab bar inside the shared [BackdropGroup].
  final Widget? trailingAction;

  /// Height of the floating tab capsule in logical pixels.
  final double height;

  /// Inset between the outer capsule and the gliding active pill.
  final EdgeInsets padding;

  /// Optional outer corner radius override; defaults to `height / 2`.
  final double? borderRadius;

  /// Gap between the tab capsule and [trailingAction].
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
  bool _isDragging = false;
  bool _isPressed = false;
  int _lastHapticIndex = 0;
  double _velocityX = 0.0;
  double? _pendingFlingVelocity;
  final Set<int> _trackedPointers = <int>{};
  bool _dragCancelled = false;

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
  }

  @override
  void dispose() {
    _positionController.dispose();
    _lensController.dispose();
    super.dispose();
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
    if (_dragCancelled) {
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
    _dragCancelled = false;
    _pendingFlingVelocity = null;
    if (index != widget.selectedIndex) {
      _emitSelectionFeedback();
      widget.onSelected(index);
    } else {
      _animateToIndex(index.toDouble());
    }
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
    final count = widget.items.length;

    final restingFill =
        widget.selectedColor ??
        (reduceTransparency
            ? (isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA))
            : (isDark ? const Color(0x30000000) : const Color(0x14000000)));
    final activeColor = colors.accent;
    final inactiveColor = colors.labelPrimary;

    final capsule = LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : count * 92.0 + widget.padding.horizontal;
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
              setState(() => _isPressed = true);
              _setLensActive(true);
            },
            onTapUp: (d) {
              setState(() => _isPressed = false);
              _setLensActive(false);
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
                                    color: i == activeIdx
                                        ? activeColor
                                        : inactiveColor,
                                    badgeColor: colors.destructive,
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
          useOwnLayer: widget.useOwnLayer,
          surfaceStyle: widget.surfaceStyle,
          clipBehavior: Clip.none,
          child: InheritedGlassSurfaceStyle(
            surfaceStyle: GlassSurfaceStyle.solid,
            child: interactive,
          ),
        );
      },
    );

    final trailingAction = widget.trailingAction;
    return BackdropGroup(
      child: LayoutBuilder(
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
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.item,
    required this.isSelected,
    required this.color,
    required this.badgeColor,
    required this.onTap,
  });

  final GlassTabItem item;
  final bool isSelected;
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
                  IconTheme.merge(
                    data: IconThemeData(size: 22, color: color),
                    child: isSelected
                        ? (item.activeIcon ?? item.icon)
                        : item.icon,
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
              Text(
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
