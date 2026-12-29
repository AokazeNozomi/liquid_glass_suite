import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../feedback/glass_feedback.dart';
import '../motion/liquid_morph_physics.dart';
import '../theme/glass_layer.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';
import 'glass_anchored_overlay.dart';
import 'glass_menu_items.dart';
import 'glass_morph_overlay.dart';

/// Descriptor for one action inside a [GlassContextMenu].
class GlassContextMenuAction {
  const GlassContextMenuAction({
    required this.child,
    this.icon,
    this.isDestructive = false,
    required this.onPressed,
  });

  /// Action label widget.
  final Widget child;

  /// Optional leading icon widget.
  final Widget? icon;

  /// Renders the action in destructive system red.
  final bool isDestructive;

  /// Callback executed after the context menu dismisses.
  final VoidCallback onPressed;
}

/// Long-press (and desktop secondary-click) context menu that lifts the item
/// preview over a soft blurred scrim and morphs a Liquid Glass action card
/// beside it.
class GlassContextMenu extends StatefulWidget {
  const GlassContextMenu({
    super.key,
    required this.child,
    required this.actions,
    this.previewBuilder,
    this.menuWidth = 250,
    this.onOpen,
    this.onClose,
  });

  /// Target widget lifted on long-press or secondary tap.
  final Widget child;

  /// Optional builder for the lifted preview mounted in the root overlay.
  /// When omitted, [child] is temporarily unmounted from the inline slot while
  /// lifted so stateful or `GlobalKey` children are never mounted twice.
  final WidgetBuilder? previewBuilder;

  /// Actions shown in the floating glass card.
  final List<GlassContextMenuAction> actions;

  /// Width of the floating action card.
  final double menuWidth;

  /// Called when the context menu opens.
  final VoidCallback? onOpen;

  /// Called when the context menu closes.
  final VoidCallback? onClose;

  @override
  State<GlassContextMenu> createState() => _GlassContextMenuState();
}

class _GlassContextMenuState extends State<GlassContextMenu>
    with TickerProviderStateMixin {
  final GlobalKey _anchorKey = GlobalKey();
  final GlassAnchoredOverlaySession _overlay = GlassAnchoredOverlaySession();
  late final GlassMorphController _morph = GlassMorphController(vsync: this);
  late final AnimationController _holdController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    reverseDuration: const Duration(milliseconds: 180),
  );

  bool _isOpen = false;
  bool _lifted = false;
  bool _awaitingOverlayUnmount = false;
  Rect _anchorRect = Rect.zero;
  Rect _menuRect = Rect.zero;
  TextStyle? _anchorTextStyle;

  @override
  void initState() {
    super.initState();
    _morph.addListener(_onMorphTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled &&
        (_overlay.isAttached || (_lifted && !_awaitingOverlayUnmount))) {
      _detachOverlayForDisabledTickers();
    }
  }

  @override
  void deactivate() {
    if ((_overlay.isAttached || (_lifted && !_awaitingOverlayUnmount)) &&
        !TickerMode.getValuesNotifier(context).value.enabled) {
      _detachOverlayForDisabledTickers();
    }
    super.deactivate();
  }

  void _detachOverlayForDisabledTickers() {
    final wasOpen = _isOpen;
    final wasAttached = _overlay.isAttached;
    final inBuildPhase =
        SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks;
    _isOpen = false;
    _overlay.remove(restoreFocus: false);
    if (inBuildPhase && wasAttached && widget.previewBuilder == null) {
      _awaitingOverlayUnmount = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _awaitingOverlayUnmount = false;
        if (mounted && !_isOpen && !_overlay.isAttached && _lifted) {
          setState(() => _lifted = false);
        }
      });
    } else {
      _awaitingOverlayUnmount = false;
      _lifted = false;
    }
    if (inBuildPhase) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isOpen && !_overlay.isAttached) {
          _morph.reset();
        }
      });
    } else {
      _morph.reset();
    }
    if (wasOpen) {
      final onClose = widget.onClose;
      if (inBuildPhase) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) onClose?.call();
        });
      } else {
        onClose?.call();
      }
    }
  }

  @override
  void dispose() {
    _overlay.dispose();
    _morph.removeListener(_onMorphTick);
    _morph.dispose();
    _holdController.dispose();
    super.dispose();
  }

  void _startHoldLift() {
    if (widget.actions.isEmpty ||
        _isOpen ||
        GlassTheme.reduceMotionOf(context)) {
      return;
    }
    _holdController.forward();
  }

  void _cancelHoldLift() {
    if (_isOpen || _holdController.value == 0.0) return;
    _holdController.reverse();
  }

  void _onMorphTick() {
    if (_morph.isClosing && !_morph.isShowing && _overlay.isAttached) {
      _overlay.remove();
      if (mounted) {
        setState(() => _lifted = false);
      }
    }
  }

  void _open({Offset? pointerGlobal}) {
    if (widget.actions.isEmpty || _isOpen) return;
    final anchor = GlassAnchoredOverlaySession.measureAnchor(
      context: context,
      triggerKey: _anchorKey,
      useRootOverlay: true,
    );
    if (anchor == null) return;

    _anchorRect = anchor.triggerRect;
    _anchorTextStyle = DefaultTextStyle.of(context).style
        .copyWith(decoration: TextDecoration.none);
    _holdController.value = 0.0;
    final screenPadding =
        MediaQuery.paddingOf(context) + const EdgeInsets.all(14);
    final estHeight = widget.actions.length * 44.0 + 20.0;
    final anchorForMenu = pointerGlobal != null
        ? Rect.fromCenter(center: pointerGlobal, width: 8, height: 8)
        : _anchorRect;

    _menuRect = resolveMorphTargetRect(
      triggerRect: anchorForMenu,
      viewportSize: anchor.viewportSize,
      width: widget.menuWidth,
      height: estHeight,
      screenPadding: screenPadding,
      alignment: GlassMenuAlignment.bottomCenter,
      autoAdjustToScreen: true,
      gap: 10.0,
    );

    GlassTheme.feedbackOf(context).trigger(GlassFeedbackKind.impactMedium);
    _morph.setDisableAnimations(GlassTheme.reduceMotionOf(context));
    _isOpen = true;
    _lifted = true;
    _awaitingOverlayUnmount = false;
    widget.onOpen?.call();

    if (widget.previewBuilder != null) {
      _overlay.insert(overlay: anchor.overlay, builder: _buildOverlay);
      _morph.open();
      if (mounted) setState(() {});
      return;
    }

    // Unmount inline widget.child first so GlobalKey/stateful children are
    // never mounted simultaneously in the inline tree and root overlay.
    if (mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isOpen || !_lifted || _overlay.isAttached) return;
      _overlay.insert(overlay: anchor.overlay, builder: _buildOverlay);
      _morph.open();
    });
  }

  void _close([VoidCallback? after]) {
    if (!_isOpen &&
        !_overlay.isAttached &&
        (!_lifted || _awaitingOverlayUnmount)) {
      return;
    }
    _isOpen = false;
    _morph.setDisableAnimations(GlassTheme.reduceMotionOf(context));
    _morph.close();
    if (!_morph.isShowing || !_overlay.isAttached) {
      _overlay.remove();
      _lifted = false;
    }
    widget.onClose?.call();
    after?.call();
    if (mounted) setState(() {});
  }

  Widget _buildOverlay(BuildContext overlayContext) {
    final brightness = GlassTheme.brightnessOf(context);
    final isDark = brightness == Brightness.dark;
    final theme = GlassTheme.of(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final highContrast = GlassTheme.highContrastOf(context);
    final baseTextStyle = GlassTheme.defaultTextStyleOf(context);
    final spec = GlassPresets.resolve(
      brightness: brightness,
      profile: theme.profile,
      role: GlassSurfaceRole.popover,
      tintAmount: theme.tintAmount,
      highContrast: highContrast,
    );
    final colors = GlassTheme.colorsOf(context);

    final finalDx = _menuRect.center.dx - _anchorRect.center.dx;
    final finalDy = _menuRect.center.dy - _anchorRect.center.dy;
    final scaleDelta = LiquidMorphPhysics.computeScaleDelta(
      sourceSize: _anchorRect.size,
      targetSize: _menuRect.size,
    );

    const cardShape = LiquidRoundedSuperellipse(borderRadius: 28);

    final capturedTheme = GlassTheme.capture(context);
    final previewTextStyle = _anchorTextStyle ?? baseTextStyle;

    return capturedTheme.wrap(
      CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _close},
        child: AnimatedBuilder(
          animation: _morph,
          builder: (context, _) {
            final t = _morph.value.clamp(0.0, 1.0);
            final state = _morph.computeState(
              finalDx: finalDx,
              finalDy: finalDy,
              scaleDelta: scaleDelta,
            );
            final scrimSigma = 10.0 * t;
            final scrimColor = const Color(0xFF000000)
                .withValues(alpha: (isDark ? 0.46 : 0.18) * t);
            final previewScale = ui.lerpDouble(1.0, 1.03, t)!;

            final cardLeft = ui.lerpDouble(
              _anchorRect.center.dx - _menuRect.width / 2,
              _menuRect.left,
              state.pathT.clamp(0.0, 1.1),
            )!;
            final cardTop = ui.lerpDouble(
              _anchorRect.center.dy - _menuRect.height / 2,
              _menuRect.top,
              state.pathT.clamp(0.0, 1.1),
            )!;
            final cardScale = ui.lerpDouble(
              0.76,
              1.0,
              state.sizeT.clamp(0.0, 1.04),
            )!;

            final cardInner = InheritedGlassSurfaceStyle(
              surfaceStyle: GlassSurfaceStyle.solid,
              child: DefaultTextStyle(
                style: baseTextStyle,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final action in widget.actions)
                        GlassActionRow(
                          leading: action.icon != null
                              ? Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 10,
                                  ),
                                  child: IconTheme.merge(
                                    data: IconThemeData(
                                      size: 17,
                                      color: action.isDestructive
                                          ? colors.destructive
                                          : colors.labelPrimary,
                                    ),
                                    child: action.icon!,
                                  ),
                                )
                              : null,
                          isDestructive: action.isDestructive,
                          minHeight: 44,
                          borderRadius: 18,
                          onTap: () => _close(action.onPressed),
                          child: action.child,
                        ),
                    ],
                  ),
                ),
              ),
            );

            final Widget actionCard = reduceTransparency
                ? Opacity(
                    opacity: state.platterOpacity.clamp(0.0, 1.0),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: cardShape.copyWith(
                          side: BorderSide(
                            color: spec.borderColor,
                            width: spec.borderWidth,
                          ),
                        ),
                        color: spec.opaqueFillColor,
                        shadows: spec.shadows,
                      ),
                      child: ClipPath(
                        clipper: const ShapeBorderClipper(shape: cardShape),
                        child: cardInner,
                      ),
                    ),
                  )
                : GlassLayer(
                    role: GlassSurfaceRole.popover,
                    child: LiquidGlassVisibility(
                      visibility: state.platterOpacity.clamp(0.0, 1.0),
                      child: LiquidGlass(
                        shape: cardShape,
                        appearance: spec.appearance,
                        shadows: spec.shadows,
                        child: cardInner,
                      ),
                    ),
                  );

            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: _morph.isClosing,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _close,
                      child: reduceTransparency
                          ? ColoredBox(color: scrimColor)
                          : BackdropFilter(
                              filter: ui.ImageFilter.blur(
                                sigmaX: math.max(0.001, scrimSigma),
                                sigmaY: math.max(0.001, scrimSigma),
                              ),
                              child: ColoredBox(color: scrimColor),
                            ),
                    ),
                  ),
                ),
                Positioned(
                  left: _anchorRect.left,
                  top: _anchorRect.top,
                  width: _anchorRect.width,
                  height: _anchorRect.height,
                  child: IgnorePointer(
                    child: Transform.scale(
                      scale: previewScale,
                      child: DefaultTextStyle(
                        style: previewTextStyle,
                        child: widget.previewBuilder != null
                            ? Builder(builder: widget.previewBuilder!)
                            : widget.child,
                      ),
                    ),
                  ),
                ),
                if (state.isPlatterActive)
                  Positioned(
                    left: cardLeft,
                    top: cardTop,
                    width: _menuRect.width,
                    child: IgnorePointer(
                      ignoring: _morph.isClosing,
                      child: Transform.scale(
                        scale: cardScale,
                        alignment: Alignment.topLeft,
                        child: actionCard,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inlineChild = _lifted
        ? (widget.previewBuilder != null
              ? Visibility(
                  visible: false,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: widget.child,
                )
              : SizedBox.fromSize(size: _anchorRect.size))
        : widget.child;

    return GestureDetector(
      key: _anchorKey,
      behavior: HitTestBehavior.opaque,
      onLongPressDown: (_) => _startHoldLift(),
      onLongPressCancel: _cancelHoldLift,
      onLongPressUp: _cancelHoldLift,
      onLongPress: _open,
      onSecondaryTapUp: (d) => _open(pointerGlobal: d.globalPosition),
      child: AnimatedBuilder(
        animation: _holdController,
        child: inlineChild,
        builder: (context, child) {
          final liftScale = ui.lerpDouble(
            1.0,
            1.035,
            Curves.easeOutCubic.transform(_holdController.value),
          )!;
          return Transform.scale(scale: liftScale, child: child);
        },
      ),
    );
  }
}
