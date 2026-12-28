import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/physics.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../feedback/glass_feedback.dart';
import '../surfaces/glass_lens_thumb.dart';
import '../theme/glass_theme.dart';

/// iOS 27 Liquid Glass toggle switch whose elongated pill thumb morphs into a
/// clear refractive magnifying lens while pressed or dragged.
class GlassSwitch extends StatefulWidget {
  const GlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.width = 63,
    this.height = 28,
    this.activeColor,
    this.inactiveColor,
    this.thumbColor = CupertinoColors.white,
    this.semanticLabel,
    this.enableHaptics = true,
  });

  /// Current on/off state.
  final bool value;

  /// Called when toggled. `null` disables the switch.
  final ValueChanged<bool>? onChanged;

  /// Track width in logical pixels.
  final double width;

  /// Track height in logical pixels.
  final double height;

  /// Active track fill color; defaults to iOS system green (`#34C759` in Light
  /// mode, `#30D158` in Dark mode).
  final Color? activeColor;

  /// Inactive track fill color.
  final Color? inactiveColor;

  /// Resting pill thumb color.
  final Color thumbColor;

  /// Accessibility label for screen readers.
  final String? semanticLabel;

  /// Emits semantic toggle feedback via [GlassTheme.feedbackOf].
  final bool enableHaptics;

  @override
  State<GlassSwitch> createState() => _GlassSwitchState();
}

class _GlassSwitchState extends State<GlassSwitch>
    with TickerProviderStateMixin {
  static const SpringDescription _toggleSpring = SpringDescription(
    mass: 1.0,
    stiffness: 420.0,
    damping: 30.0,
  );
  static const Color _defaultActiveGreenLight = Color(0xFF34C759);
  static const Color _defaultActiveGreenDark = Color(0xFF30D158);

  late final AnimationController _posController;
  late final AnimationController _lensController;
  bool _isDragging = false;
  bool _dragStartValue = false;
  final Set<int> _trackedPointers = <int>{};
  bool _dragCancelled = false;

  bool get _enabled => widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _posController = AnimationController.unbounded(
      vsync: this,
      value: widget.value ? 1.0 : 0.0,
    );
    _lensController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 220),
    );
  }

  @override
  void didUpdateWidget(GlassSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging && oldWidget.value != widget.value) {
      _animateTo(widget.value ? 1.0 : 0.0);
    }
  }

  @override
  void dispose() {
    _posController.dispose();
    _lensController.dispose();
    super.dispose();
  }

  void _animateTo(double target, {double velocity = 0.0}) {
    if (GlassTheme.reduceMotionOf(context)) {
      _posController.value = target;
      return;
    }
    _posController.animateWith(
      SpringSimulation(_toggleSpring, _posController.value, target, velocity),
    );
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

  void _toggle() {
    _dragCancelled = false;
    if (!_enabled) return;
    if (widget.enableHaptics) {
      GlassTheme.feedbackOf(context).trigger(GlassFeedbackKind.toggle);
    }
    widget.onChanged!(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final highContrast = GlassTheme.highContrastOf(context);
    final rawActiveColor =
        widget.activeColor ??
        (isDark ? _defaultActiveGreenDark : _defaultActiveGreenLight);
    final rawInactiveColor =
        widget.inactiveColor ??
        (isDark ? const Color(0x38787880) : const Color(0x2E787880));
    final activeColor = _enabled
        ? rawActiveColor
        : rawActiveColor.withValues(alpha: rawActiveColor.a * 0.5);
    final inactiveColor = _enabled
        ? rawInactiveColor
        : rawInactiveColor.withValues(alpha: rawInactiveColor.a * 0.5);
    final thumbColor = _enabled
        ? widget.thumbColor
        : widget.thumbColor.withValues(alpha: widget.thumbColor.a * 0.5);

    final inset = (widget.height * 0.072).clamp(1.5, 2.5);
    final thumbHeight = (widget.height - inset * 2).clamp(10.0, widget.height);
    final thumbWidth = (thumbHeight * 1.54).clamp(
      thumbHeight,
      widget.width * 0.62,
    );
    final travel = (widget.width - inset * 2 - thumbWidth).clamp(
      0.0,
      widget.width,
    );

    Widget control = Semantics(
      toggled: widget.value,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: Listener(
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
          onTap: _enabled ? _toggle : null,
          onTapDown: _enabled ? (_) => _setLens(true) : null,
          onTapUp: _enabled ? (_) => _setLens(false) : null,
          onTapCancel: _enabled ? () => _setLens(false) : null,
          onHorizontalDragStart: _enabled
              ? (_) {
                  _dragCancelled = false;
                  _isDragging = true;
                  _dragStartValue = widget.value;
                  _posController.stop();
                  _setLens(true);
                }
              : null,
          onHorizontalDragUpdate: _enabled
              ? (details) {
                  if (travel <= 0) return;
                  final logicalDelta = isRtl
                      ? -details.delta.dx
                      : details.delta.dx;
                  final next = (_posController.value + logicalDelta / travel)
                      .clamp(0.0, 1.0);
                  _posController.value = next;
                }
              : null,
          onHorizontalDragEnd: _enabled
              ? (details) {
                  _isDragging = false;
                  _setLens(false);
                  if (_dragCancelled) {
                    _dragCancelled = false;
                    _animateTo(widget.value ? 1.0 : 0.0);
                    return;
                  }
                  final logicalVx = isRtl
                      ? -details.velocity.pixelsPerSecond.dx
                      : details.velocity.pixelsPerSecond.dx;
                  final nextVal = logicalVx.abs() > 140
                      ? logicalVx > 0
                      : _posController.value >= 0.5;
                  _animateTo(
                    nextVal ? 1.0 : 0.0,
                    velocity: (logicalVx / 240).clamp(-5.0, 5.0),
                  );
                  if (nextVal != _dragStartValue) {
                    if (widget.enableHaptics) {
                      GlassTheme.feedbackOf(context)
                          .trigger(GlassFeedbackKind.toggle);
                    }
                    widget.onChanged!(nextVal);
                  }
                }
              : null,
          onHorizontalDragCancel: _enabled
              ? () {
                  _dragCancelled = false;
                  _isDragging = false;
                  _setLens(false);
                  _animateTo(widget.value ? 1.0 : 0.0);
                }
              : null,
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: AnimatedBuilder(
              animation: Listenable.merge([_posController, _lensController]),
              builder: (context, _) {
                final t = _posController.value.clamp(0.0, 1.0);
                final lensT = Curves.easeOutCubic.transform(
                  _lensController.value,
                );
                final trackColor = Color.lerp(inactiveColor, activeColor, t)!;
                final visualT = isRtl ? 1.0 - t : t;
                final thumbLeft = inset + travel * visualT;
                final thumbRadius = thumbHeight / 2;

                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: trackColor,
                          borderRadius: BorderRadius.circular(
                            widget.height / 2,
                          ),
                          border: highContrast
                              ? Border.all(
                                  color: isDark
                                      ? const Color(0x66FFFFFF)
                                      : const Color(0x52000000),
                                  width: 1.0,
                                )
                              : null,
                        ),
                      ),
                    ),
                    Positioned(
                      left: thumbLeft,
                      top: inset,
                      width: thumbWidth,
                      height: thumbHeight,
                      child: GlassLensThumb(
                        lensProgress: lensT,
                        shape: LiquidRoundedSuperellipse(
                          borderRadius: thumbRadius,
                        ),
                        restingColor: thumbColor,
                        restingShadows: _enabled
                            ? const [
                                BoxShadow(
                                  color: Color(0x1F000000),
                                  blurRadius: 3.5,
                                  offset: Offset(0, 1),
                                ),
                              ]
                            : const [
                                BoxShadow(
                                  color: Color(0x10000000),
                                  blurRadius: 3.5,
                                  offset: Offset(0, 1),
                                ),
                              ],
                        scaleX: ui.lerpDouble(1.0, 1.12, lensT)!,
                        scaleY: ui.lerpDouble(1.0, 1.14, lensT)!,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    return control;
  }
}
