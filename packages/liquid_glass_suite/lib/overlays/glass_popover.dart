import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../motion/liquid_morph_physics.dart';
import '../theme/glass_theme.dart';
import 'glass_anchored_overlay.dart';
import 'glass_morph_overlay.dart';

/// Programmatic controller for opening, closing, or toggling a [GlassPopover].
class GlassPopoverController extends ChangeNotifier {
  _GlassPopoverState? _state;

  /// Whether the popover is currently open.
  bool get isOpen => _state?._isOpen ?? false;

  /// Opens the popover.
  void open() => _state?._open();

  /// Closes the popover.
  void close() => _state?._close();

  /// Toggles the popover.
  void toggle() => _state?._toggle();

  void _attach(_GlassPopoverState state) {
    _state = state;
  }

  void _detach(_GlassPopoverState state) {
    if (_state == state) _state = null;
  }
}

/// Anchored iOS 27.2 Liquid Glass popover that morphs out of its originating
/// button using the dual-blob SDF metaball engine on `liquid_glass_renderer`.
///
/// Automatically wraps [contentBuilder]'s subtree in
/// `InheritedGlassSurfaceStyle(surfaceStyle: GlassSurfaceStyle.solid)`.
class GlassPopover extends StatefulWidget {
  const GlassPopover({
    super.key,
    this.trigger,
    this.triggerBuilder,
    required this.contentBuilder,
    this.popoverWidth = 280,
    this.popoverHeight,
    this.popoverBorderRadius = 30,
    this.alignment = GlassMenuAlignment.none,
    this.autoAdjustToScreen = true,
    this.screenPadding = const EdgeInsets.all(12),
    this.onClose,
    this.onOpen,
    this.barrierDismissible = true,
    this.semanticLabel,
    this.controller,
    this.inPlaceMorph = true,
    this.morphSourceKey,
    this.onOverlayActiveChanged,
    this.morphPlaceholderBuilder,
    this.morphSpeed = MorphSpeed.normal,
    this.useRootOverlay = true,
  }) : assert(
         trigger != null || triggerBuilder != null,
         'Either trigger or triggerBuilder must be provided.',
       );

  /// Static trigger widget wrapped with a tap gesture.
  final Widget? trigger;

  /// Builder supplying a `toggle` callback to a custom trigger button.
  final Widget Function(BuildContext context, VoidCallback toggle)?
  triggerBuilder;

  /// Builder for popover content receiving a `close` callback.
  final Widget Function(BuildContext context, VoidCallback close)
  contentBuilder;

  /// Target popover width in logical pixels.
  final double popoverWidth;

  /// Optional fixed popover height. When omitted, hugs its intrinsic content
  /// height up to the safe viewport height and scrolls if content is taller.
  final double? popoverHeight;

  /// Continuous superellipse corner radius.
  final double popoverBorderRadius;

  /// Preferred alignment relative to the trigger.
  final GlassMenuAlignment alignment;

  /// Flips and clamps the popover to remain inside the viewport.
  final bool autoAdjustToScreen;

  /// Safe margin around the screen edges.
  final EdgeInsets screenPadding;

  /// Called when the popover closes.
  final VoidCallback? onClose;

  /// Called when the popover opens.
  final VoidCallback? onOpen;

  /// Whether tapping outside dismisses the popover.
  final bool barrierDismissible;

  /// Optional accessibility label for the popover platter.
  final String? semanticLabel;

  /// Optional programmatic controller.
  final GlassPopoverController? controller;

  /// When `true`, expands the popover directly over the originating button's
  /// corner instead of detaching by a gap.
  final bool inPlaceMorph;

  /// Optional key for an enclosing container (such as a grouped pill) used as
  /// the morph origin instead of the trigger button itself.
  final GlobalKey? morphSourceKey;

  /// Called when the popover overlay becomes active (`true` on insert) and
  /// inactive (`false` on removal).
  final ValueChanged<bool>? onOverlayActiveChanged;

  /// Optional builder for the start-of-morph placeholder widget cross-dissolved
  /// inside the morphing surface when [inPlaceMorph] is `true`.
  final WidgetBuilder? morphPlaceholderBuilder;

  /// Spring frequency profile for open/close morphs.
  final MorphSpeed morphSpeed;

  /// Mounts the overlay on the root [Overlay].
  final bool useRootOverlay;

  @override
  State<GlassPopover> createState() => _GlassPopoverState();
}

class _GlassPopoverState extends State<GlassPopover>
    with SingleTickerProviderStateMixin {
  final GlobalKey _triggerKey = GlobalKey();
  final GlassAnchoredOverlaySession _overlay = GlassAnchoredOverlaySession();
  late final GlassMorphController _morph = GlassMorphController(
    vsync: this,
    speed: widget.morphSpeed,
  );

  bool _isOpen = false;
  bool _awaitingOverlayUnmount = false;
  Rect _triggerRect = Rect.zero;
  Rect _targetRect = Rect.zero;
  Size _viewportSize = Size.zero;
  EdgeInsets _safePadding = EdgeInsets.zero;
  double _maxContentHeight = 420.0;
  double? _lastMeasuredHeight;
  bool _measureUpdateScheduled = false;
  Widget? _capturedTriggerIcon;
  Widget? _capturedTriggerPlaceholder;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);
    _morph.addListener(_onMorphTick);
  }

  @override
  void didUpdateWidget(GlassPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
    }
    _morph.speed = widget.morphSpeed;
    if (_overlay.isAttached && _isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isOpen) {
          _overlay.markNeedsBuild();
        }
      });
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    _overlay.dispose();
    _morph.removeListener(_onMorphTick);
    _morph.dispose();
    super.dispose();
  }

  GlassMorphPillScope? _pillScope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pillScope = GlassMorphPillScope.maybeOf(context);
    if (!TickerMode.valuesOf(context).enabled && _overlay.isAttached) {
      _detachOverlayForDisabledTickers();
    }
  }

  @override
  void deactivate() {
    if (_overlay.isAttached &&
        !TickerMode.getValuesNotifier(context).value.enabled) {
      _detachOverlayForDisabledTickers();
    }
    super.deactivate();
  }

  void _notifyOverlayActive(bool active) {
    widget.onOverlayActiveChanged?.call(active);
    _pillScope?.onOverlayActiveChanged(active);
  }

  void _notifyOverlayActiveSafely(bool active) {
    final onChanged = widget.onOverlayActiveChanged;
    final pillScope = _pillScope;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onChanged?.call(active);
        pillScope?.onOverlayActiveChanged(active);
      });
      return;
    }
    onChanged?.call(active);
    pillScope?.onOverlayActiveChanged(active);
  }

  void _detachOverlayForDisabledTickers() {
    final wasOpen = _isOpen;
    final wasAttached = _overlay.isAttached;
    final inBuildPhase =
        SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks;
    _isOpen = false;
    _lastMeasuredHeight = null;
    _overlay.remove(
      onActiveChanged: _notifyOverlayActiveSafely,
      restoreFocus: false,
    );
    if (inBuildPhase && wasAttached) {
      _awaitingOverlayUnmount = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isOpen && !_overlay.isAttached) {
          final needsRebuild = _awaitingOverlayUnmount;
          _awaitingOverlayUnmount = false;
          if (mounted) {
            _morph.reset();
            if (needsRebuild) setState(() {});
          }
        }
      });
    } else if (inBuildPhase) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isOpen && !_overlay.isAttached) {
          _morph.reset();
        }
      });
    } else {
      _awaitingOverlayUnmount = false;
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

  void _onMorphTick() {
    if (_morph.isClosing && !_morph.isShowing && _overlay.isAttached) {
      _lastMeasuredHeight = null;
      _overlay.remove(onActiveChanged: _notifyOverlayActive);
      if (mounted) setState(() {});
    }
    if (mounted && _overlay.isAttached) {
      setState(() {});
    }
  }

  void _toggle() {
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  void _open() {
    final pillScope = _pillScope;
    final anchor = GlassAnchoredOverlaySession.measureAnchor(
      context: context,
      triggerKey: _triggerKey,
      morphSourceKey: widget.morphSourceKey ?? pillScope?.sourceKey,
      useRootOverlay: widget.useRootOverlay,
    );
    if (anchor == null) return;

    _triggerRect = anchor.triggerRect;
    final safePadding =
        MediaQuery.paddingOf(context) +
        (widget.inPlaceMorph
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6)
            : widget.screenPadding);
    final viewportSize = anchor.viewportSize;
    final maxH = math.max(96.0, viewportSize.height - safePadding.vertical);
    final desiredH = widget.popoverHeight ?? math.min(420.0, maxH * 0.72);

    _safePadding = safePadding;
    _viewportSize = viewportSize;
    _maxContentHeight = maxH;
    _lastMeasuredHeight = null;

    _targetRect = resolveMorphTargetRect(
      triggerRect: _triggerRect,
      viewportSize: viewportSize,
      width: widget.popoverWidth,
      height: math.min(desiredH, maxH),
      screenPadding: safePadding,
      alignment: widget.alignment,
      autoAdjustToScreen: widget.autoAdjustToScreen,
      gap: 8.0,
      inPlace: widget.inPlaceMorph,
    );

    _morph.setDisableAnimations(GlassTheme.reduceMotionOf(context));
    _isOpen = true;
    _awaitingOverlayUnmount = false;

    _overlay.insert(
      overlay: anchor.overlay,
      builder: _buildOverlay,
      onActiveChanged: _notifyOverlayActive,
    );

    _morph.open();
    widget.onOpen?.call();
    if (mounted) setState(() {});
  }

  void _close() {
    if (!_isOpen && !_overlay.isAttached) return;
    _isOpen = false;
    _morph.setDisableAnimations(GlassTheme.reduceMotionOf(context));
    _morph.close();
    if (!_morph.isShowing) {
      _lastMeasuredHeight = null;
      _overlay.remove(onActiveChanged: _notifyOverlayActive);
    }
    widget.onClose?.call();
    if (mounted) setState(() {});
  }

  void _onContentMeasured(double rawHeight) {
    if (widget.popoverHeight != null ||
        !mounted ||
        !_isOpen ||
        !_overlay.isAttached) {
      return;
    }
    final clampedH = math.min(math.max(40.0, rawHeight), _maxContentHeight);
    if (_lastMeasuredHeight != null &&
        (clampedH - _lastMeasuredHeight!).abs() <= 0.5) {
      return;
    }
    _lastMeasuredHeight = clampedH;
    if (_measureUpdateScheduled) return;
    _measureUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureUpdateScheduled = false;
      if (!mounted ||
          !_isOpen ||
          !_overlay.isAttached ||
          widget.popoverHeight != null) {
        return;
      }
      final desired = _lastMeasuredHeight;
      if (desired == null) return;
      final nextRect = resolveMorphTargetRect(
        triggerRect: _triggerRect,
        viewportSize: _viewportSize,
        width: widget.popoverWidth,
        height: desired,
        screenPadding: _safePadding,
        alignment: widget.alignment,
        autoAdjustToScreen: widget.autoAdjustToScreen,
        gap: 8.0,
        inPlace: widget.inPlaceMorph,
      );
      if ((nextRect.height - _targetRect.height).abs() <= 0.5 &&
          (nextRect.top - _targetRect.top).abs() <= 0.5 &&
          (nextRect.left - _targetRect.left).abs() <= 0.5) {
        return;
      }
      _targetRect = nextRect;
      _overlay.markNeedsBuild();
      setState(() {});
    });
  }

  Widget _buildOverlay(BuildContext overlayContext) {
    final contentChild = Builder(
      builder: (innerCtx) => widget.contentBuilder(innerCtx, _close),
    );
    final content = SingleChildScrollView(
      child: widget.popoverHeight == null
          ? _MeasurePopoverSize(
              onMeasured: (size) => _onContentMeasured(size.height),
              child: contentChild,
            )
          : contentChild,
    );

    final placeholderBuilder =
        widget.morphPlaceholderBuilder ?? _pillScope?.placeholderBuilder;

    return GlassTheme.capture(context).wrap(
      GlassMorphOverlayFrame(
        morphController: _morph,
        triggerRect: _triggerRect,
        targetRect: _targetRect,
        targetBorderRadius: widget.popoverBorderRadius,
        onDismiss: widget.barrierDismissible ? _close : () {},
        showDismissBarrier: widget.barrierDismissible,
        inPlace: widget.inPlaceMorph,
        triggerIcon: _capturedTriggerIcon,
        triggerPlaceholder:
            placeholderBuilder?.call(overlayContext) ??
            _capturedTriggerPlaceholder,
        semanticLabel: widget.semanticLabel,
        fitContentHeight: widget.popoverHeight == null,
        contentMaxHeight: widget.popoverHeight == null
            ? _maxContentHeight
            : null,
        child: content,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget rawTrigger = widget.triggerBuilder != null
        ? widget.triggerBuilder!(context, _toggle)
        : Semantics(
            button: true,
            label: widget.semanticLabel,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              child: widget.trigger,
            ),
          );
    _capturedTriggerIcon = GlassAnchoredTriggerShell.extractTriggerIcon(
      rawTrigger,
    );
    _capturedTriggerPlaceholder =
        GlassAnchoredTriggerShell.extractTriggerPlaceholder(rawTrigger);
    final hasExternalMorphSource =
        (widget.morphSourceKey ?? _pillScope?.sourceKey) != null;

    return GlassAnchoredTriggerShell(
      triggerKey: _triggerKey,
      trigger: rawTrigger,
      isOverlayAttached: _overlay.isAttached || _awaitingOverlayUnmount,
      inPlaceMorph: widget.inPlaceMorph,
      hasExternalMorphSource: hasExternalMorphSource,
      morphFromZero: false,
      triggerRect: _triggerRect,
      targetRect: _targetRect,
      morphController: _morph,
    );
  }
}

class _MeasurePopoverSize extends SingleChildRenderObjectWidget {
  const _MeasurePopoverSize({required this.onMeasured, required super.child});

  final ValueChanged<Size> onMeasured;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasurePopoverSize(onMeasured);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMeasurePopoverSize renderObject,
  ) {
    renderObject.onMeasured = onMeasured;
  }
}

class _RenderMeasurePopoverSize extends RenderProxyBox {
  _RenderMeasurePopoverSize(this.onMeasured);

  ValueChanged<Size> onMeasured;
  Size? _lastSize;

  @override
  void performLayout() {
    super.performLayout();
    final nextSize = hasSize ? size : Size.zero;
    if (_lastSize == null ||
        (nextSize.height - _lastSize!.height).abs() > 0.5 ||
        (nextSize.width - _lastSize!.width).abs() > 0.5) {
      _lastSize = nextSize;
      onMeasured(nextSize);
    }
  }
}
