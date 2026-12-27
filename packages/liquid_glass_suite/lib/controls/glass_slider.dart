import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../feedback/glass_feedback.dart';
import '../surfaces/glass_lens_thumb.dart';
import '../theme/glass_theme.dart';

/// Continuous iOS 27 Liquid Glass slider whose pill thumb transforms into a
/// clear refractive magnifying lens while pressed or dragged, with rubber-band
/// endpoint stretch and boundary feedback.
class GlassSlider extends StatefulWidget {
  const GlassSlider({
    super.key,
    required this.value,
    this.min = 0.0,
    this.max = 1.0,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.activeColor,
    this.inactiveColor,
    this.trackHeight = 6,
    this.thumbWidth = 34,
    this.thumbHeight = 22,
    this.semanticLabel,
    this.enableHaptics = true,
  }) : assert(max >= min, 'max must be >= min');

  /// Current slider value, clamped to `[min, max]`.
  final double value;

  /// Minimum value.
  final double min;

  /// Maximum value.
  final double max;

  /// Called continuously while scrubbing or tapping the track. `null` disables.
  final ValueChanged<double>? onChanged;

  /// Called when scrubbing starts.
  final ValueChanged<double>? onChangeStart;

  /// Called when scrubbing ends.
  final ValueChanged<double>? onChangeEnd;

  /// Elapsed track fill color; defaults to [GlassThemeData.accentColor].
  final Color? activeColor;

  /// Remaining track fill color.
  final Color? inactiveColor;

  /// Track thickness in logical pixels.
  final double trackHeight;

  /// Pill thumb width in logical pixels.
  final double thumbWidth;

  /// Pill thumb height in logical pixels.
  final double thumbHeight;

  /// Accessibility label for screen readers.
  final String? semanticLabel;

  /// Emits semantic boundary feedback when reaching [min] or [max].
  final bool enableHaptics;

  @override
  State<GlassSlider> createState() => _GlassSliderState();
}

class _GlassSliderState extends State<GlassSlider>
    with TickerProviderStateMixin {
  static const SpringDescription _overscrollSpring = SpringDescription(
    mass: 1.0,
    stiffness: 380.0,
    damping: 28.0,
  );

  late final AnimationController _lensController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
    reverseDuration: const Duration(milliseconds: 220),
  );
  late final AnimationController _overscrollController =
      AnimationController.unbounded(vsync: this, value: 0.0);

  // -1 at min, +1 at max, 0 strictly between endpoints.
  int _lastBoundarySide = 0;
  bool _scrubbing = false;
  late double _lastEmittedValue = widget.value;

  bool get _enabled => widget.onChanged != null;

  @override
  void didUpdateWidget(GlassSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_scrubbing) {
      _lastEmittedValue = widget.value;
    }
  }

  double get _normalized {
    final span = widget.max - widget.min;
    if (span <= 0) return 0.0;
    return ((widget.value - widget.min) / span).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _lensController.dispose();
    _overscrollController.dispose();
    super.dispose();
  }

  void _setLens(bool active) {
    if (!_enabled) return;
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

  void _releaseOverscroll() {
    _lastBoundarySide = 0;
    if (_overscrollController.value == 0.0) return;
    if (GlassTheme.reduceMotionOf(context)) {
      _overscrollController.value = 0.0;
      return;
    }
    _overscrollController.animateWith(
      SpringSimulation(
        _overscrollSpring,
        _overscrollController.value,
        0.0,
        0.0,
      ),
    );
  }

  double _rawNormalizedForLocalX(
    double localX,
    double width, {
    required bool isRtl,
  }) {
    final halfThumb = widget.thumbWidth / 2;
    final usable = (width - widget.thumbWidth).clamp(1.0, double.infinity);
    final effectiveX = isRtl ? (width - localX) : localX;
    return (effectiveX - halfThumb) / usable;
  }

  double _valueFromNormalized(double t) {
    return widget.min + (widget.max - widget.min) * t.clamp(0.0, 1.0);
  }

  void _updateFromLocalX(
    double localX,
    double totalWidth, {
    required bool isRtl,
    required bool allowOverscroll,
    bool isStart = false,
  }) {
    final rawT = _rawNormalizedForLocalX(localX, totalWidth, isRtl: isRtl);
    final next = _valueFromNormalized(rawT);

    final side = rawT <= 0.0 ? -1 : (rawT >= 1.0 ? 1 : 0);
    if (side != 0 && side != _lastBoundarySide) {
      _lastBoundarySide = side;
      if (widget.enableHaptics) {
        GlassTheme.feedbackOf(context).trigger(GlassFeedbackKind.boundary);
      }
    } else if (side == 0) {
      _lastBoundarySide = 0;
    }

    if (allowOverscroll && !GlassTheme.reduceMotionOf(context)) {
      final usable = (totalWidth - widget.thumbWidth).clamp(
        1.0,
        double.infinity,
      );
      final rawPx =
          (rawT < 0.0 ? rawT : (rawT > 1.0 ? rawT - 1.0 : 0.0)) * usable;
      final resisted = rawPx == 0.0
          ? 0.0
          : (rawPx / (1.0 + rawPx.abs() / 48.0)) * 0.25;
      _overscrollController.value = resisted;
    } else if (_overscrollController.value != 0.0) {
      _overscrollController.value = 0.0;
    }

    if (isStart && !_scrubbing) {
      _scrubbing = true;
      widget.onChangeStart?.call(next);
    }
    _lastEmittedValue = next;
    widget.onChanged!(next);
  }

  void _endScrub() {
    if (!_scrubbing) return;
    _scrubbing = false;
    widget.onChangeEnd?.call(_lastEmittedValue);
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final colors = GlassTheme.colorsOf(context);
    final highContrast = GlassTheme.highContrastOf(context);
    final rawActiveColor = widget.activeColor ?? colors.accent;
    final rawInactiveColor =
        widget.inactiveColor ??
        (isDark ? const Color(0x30FFFFFF) : const Color(0x1F000000));
    final activeColor = _enabled
        ? rawActiveColor
        : rawActiveColor.withValues(alpha: rawActiveColor.a * 0.45);
    final inactiveColor = _enabled
        ? rawInactiveColor
        : rawInactiveColor.withValues(alpha: rawInactiveColor.a * 0.45);
    final restingThumbColor = _enabled
        ? CupertinoColors.white
        : CupertinoColors.white.withValues(alpha: 0.45);

    final controlHeight = widget.thumbHeight > 32
        ? widget.thumbHeight + 6
        : 32.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 220.0;
        final usableWidth = (totalWidth - widget.thumbWidth).clamp(
          0.0,
          totalWidth,
        );
        final t = _normalized;

        Widget slider = Semantics(
          slider: true,
          enabled: _enabled,
          label: widget.semanticLabel,
          value: '${(t * 100).round()}%',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _enabled
                ? (d) {
                    _setLens(true);
                    _updateFromLocalX(
                      d.localPosition.dx,
                      totalWidth,
                      isRtl: isRtl,
                      allowOverscroll: false,
                      isStart: true,
                    );
                  }
                : null,
            onTapUp: _enabled
                ? (_) {
                    _setLens(false);
                    _releaseOverscroll();
                    _endScrub();
                  }
                : null,
            onTapCancel: _enabled
                ? () {
                    _setLens(false);
                    _releaseOverscroll();
                  }
                : null,
            onHorizontalDragStart: _enabled
                ? (d) {
                    _overscrollController.stop();
                    _setLens(true);
                    _updateFromLocalX(
                      d.localPosition.dx,
                      totalWidth,
                      isRtl: isRtl,
                      allowOverscroll: true,
                      isStart: true,
                    );
                  }
                : null,
            onHorizontalDragUpdate: _enabled
                ? (d) => _updateFromLocalX(
                    d.localPosition.dx,
                    totalWidth,
                    isRtl: isRtl,
                    allowOverscroll: true,
                  )
                : null,
            onHorizontalDragEnd: _enabled
                ? (_) {
                    _setLens(false);
                    _releaseOverscroll();
                    _endScrub();
                  }
                : null,
            onHorizontalDragCancel: _enabled
                ? () {
                    _setLens(false);
                    _releaseOverscroll();
                    _scrubbing = false;
                  }
                : null,
            child: SizedBox(
              width: totalWidth,
              height: controlHeight,
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _lensController,
                  _overscrollController,
                ]),
                builder: (context, _) {
                  final lensT = Curves.easeOutCubic.transform(
                    _lensController.value,
                  );
                  final overscroll = _overscrollController.value;
                  final visualOverscroll = isRtl ? -overscroll : overscroll;
                  final thumbScale = ui.lerpDouble(1.0, 1.14, lensT)!;
                  final visualT = isRtl ? 1.0 - t : t;
                  final thumbLeft = usableWidth * visualT;
                  final thumbCenterX = thumbLeft + widget.thumbWidth / 2;
                  final activeWidth = isRtl
                      ? (totalWidth - thumbCenterX).clamp(0.0, totalWidth)
                      : thumbCenterX.clamp(0.0, totalWidth);
                  final trackTop = (controlHeight - widget.trackHeight) / 2;
                  final thumbTop = (controlHeight - widget.thumbHeight) / 2;
                  final stretchAmount = (visualOverscroll.abs() / totalWidth)
                      .clamp(0.0, 0.06);

                  Widget content = Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        top: trackTop,
                        height: widget.trackHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: inactiveColor,
                            borderRadius: BorderRadius.circular(
                              widget.trackHeight / 2,
                            ),
                            border: highContrast
                                ? Border.all(
                                    color: isDark
                                        ? const Color(0x52FFFFFF)
                                        : const Color(0x40000000),
                                    width: 1.0,
                                  )
                                : null,
                          ),
                        ),
                      ),
                      Positioned(
                        left: isRtl ? null : 0,
                        right: isRtl ? 0 : null,
                        top: trackTop,
                        width: activeWidth,
                        height: widget.trackHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: activeColor,
                            borderRadius: BorderRadius.circular(
                              widget.trackHeight / 2,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: thumbLeft,
                        top: thumbTop,
                        width: widget.thumbWidth,
                        height: widget.thumbHeight,
                        child: GlassLensThumb(
                          lensProgress: lensT,
                          shape: LiquidRoundedSuperellipse(
                            borderRadius: widget.thumbHeight / 2,
                          ),
                          restingColor: restingThumbColor,
                          restingShadows: _enabled
                              ? const [
                                  BoxShadow(
                                    color: Color(0x38000000),
                                    blurRadius: 7,
                                    offset: Offset(0, 2),
                                  ),
                                ]
                              : const [
                                  BoxShadow(
                                    color: Color(0x1A000000),
                                    blurRadius: 7,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                          scaleX: thumbScale,
                          scaleY: thumbScale,
                        ),
                      ),
                    ],
                  );

                  if (visualOverscroll != 0.0) {
                    content = Transform.translate(
                      offset: Offset(visualOverscroll * 0.5, 0.0),
                      child: Transform.scale(
                        alignment: visualOverscroll > 0.0
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        scaleX: 1.0 + stretchAmount,
                        scaleY: 1.0 - stretchAmount * 0.35,
                        child: content,
                      ),
                    );
                  }
                  return content;
                },
              ),
            ),
          ),
        );

        return slider;
      },
    );
  }
}
