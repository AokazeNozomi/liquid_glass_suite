import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';

import '../controls/glass_button.dart';
import '../feedback/glass_feedback.dart';
import '../motion/liquid_morph_physics.dart';
import '../theme/glass_theme.dart';
import 'glass_anchored_overlay.dart';
import 'glass_menu_items.dart';
import 'glass_morph_overlay.dart';

export 'glass_menu_items.dart'
    show GlassMenuDivider, GlassMenuItem, GlassMenuSectionHeader;
export 'glass_morph_overlay.dart' show GlassMenuAlignment;

/// Programmatic controller for opening, closing, or toggling a [GlassMenu].
class GlassMenuController extends ChangeNotifier {
  _GlassMenuState? _state;

  /// Whether the menu is currently open or opening.
  bool get isOpen => _state?._isOpen ?? false;

  /// Opens the menu if attached and closed.
  void open() => _state?._open();

  /// Closes the menu if attached and open.
  void close() => _state?._close();

  /// Toggles the menu open/closed state.
  void toggle() => _state?._toggle();

  void _attach(_GlassMenuState state) => _state = state;

  void _detach(_GlassMenuState state) {
    if (_state == state) _state = null;
  }
}

/// Anchored iOS 27.2 Liquid Glass menu that morphs out of its originating
/// trigger via a dual-blob SDF metaball animation on `liquid_glass_renderer`.
class GlassMenu extends StatefulWidget {
  const GlassMenu({
    super.key,
    this.trigger,
    this.triggerBuilder,
    required this.items,
    this.menuAlignment = GlassMenuAlignment.none,
    this.autoAdjustToScreen = true,
    this.menuWidth = 220,
    this.menuHeight,
    this.menuBorderRadius = 30,
    this.menuPadding = const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    this.onClose,
    this.controller,
    this.showDismissBarrier = true,
    this.morphFromZero = false,
    this.inPlaceMorph = true,
    this.morphSourceKey,
    this.onOverlayActiveChanged,
    this.morphPlaceholderBuilder,
    this.morphSpeed = MorphSpeed.normal,
    this.useRootOverlay = true,
    this.semanticLabel,
    this.menuSemanticLabel,
  }) : assert(
         trigger != null || triggerBuilder != null,
         'Either trigger or triggerBuilder must be provided.',
       );

  /// Static trigger widget wrapped automatically with a tap detector.
  final Widget? trigger;

  /// Builder supplying a `toggle` callback directly to a custom trigger button.
  final Widget Function(BuildContext context, VoidCallback toggle)?
  triggerBuilder;

  /// Ordered menu items and dividers.
  final List<Widget> items;

  /// Preferred placement relative to the trigger.
  final GlassMenuAlignment menuAlignment;

  /// Automatically flips and clamps the menu inside the viewport.
  final bool autoAdjustToScreen;

  /// Target menu platter width.
  final double menuWidth;

  /// Optional explicit menu platter height.
  final double? menuHeight;

  /// Continuous superellipse corner radius of the menu platter.
  final double menuBorderRadius;

  /// Inner padding around menu rows.
  final EdgeInsets menuPadding;

  /// Called when the menu closes.
  final VoidCallback? onClose;

  /// Optional external controller.
  final GlassMenuController? controller;

  /// Whether tapping outside dismisses the menu.
  final bool showDismissBarrier;

  /// When `true`, morphs outward from a tiny droplet instead of trigger ghost.
  final bool morphFromZero;

  /// When `true`, expands the menu directly over the originating button's
  /// corner (matching Apple's native iOS 27.2 `UIMenu`).
  final bool inPlaceMorph;

  /// Optional key for an enclosing container (such as a grouped pill) used as
  /// the morph origin instead of the trigger button itself.
  final GlobalKey? morphSourceKey;

  /// Called when the menu overlay becomes active (`true` on insert) and
  /// inactive (`false` on removal).
  final ValueChanged<bool>? onOverlayActiveChanged;

  /// Optional builder for the start-of-morph placeholder widget cross-dissolved
  /// inside the morphing surface when [inPlaceMorph] is `true`.
  final WidgetBuilder? morphPlaceholderBuilder;

  /// Spring frequency profile for open/close morphs.
  final MorphSpeed morphSpeed;

  /// Mounts the morphing overlay on the root [Overlay].
  final bool useRootOverlay;

  /// Optional accessibility label for the trigger.
  final String? semanticLabel;

  /// Optional accessibility label for the open menu platter.
  final String? menuSemanticLabel;

  @override
  State<GlassMenu> createState() => _GlassMenuState();
}

class _GlassMenuState extends State<GlassMenu>
    with SingleTickerProviderStateMixin {
  final GlobalKey _triggerKey = GlobalKey();
  final GlassAnchoredOverlaySession _overlay = GlassAnchoredOverlaySession();
  late final GlassMorphController _morph = GlassMorphController(
    vsync: this,
    speed: widget.morphSpeed,
  )..recoilHalfTravelPx = LiquidMorphPhysics.menuRecoilHalfTravelPx;

  bool _isOpen = false;
  bool _awaitingOverlayUnmount = false;
  Rect _triggerRect = Rect.zero;
  Rect _targetRect = Rect.zero;
  Widget? _capturedTriggerIcon;
  Widget? _capturedTriggerPlaceholder;

  int? _activePointer;
  Offset _pointerDownPos = Offset.zero;
  Offset _lastPointerPos = Offset.zero;
  Timer? _holdTimer;
  bool _openedByHoldOrDrag = false;
  bool _draggedOutsideTrigger = false;
  bool _suppressNextToggle = false;
  final ValueNotifier<Object?> _dragHighlightedToken = ValueNotifier<Object?>(
    null,
  );
  final Map<Object, GlassMenuItemEntry> _registeredItems = {};

  GlassMorphPillScope? _pillScope;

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
    _isOpen = false;
    _holdTimer?.cancel();
    _holdTimer = null;
    _activePointer = null;
    _openedByHoldOrDrag = false;
    _draggedOutsideTrigger = false;
    final inBuildPhase =
        SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks;
    if (inBuildPhase) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            !_isOpen &&
            !_overlay.isAttached &&
            _activePointer == null) {
          _dragHighlightedToken.value = null;
        }
      });
    } else {
      _dragHighlightedToken.value = null;
    }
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

  void _registerItem(GlassMenuItemEntry entry) {
    _registeredItems[entry.token] = entry;
  }

  void _unregisterItem(Object token) {
    _registeredItems.remove(token);
  }

  GlassMenuItemEntry? _hitTestRegisteredItem(Offset globalPos) {
    for (final entry in _registeredItems.values) {
      if (!entry.context.mounted || !entry.isInteractive()) continue;
      final rb = entry.context.findRenderObject() as RenderBox?;
      if (rb != null && rb.hasSize) {
        final rect = rb.localToGlobal(Offset.zero) & rb.size;
        if (rect.contains(globalPos)) return entry;
      }
    }
    return null;
  }

  void _updateDragHighlight(Offset globalPos) {
    final hit = _hitTestRegisteredItem(globalPos);
    final nextToken = hit?.token;
    if (nextToken != _dragHighlightedToken.value) {
      _dragHighlightedToken.value = nextToken;
      if (nextToken != null) {
        GlassTheme.feedbackOf(context).trigger(GlassFeedbackKind.selection);
      }
    }
  }

  void _handlePointerDown(PointerDownEvent e) {
    if (_isOpen ||
        (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryButton)) {
      return;
    }
    _activePointer = e.pointer;
    _pointerDownPos = e.position;
    _lastPointerPos = e.position;
    _openedByHoldOrDrag = false;
    _draggedOutsideTrigger = false;
    _holdTimer?.cancel();
    _holdTimer = Timer(const Duration(milliseconds: 180), () {
      if (!mounted || _activePointer != e.pointer || _isOpen) return;
      _openedByHoldOrDrag = true;
      GlassTheme.feedbackOf(context).trigger(GlassFeedbackKind.impactLight);
      _open();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _activePointer != null && _draggedOutsideTrigger) {
          _updateDragHighlight(_lastPointerPos);
        }
      });
    });
  }

  void _handlePointerMove(PointerMoveEvent e) {
    if (e.pointer != _activePointer) return;
    _lastPointerPos = e.position;
    final dist = (e.position - _pointerDownPos).distance;
    if (dist >= 10.0) {
      _draggedOutsideTrigger = true;
    }
    if (!_isOpen && dist >= 10.0) {
      _holdTimer?.cancel();
      _holdTimer = null;
      _openedByHoldOrDrag = true;
      GlassTheme.feedbackOf(context).trigger(GlassFeedbackKind.impactLight);
      _open();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _activePointer != null && _draggedOutsideTrigger) {
          _updateDragHighlight(_lastPointerPos);
        }
      });
      return;
    }
    if (_isOpen && _openedByHoldOrDrag && _draggedOutsideTrigger) {
      _updateDragHighlight(e.position);
    }
  }

  void _handlePointerUp(PointerUpEvent e) {
    if (e.pointer != _activePointer) return;
    _holdTimer?.cancel();
    _holdTimer = null;
    _activePointer = null;
    if (!_openedByHoldOrDrag) return;
    _suppressNextToggle = true;
    scheduleMicrotask(() => _suppressNextToggle = false);
    final dragged = _draggedOutsideTrigger;
    _dragHighlightedToken.value = null;
    _openedByHoldOrDrag = false;
    _draggedOutsideTrigger = false;
    if (dragged) {
      final hit = _hitTestRegisteredItem(e.position);
      if (hit != null) {
        hit.activate();
      } else {
        _close();
      }
    }
  }

  void _handlePointerCancel(PointerCancelEvent e) {
    if (e.pointer != _activePointer) return;
    _holdTimer?.cancel();
    _holdTimer = null;
    _activePointer = null;
    _dragHighlightedToken.value = null;
    _openedByHoldOrDrag = false;
    _draggedOutsideTrigger = false;
  }

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);
    _morph.addListener(_onMorphTick);
  }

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

  @override
  void didUpdateWidget(GlassMenu oldWidget) {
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
    _holdTimer?.cancel();
    _holdTimer = null;
    widget.controller?._detach(this);
    _overlay.dispose();
    _registeredItems.clear();
    _dragHighlightedToken.dispose();
    _morph.removeListener(_onMorphTick);
    _morph.dispose();
    super.dispose();
  }

  void _onMorphTick() {
    if (_morph.isClosing && !_morph.isShowing && _overlay.isAttached) {
      _overlay.remove(onActiveChanged: _notifyOverlayActive);
      if (mounted) setState(() {});
    }
    if (mounted && _overlay.isAttached) {
      setState(() {});
    }
  }

  double _estimateMenuHeight(double maxAllowedHeight) {
    if (widget.menuHeight != null) {
      return math.min(widget.menuHeight!, maxAllowedHeight);
    }
    var rowsHeight = 0.0;
    for (final item in widget.items) {
      if (item is GlassMenuSectionHeader) {
        rowsHeight += item.height;
      } else if (item is GlassMenuDivider) {
        rowsHeight += item.height;
      } else if (item is GlassMenuItem) {
        rowsHeight += item.height;
      } else {
        rowsHeight += 42.0;
      }
    }
    return math.min(rowsHeight + widget.menuPadding.vertical, maxAllowedHeight);
  }

  void _toggle() {
    if (_suppressNextToggle) {
      _suppressNextToggle = false;
      return;
    }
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
    final screenPadding =
        MediaQuery.paddingOf(context) +
        (widget.inPlaceMorph
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6)
            : const EdgeInsets.all(12));
    final maxH = math.max(
      80.0,
      anchor.viewportSize.height - screenPadding.vertical,
    );
    final estH = _estimateMenuHeight(maxH);

    _targetRect = resolveMorphTargetRect(
      triggerRect: _triggerRect,
      viewportSize: anchor.viewportSize,
      width: widget.menuWidth,
      height: estH,
      screenPadding: screenPadding,
      alignment: widget.menuAlignment,
      autoAdjustToScreen: widget.autoAdjustToScreen,
      gap: 10.0,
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
    if (mounted) setState(() {});
  }

  void _close() {
    if (!_isOpen && !_overlay.isAttached) return;
    _isOpen = false;
    _dragHighlightedToken.value = null;
    _morph.setDisableAnimations(GlassTheme.reduceMotionOf(context));
    _morph.close();
    if (!_morph.isShowing) {
      _overlay.remove(onActiveChanged: _notifyOverlayActive);
    }
    widget.onClose?.call();
    if (mounted) setState(() {});
  }

  Widget _buildOverlay(BuildContext overlayContext) {
    final hasSelectionColumn = widget.items.any(
      (item) => item is GlassMenuItem && item.isSelected,
    );
    final hasIconColumn = widget.items.any(
      (item) => item is GlassMenuItem && item.icon != null,
    );
    final placeholderBuilder =
        widget.morphPlaceholderBuilder ?? _pillScope?.placeholderBuilder;
    final menuContent = GlassMenuScope(
      onItemActivated: _close,
      hasSelectionColumn: hasSelectionColumn,
      hasIconColumn: hasIconColumn,
      highlightedItemToken: _dragHighlightedToken,
      registerItem: _registerItem,
      unregisterItem: _unregisterItem,
      child: SingleChildScrollView(
        padding: widget.menuPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: widget.items,
        ),
      ),
    );

    return GlassTheme.capture(context).wrap(
      GlassMorphOverlayFrame(
        morphController: _morph,
        triggerRect: _triggerRect,
        targetRect: _targetRect,
        targetBorderRadius: widget.menuBorderRadius,
        onDismiss: _close,
        showDismissBarrier: widget.showDismissBarrier,
        morphFromZero: widget.morphFromZero,
        inPlace: widget.inPlaceMorph,
        triggerIcon: _capturedTriggerIcon,
        triggerPlaceholder:
            placeholderBuilder?.call(overlayContext) ??
            _capturedTriggerPlaceholder,
        semanticLabel: widget.menuSemanticLabel ?? widget.semanticLabel,
        child: menuContent,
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

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _handlePointerDown,
      onPointerMove: _handlePointerMove,
      onPointerUp: _handlePointerUp,
      onPointerCancel: _handlePointerCancel,
      child: GlassAnchoredTriggerShell(
        triggerKey: _triggerKey,
        trigger: rawTrigger,
        isOverlayAttached: _overlay.isAttached || _awaitingOverlayUnmount,
        inPlaceMorph: widget.inPlaceMorph,
        hasExternalMorphSource: hasExternalMorphSource,
        morphFromZero: widget.morphFromZero,
        triggerRect: _triggerRect,
        targetRect: _targetRect,
        morphController: _morph,
      ),
    );
  }
}

/// Convenience pull-down button wrapping [GlassMenu] with a standard
/// [GlassIconButton] or labeled [GlassButton].
class GlassPullDownButton extends StatelessWidget {
  const GlassPullDownButton({
    super.key,
    required this.items,
    this.buttonBuilder,
    this.icon,
    this.label,
    this.menuWidth = 220,
    this.menuBorderRadius = 30,
    this.menuAlignment = GlassMenuAlignment.none,
    this.semanticLabel,
    this.buttonSize = 44,
    this.useOwnLayer = false,
    this.surfaceStyle,
  }) : assert(
         buttonBuilder != null || icon != null || label != null,
         'Provide buttonBuilder, icon, or label.',
       );

  final List<Widget> items;
  final Widget Function(BuildContext context, VoidCallback toggle)?
  buttonBuilder;
  final Widget? icon;
  final String? label;
  final double menuWidth;
  final double menuBorderRadius;
  final GlassMenuAlignment menuAlignment;
  final String? semanticLabel;
  final double buttonSize;
  final bool useOwnLayer;
  final GlassSurfaceStyle? surfaceStyle;

  @override
  Widget build(BuildContext context) {
    return GlassMenu(
      items: items,
      menuWidth: menuWidth,
      menuBorderRadius: menuBorderRadius,
      menuAlignment: menuAlignment,
      semanticLabel: semanticLabel ?? label,
      triggerBuilder:
          buttonBuilder ??
          (_, toggle) {
            if (label != null) {
              return GlassButton(
                label: label,
                icon: icon,
                onTap: toggle,
                useOwnLayer: useOwnLayer,
                surfaceStyle: surfaceStyle,
                semanticLabel: semanticLabel ?? label,
              );
            }
            return GlassIconButton(
              icon: icon!,
              size: buttonSize,
              onPressed: toggle,
              useOwnLayer: useOwnLayer,
              surfaceStyle: surfaceStyle,
              semanticLabel: semanticLabel,
            );
          },
    );
  }
}
